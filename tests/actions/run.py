#!/usr/bin/env python3
"""Run the MCP action matrix against a fresh disposable editor, never an existing port."""
import argparse
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import traceback
import wave
from http.client import HTTPConnection
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BASELINE = json.loads((HERE.parent / "fixtures/cpp_actions.json").read_text())
sys.dont_write_bytecode = True
import cases

TYPES = {"string": str, "boolean": bool, "object": dict, "array": list,
         "integer": int, "number": (int, float)}


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def setup(project, reference):
    addon = project / "addons/godot_mcp"
    if reference:
        shutil.copytree(reference, addon)
        write(project / ".reference", "")
        write(project / ".godot/extension_list.cfg", "res://addons/godot_mcp/godot_mcp.gdextension\n")
    else:
        shutil.copytree(ROOT / "addons/godot_mcp", addon)
    write(project / ".actions-test", "")
    for name in ("driver", "sample"):
        path = project / "addons" / name
        write(path / "plugin.cfg", f'[plugin]\nname="{name}"\ndescription="Test fixture"\nauthor="test"\nversion="1"\nscript="main.gd"\n')
        write(path / "main.gd", (HERE / "driver.gd").read_text() if name == "driver" else "@tool\nextends EditorPlugin\n")
    enabled = ['"res://addons/driver/plugin.cfg"']
    if not reference:
        enabled.append('"res://addons/godot_mcp/plugin.cfg"')
    write(project / "project.godot", f'''config_version=5
[application]
config/name="MCPActions{project.parent.name}"
config/features=PackedStringArray("4.5")
run/main_scene="res://game.tscn"
[editor_plugins]
enabled=PackedStringArray({','.join(enabled)})
[display]
window/size/viewport_width=480
window/size/viewport_height=320
[rendering]
renderer/rendering_method="gl_compatibility"
''')
    shutil.copyfile(HERE / "game.gd", project / "game.gd")
    write(project / "game.tscn", '''[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://game.gd" id="1"]
[node name="Game" type="Node2D"]
script = ExtResource("1")
[node name="Title" type="Label" parent="."]
text = "Run"
''')
    write(project / "unit.tscn", '[gd_scene format=3]\n[node name="Unit" type="Node2D"]\n')
    write(project / "fixture.gd", "extends Node\n")
    write(project / "mat.tres", '[gd_resource type="StandardMaterial3D" format=3]\n[resource]\n')
    write(project / "mesh.tres", '[gd_resource type="BoxMesh" format=3]\n[resource]\n')
    write(project / "lib.tres", '[gd_resource type="MeshLibrary" load_steps=2 format=3]\n[sub_resource type="BoxMesh" id="Box"]\n[resource]\nitem/0/name = "Cube"\nitem/0/mesh = SubResource("Box")\n')
    write(project / "shape.tres", '[gd_resource type="SphereShape3D" format=3]\n[resource]\nradius = 1.0\n')
    write(project / "font.tres", '[gd_resource type="SystemFont" format=3]\n[resource]\n')
    write(project / "model.tscn", '[gd_scene load_steps=2 format=3]\n[sub_resource type="BoxMesh" id="Box"]\n[node name="Box" type="MeshInstance3D"]\nmesh = SubResource("Box")\n')
    shutil.copyfile(ROOT / "addons/godot_mcp/ui/vberai.png", project / "logo.png")
    with wave.open(str(project / "tone.wav"), "wb") as f:
        f.setparams((1, 2, 16000, 0, "NONE", ""))
        f.writeframes(bytes(64000))


