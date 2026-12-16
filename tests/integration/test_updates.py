"""Exercise the update panel against a loopback feed in a disposable Godot editor."""
import argparse
import json
import os
import re
import shutil
import socket
import subprocess
import tempfile
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
ADDON = HERE.parents[1] / "addons/godot_mcp"
API = "https://api.vberai.com/api/v1/products/godot-mcp/"
DOWNLOAD = "https://www.vberai.com/zh-CN/game-engines/godot"
VERSION = "/version?edition=standalone"


class Feed(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        scenario = (self.server.project / ".scenario").read_text()
        self.server.requests.append((scenario, self.path))
        assert self.path == VERSION or re.fullmatch(r"/changelog\?edition=standalone&locale=[a-zA-Z-]+", self.path)
        assert self.headers.get("Accept") == "application/json"
        assert not self.headers.get("Content-Length")
        history = self.path != VERSION
        data = {"productCode": "godot-mcp"}
        version = {"current": self.server.version, "current_empty": self.server.version,
                   "older": "0.0.1", "invalid": "1.2",
                   "available": "v9.10.0"}.get(scenario, "9.11.0")
        status = 200
        if history:
            data["changelog"] = [{"version": "1.0.0", "releaseNotes": "wrong version"},
                                 {"version": version.lstrip("v"), "releaseNotes": "Notes [b]plain text[/b]"}]
        else:
            data.update(version=version, releaseNotes={"en-US": "English", "zh-CN": "中文"},
                        downloadUrl=DOWNLOAD if scenario == "available" else "https://example.invalid/")
        if scenario.endswith("_empty"):
            data.pop("releaseNotes", None)
            if history: data["changelog"] = []
        if scenario == "wrong": data["productCode"] = "another-product"
        if scenario == "redirect": status = 302
        if scenario in ("unavailable", "shutdown") or (scenario == "fallback" and history): status = 503
        if scenario == "shutdown":
            # Finish this 503 over the existing connection, then refuse new connections.
            self.server.shutdown()
            self.server.server_close()
        if scenario == "slow": time.sleep(.4)
        if scenario in ("startup_timeout", "timeout"): time.sleep(6)
        body = json.dumps({"success": True, "data": data}).encode()
        if scenario == "oversize": body += b" " * (512 * 1024)
        if scenario == "broken": body = b"{"
        self.send_response(status)
        if status == 302: self.send_header("Location", "/unexpected")
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass


def run(godot, project, server):
    addon = project / "addons/godot_mcp"
    shutil.copytree(ADDON, addon)
    server.version = re.search(r'version="([^"]+)"', (addon / "plugin.cfg").read_text())[1]
    server.project, server.requests = project, []
    # Only the test copy uses the local feed, browser stub and clipboard stub.
    checker = addon / "core/update_checker.gd"
    source = checker.read_text()
    assert source.count(API) == 1
    checker.write_text(source.replace(API, f"http://127.0.0.1:{server.server_port}/"))
    plugin = addon / "plugin.gd"
    source = plugin.read_text()
    assert source.count("OS.shell_open(url)") == 1
    plugin.write_text(source.replace("OS.shell_open(url)", "_record_link(url)") +
                      "\nvar opened := []\nfunc _record_link(url: String) -> int:\n\topened.append(url)\n\treturn OK\n")
    dock = addon / "ui/dock.gd"
    source = dock.read_text()
    assert source.count("DisplayServer.clipboard_set(value)") == 1
    dock.write_text(source.replace("DisplayServer.clipboard_set(value)", 'set_meta("test_copy", value)'))
    driver = project / "addons/update_test"
    driver.mkdir()
    shutil.copyfile(HERE / "update_driver.gd", driver / "main.gd")
    (driver / "plugin.cfg").write_text('[plugin]\nname="Update test"\nscript="main.gd"\n')
    (project / ".scenario").write_text("startup_timeout")
    (project / "project.godot").write_text(f'''config_version=5
[application]
config/name="GodotMCPUpdates{project.name}"
[editor_plugins]
enabled=PackedStringArray("res://addons/godot_mcp/plugin.cfg", "res://addons/update_test/plugin.cfg")
[rendering]
renderer/rendering_method="gl_compatibility"
''')
    home = project / ".home"
    home.mkdir()
    env = dict(os.environ, HOME=str(home), MCP_TEST_HOME=str(home), APPDATA=str(home / "appdata"),
               LOCALAPPDATA=str(home / "local"), XDG_CONFIG_HOME=str(home / "config"),
               XDG_DATA_HOME=str(home / "data"), XDG_CACHE_HOME=str(home / "cache"))
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        env["MCP_TEST_PORT"] = str(sock.getsockname()[1])
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        proc = subprocess.run([godot, "--editor", "--single-window", "--path", str(project)],
                              env=env, timeout=75, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    except subprocess.TimeoutExpired as exc:
        print((exc.stdout or b"")[:4096].decode(errors="replace"))
        raise
    finally:
        server.shutdown()
    print(proc.stdout)
    assert proc.returncode == 0 and "PASS update panel" in proc.stdout and "ERROR:" not in proc.stdout
    assert "PASS local MCP during startup timeout" in proc.stdout and "PASS local MCP after connection refused" in proc.stdout
    assert "ObjectDB instances leaked" not in proc.stdout
    assert not any(s == "disabled" or path == "/unexpected" for s, path in server.requests)
    assert server.requests[0] == ("startup_timeout", VERSION)
    assert server.requests[-1] == ("shutdown", VERSION)
    assert [path for s, path in server.requests if s == "available"].count(VERSION) == 3, server.requests
    assert [path for s, path in server.requests if s == "older"] == [VERSION]
    assert [path for s, path in server.requests if s == "retry_ok"] == [
        VERSION, "/changelog?edition=standalone&locale=fr"]
    assert ("available", "/changelog?edition=standalone&locale=zh-TW") in server.requests
    assert ("fallback", "/changelog?edition=standalone&locale=fr") in server.requests
    print("PASS loopback requests, locale, duplicate suppression and redirect policy")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    with tempfile.TemporaryDirectory(prefix="godot-updates-") as folder, ThreadingHTTPServer(("127.0.0.1", 0), Feed) as feed:
        run(parser.parse_args().godot, Path(folder).resolve(), feed)