class Session:
    def __init__(self, project, reference):
        self.project = project
        self.port = int((project / ".ready").read_text())
        self.reference = reference
        self.results = []
        self.failures = []
        self.log = project.parent / "editor.log"
        self.negative = []
        tools = self.rpc("tools/list")["tools"]
        self.tools = {t["name"]: t["inputSchema"] for t in tools}
        if len(tools) != len(self.tools):
            raise ValueError("Duplicate tool name")
        self.expected = set()
        for key, schema in self.tools.items():
            actions = schema["properties"].get("action", {}).get("enum", [])
            if not actions or len(actions) != len(set(actions)):
                raise ValueError(f"Empty or duplicate actions in {key}")
            self.expected.update((key, a) for a in actions)
        self.save("catalog", self.tools)
        baseline = {(tool, action) for tool, actions in BASELINE.items() for action in actions}
        if reference and self.expected != baseline:
            raise ValueError(f"C++ action baseline changed: {self.expected ^ baseline}")
        if not reference and not baseline <= self.expected:
            raise ValueError(f"Missing C++ actions: {baseline - self.expected}")

    def save(self, name, obj):
        write(self.project.parent / (name + ".json"), json.dumps(obj, ensure_ascii=False, indent=2, default=str))

    def rpc(self, method, params=None):
        conn = HTTPConnection("127.0.0.1", self.port, timeout=42)
        body = json.dumps(dict(jsonrpc="2.0", method=method, id=len(self.results)+1,
                               params=params or {}), ensure_ascii=False).encode()
        try:
            conn.request("POST", "/mcp", body, {"Content-Type": "application/json"})
            result = json.load(conn.getresponse())
            if "result" not in result:
                raise ValueError(str(result)[:240])
            return result["result"]
        finally:
            conn.close()

    def __call__(self, tool, action, /, **kw):
        if self.reference and (tool, action) not in self.expected:
            return {}
        label = f"{tool}.{action}"
        item = dict(tool=tool, action=action, args=kw, ok=False, offset=self.log.stat().st_size)
        self.results.append(item)
        with (self.project.parent / "progress").open("a") as f:
            print(label, file=f)
        try:
            response = self.rpc("tools/call", dict(name=tool, arguments=dict(action=action, **kw)))
            body = response.get("structuredContent") or json.loads(response["content"][0]["text"])
            item["responded"] = bool(body.get("success") and not response.get("isError"))
            item["ok"] = item["responded"]
            if not self.reference:
                schema = self.tools[tool]
                arguments = dict(action=action, **kw)
                missing = set(schema.get("required", [])) - arguments.keys()
                if missing:
                    self.fail(f"Missing required parameters: {missing}")
                for key, value in arguments.items():
                    prop = schema["properties"].get(key)
                    if prop is None or ("enum" in prop and value not in prop["enum"]):
                        self.fail(f"Undeclared parameter or value: {key}={value}")
                    elif prop.get("type") in TYPES and not isinstance(value, TYPES[prop["type"]]):
                        self.fail(f"Invalid type for {key}: expected {prop['type']}")
            data = body.get("data")
            item["keys"] = sorted(data) if isinstance(data, dict) else []
            item["summary"] = str(data if item["ok"] else body)[:350]
            item["message"] = str(body.get("message", ""))[:150]
            if not item["responded"]:
                self.fail(str(body.get("error") or body)[:180])
            return data if data is not None else {}
        except (ValueError, KeyError, OSError) as error:
            self.fail(str(error)[:150])
            if isinstance(error, ConnectionError):
                raise
            return {}

    def fail(self, reason, target=None):
        item = self.results[-1]
        if target:
            item = next(r for r in reversed(self.results) if (r["tool"], r["action"]) == target)
        label = f"{item['tool']}.{item['action']}"
        self.failures.append((label, reason))
        item["ok"] = False
        print("FAIL", label, reason, flush=True)

    def check(self, ok, why, target=None):
        if not ok:
            self.fail(why, target)

    def reject(self, tool, action, **kw):
        # Malformed requests must never count toward successful action coverage.
        if self.reference:
            return
        response = self.rpc("tools/call", dict(name=tool, arguments=dict(action=action, **kw)))
        rejected = response.get("isError") is True
        self.negative.append(dict(tool=tool, action=action, args=kw, rejected=rejected))
        self.check(rejected, "unexpected success for invalid input", (tool, action))

    def many(self, tool, actions, **kwargs):
        for action in actions.split():
            self(tool, action, **kwargs)

    def open(self, path):
        self("scene_management", "open", path=path)
        if not cases.wait_for(lambda: self("scene_management", "get_current").get("path") == path):
            self.fail(f"did not open {path}")

    def new(self, name, root="Node"):
        path = "res://" + name + ".tscn"
        self("scene_management", "create", path=path, root_type=root, name=name)
        self.open(path)

    def node(self, name, kind="Node", parent="."):
        self("node_lifecycle", "create", type=kind, name=name, parent_path=parent)

    def events(self):
        try:
            return json.loads((self.project / ".events").read_text())
        except (OSError, ValueError):
            return {}

    def report(self, full):
        self.save("calls", self.results)
        self.save("failures", self.failures)
        self.save("negative", self.negative)
        ok = {(r["tool"], r["action"]) for r in self.results if r["ok"]}
        attempted = {(r["tool"], r["action"]) for r in self.results}
        missing = self.expected - attempted
        print(f"{len(ok & self.expected)}/{len(self.expected)} successful actions, {len(attempted)} attempted, {len(self.failures)} failures")
        if full and missing:
            print("Missing", len(missing))
        if attempted - self.expected:
            print("Unregistered calls", sorted(attempted - self.expected))
        return bool(self.failures or (full and missing) or attempted - self.expected)


def run():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--reference", type=Path, help="directory containing a local C++ test build")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--only", nargs="+", choices=cases.SUITES)
    args = parser.parse_args()
    out = args.output or Path(tempfile.mkdtemp(prefix="godot-actions-"))
    if args.output:
        out.mkdir(parents=True, exist_ok=False)
    out = out.resolve()
    print("Results:", out, flush=True)
    home = out / "home"
    home.mkdir()
    project = out / "project"
    setup(project, args.reference)
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    env = dict(os.environ, HOME=str(home), MCP_TEST_HOME=str(home), MCP_TEST_PORT=str(port),
               APPDATA=str(home / "appdata"), LOCALAPPDATA=str(home / "local"),
               XDG_DATA_HOME=str(home / "data"), XDG_CONFIG_HOME=str(home / "config"),
               XDG_CACHE_HOME=str(home / "cache"))
    with (out / "editor.log").open("w") as log:
        editor = subprocess.Popen([args.godot, "--editor", "--path", str(project), "--single-window",
                                   "--resolution", "1280x900"], env=env, stdout=log, stderr=subprocess.STDOUT)
        try:
            if not cases.wait_for(lambda: (project / ".ready").exists() or editor.poll() is not None, 35):
                raise RuntimeError("Test plugin did not start. See editor.log")
            s = Session(project, bool(args.reference))
            path = s("project_info", "get_info").get("project_path")
            if not path or Path(path).resolve() != project:
                raise RuntimeError("Unexpected project identity. Aborting before any edits.")
            for name in args.only or cases.SUITES:
                print("Run", name, flush=True)
                try:
                    cases.SUITES[name](s)
                except Exception as exc:
                    traceback.print_exc()
                    s.fail(str(exc))
                    if editor.poll() is not None:
                        break
                finally:
                    s.save("calls", s.results)
            failed = s.report(not args.only)
        finally:
            time.sleep(0.35)
            (project / ".quit").touch()
            try:
                editor.wait(timeout=8)
            except subprocess.TimeoutExpired:
                editor.terminate()
                editor.wait(timeout=5)
    diagnostics = []
    for line in (out / "editor.log").read_text(errors="replace").splitlines():
        if re.match(r"(SCRIPT ERROR|ERROR|WARNING):", line) and not re.fullmatch(r"(ERROR|WARNING): \[MCP\] ActionTest log", line):
            diagnostics.append(line[:200])
            print(line[:200])
            failed = True
    s.save("diagnostics", diagnostics)
    s.save("exit", editor.returncode)
    if editor.returncode:
        print(f"Unexpected editor exit code {editor.returncode}")
        failed = True
    return int(failed)


if __name__ == "__main__":
    sys.exit(run())
