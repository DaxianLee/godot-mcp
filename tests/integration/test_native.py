#!/usr/bin/env python3
"""Run against an empty, disposable project. Creates a scene and launches it."""
import argparse
import base64
from http.client import HTTPConnection
import json
import re
import time
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--port", type=int, default=2000)
parser.add_argument("--graphics", action="store_true")
options = parser.parse_args()


def http(method, path, body=None, headers=None):
    conn = HTTPConnection("127.0.0.1", options.port, timeout=45)
    conn.request(method, path, body, headers or {})
    return conn.getresponse()


def rpc(method, params=None):
    body = json.dumps(dict(jsonrpc="2.0", method=method, id=1, params=params or {}),
                      ensure_ascii=False).encode()
    response = http("POST", "/mcp", body, {"Content-Type": "application/json"})
    assert response.status == 200, response.status
    result = json.load(response)
    assert "result" in result, result
    return result["result"]


def call(tool, action, **args):
    output = rpc("tools/call", {"name": tool, "arguments": dict(args, action=action)})
    result = output["structuredContent"]
    assert not output["isError"] and result["success"], (tool, action, str(result)[:300])
    assert result == json.loads(output["content"][0]["text"])
    return result.get("data", {})


def check_arrays(schema, path):
    if isinstance(schema, dict):
        if schema.get("type") == "array":
            assert isinstance(schema.get("items"), dict), f"Missing array items in {path}"
        for key, child in schema.items():
            check_arrays(child, f"{path}.{key}")
    elif isinstance(schema, list):
        for child in schema:
            check_arrays(child, path)


def catalog():
    assert http("GET", "/health").status == 200
    assert http("GET", "/callback").status == 404
    assert http("POST", "/mcp", b"{}", {"Origin": "https://example.invalid"}).status == 403
    for version in ("2025-03-26", "2025-06-18", "unknown"):
        init = rpc("initialize", {"protocolVersion": version, "capabilities": {},
                                  "clientInfo": {"name": "test", "version": "1"}})
        assert init["protocolVersion"] == ("2025-06-18" if version == "unknown" else version)
        assert http("POST", "/mcp", b'{"jsonrpc":"2.0","method":"notifications/initialized"}').status == 202
        assert rpc("ping") == {}
    assert rpc("initialize")["capabilities"]["tools"]["listChanged"]
    stream = http("GET", "/mcp", headers={"Accept": "text/event-stream"})
    assert stream.readline().strip() == b": connected"
    assert http("POST", "/reload", b"").status == 200
    while not (line := stream.readline()).startswith(b"data:"):
        assert line
    assert b"notifications/tools/list_changed" in line
    stream.close()
    tools = rpc("tools/list")["tools"]
    names = {tool["name"] for tool in tools}
    assert len(names) == len(tools)
    assert names == {tool["name"] for tool in json.load(http("GET", "/api/tools"))["tools"]}
    index = call("help_get", "index")
    assert index["tool_count"] == len(names)
    assert {item["tool"] for group in index["categories"].values() for item in group} == names
    expected = json.loads((Path(__file__).parents[1] / "fixtures/cpp_actions.json").read_text())
    assert expected.keys() <= names, expected.keys() - names
    retired = {"group_group", "signal_signal", "shader_shader",
        "shader_shader_material", "particle_particles", "particle_particle_material",
        "tilemap_tilemap", "navigation_navigation"}
    assert not names.intersection(retired)
    for name in retired:
        response = rpc("tools/call", {"name": name, "arguments": {"action": "list"}})
        assert response["isError"] and "Unknown tool" in response["structuredContent"]["error"]
    retired_actions = {"node_process": "set_physics_process", "node_visibility": "set_visibility_layer",
                       "editor_undo_redo": "get_info"}
    for name, action in retired_actions.items():
        invalid = rpc("tools/call", {"name": name, "arguments": {"action": action}})
        assert invalid["isError"] and "Invalid action" in invalid["structuredContent"]["error"]
    actions = {}
    for tool in tools:
        key = tool["name"]
        check_arrays(tool["inputSchema"], key)
        check_arrays(tool["outputSchema"], key)
        choices = tool["inputSchema"]["properties"]["action"]["enum"]
        assert choices and len(choices) == len(set(choices)), key
        assert set(expected.get(key, [])) <= set(choices), key
        actions[key] = set(choices)
    reference = (Path(__file__).parents[2] / "docs/TOOLS.md").read_text(encoding="utf-8")
    rows = re.findall(r"^\| `(\w+)` \| (.+) \|$", reference, flags=re.MULTILINE)
    assert len(rows) == len(actions)
    assert {name: set(re.findall(r"`(\w+)`", row)) for name, row in rows} == actions
    assert not actions["node_physics"].intersection(actions["physics_physics_body"])
    assert all(action not in actions[name] for name, action in retired_actions.items())
    assert len(rpc("resources/list")["resources"]) == 5
    assert rpc("resources/read", {"uri": "godot://project/info"})["contents"]
    for prompt in rpc("prompts/list")["prompts"]:
        assert rpc("prompts/get", {"name": prompt["name"]})["messages"]
    print(f"PASS  HTTP, SSE, discovery, {len(names)} tools, {sum(map(len, actions.values()))} actions")


def scene():
    path = "res://test/native.tscn"
    call("scene_management", "create", root_type="Control", name="Sandbox", path=path)
    call("scene_management", "open", path=path)
    for _ in range(50):
        if call("scene_management", "get_current").get("path") == path:
            break
        time.sleep(0.1)
    else:
        raise AssertionError("Scene did not open")
    call("builder_tree", "tree", tree={"type": "Label", "name": "Title",
        "properties": {"text": "vberAI · 本地测试", "position": {"x": 12, "y": 18}}})
    call("editor_undo_redo", "get_history")
    call("node_visibility", "set_layer", path="Title", layer=3)
    assert call("node_property", "get", path="Title", property="visibility_layer")["value"] == 3
    call("node_group", "add", path="Title", group="labels")
    assert "labels" in call("node_query", "get_info", path="Title")["groups"]
    assert call("node_signal", "get_info", path="Title", signal_name="ready")["signal"] == "ready"
    call("node_signal", "list_all_connections")
    call("navigation_manage", "list_agents", dim="2d")
    call("particles_manage", "create", parent_path=".", name="Dust", dim="2d")
    call("particles_manage", "set_preset", node_path="Dust", preset="fire")
    call("particles_manage", "configure", node_path="Dust", props={"amount": 21})
    assert call("particles_manage", "get_info", node_path="Dust")["amount"] == 21
    call("node_lifecycle", "create", type="TileMapLayer", parent_path=".", name="Map")
    call("tilemap_tileset", "create_atlas", node_path="Map", region_size=[128, 128],
         texture_path="res://addons/godot_mcp/ui/vberai.png")
    call("tilemap_cells", "set_cell", node_path="Map", coords=[1, 1], atlas_coords=[0, 0])
    assert call("tilemap_cells", "get_cell", node_path="Map", coords=[1, 1])["source_id"] == 0
    assert call("tilemap_tileset", "info", node_path="Map")["source_count"] == 1
    call("node_lifecycle", "delete", path="Dust")
    call("node_lifecycle", "delete", path="Map")
    call("qa_check", "run", assertions=[dict(kind="property_equals", path="Title",
                                            property="text", value="vberAI · 本地测试")])
    call("scene_management", "save")
    print("PASS  canonical calls, scene editing, atlas, particle presets, UTF-8 and assertions")
    return path


def editor_actions():
    script = "res://test/native_smoke.gd"
    call("script_manage", "create", path=script, content="extends Node\n")
    call("script_open", "open", path=script)

    def wait_for_script(opened):
        for _ in range(30):
            scripts = call("script_open", "get_open_scripts")["scripts"]
            if any(entry["path"] == script for entry in scripts) == opened:
                return
            time.sleep(0.1)
        raise AssertionError(f"Expected script open state {opened}")

    wait_for_script(True)
    call("script_open", "close", path=script)
    wait_for_script(False)
    call("geometry_multimesh", "create", parent=".", name="Batch")
    call("geometry_multimesh", "set_instance_count", path="Batch", count=3, use_custom_data=True)
    color = dict(r=1, g=0, b=1, a=1)
    result = call("geometry_multimesh", "set_custom_data", path="Batch", index=1, custom_data=color)
    assert result["custom_data"] == color
    call("geometry_gridmap", "create", parent=".", name="Grid")
    assert call("geometry_gridmap", "get_meshes", path="Grid")["count"] == 0
    call("node_lifecycle", "create", type="StaticBody2D", name="Body", parent_path=".")
    call("physics_collision_shape", "create", parent="Body", name="Hull", mode="2d")
    call("physics_collision_shape", "create_box", path="Body/Hull", size={"x": 10, "y": 10})
    body = {"path": "Body/Hull", "motion": {"x": 2, "y": 2}}
    assert not call("physics_physics_query", "shape_cast", **body)["hit"]
    assert call("physics_physics_query", "intersect_shape", **body)["hit_count"] == 0
    assert not call("physics_physics_query", "get_rest_info", **body)["hit"]
    call("animation_tween", "callback", path="Title", method="show")
    for node in ("Batch", "Body", "Grid"):
        call("node_lifecycle", "delete", path=node)
    call("scene_management", "save")
    print("PASS  script tabs, MultiMesh, GridMap, physics queries and tween callback")


def png(encoded):
    assert base64.b64decode(encoded, validate=True).startswith(b"\x89PNG\r\n\x1a\n")


def runtime(path):
    if options.graphics:
        for mode in ("image_inproc", "image"):
            shot = call("scene_capture", "capture", mode=mode, scenePath=path,
                        width=320, height=180, background=[0.1, 0.2, 0.3, 1])
            assert (shot["width"], shot["height"]) == (320, 180)
            png(shot["pngBase64"])
        window = rpc("tools/call", {"name": "editor_screenshot",
                     "arguments": {"action": "capture", "view": "window", "max_width": 400}})
        png(window["content"][1]["data"])
        print("PASS  scene preview, subprocess render and editor screenshot")
    try:
        assert call("game_run", "play", scene=path, bridge=True)["running"]
        for _ in range(40):
            if call("game_run", "status")["bridge_connected"]:
                break
            time.sleep(0.1)
        assert call("runtime_inspect", "get_scene_tree")
        assert call("runtime_control", "eval", expression="6 * 7")["value"] == 42
        assert call("runtime_control", "pause")["paused"]
        assert call("runtime_inspect", "get_performance")["nodes"] > 0
        assert not call("runtime_control", "resume")["paused"]
        for action in ("action_press", "action_release"):
            call("runtime_input", action, action_name="ui_accept")
        if options.graphics:
            png(call("runtime_capture", "screenshot", max_size=320)["png_base64"])
        assert call("game_run", "get_errors")["error_count"] == 0
        print("PASS  game bridge, expression, pause/resume, performance and input")
    finally:
        call("game_run", "stop")
    assert not call("game_run", "status")["running"]


def diagnostics():
    script = "res://test/diagnostic.gd"
    error = rpc("tools/call", {"name": "script_manage", "arguments": {
        "action": "validate", "path": script, "content": "extends Node\nfunc _ready():\n    var bad =\n"}})
    assert error["isError"]
    detail = error["structuredContent"]["data"]
    assert detail["path"] == script and detail.get("source_line") == 3, detail
    assert "Expected expression" in detail["error"], detail
    source = 'extends Node\nfunc _ready():\n    push_error("Probe: missing asset")\n'
    assert call("script_manage", "validate", content=source)["valid"]
    call("script_manage", "create", path=script, content=source)
    call("node_lifecycle", "create", type="Node", name="ErrorProbe", parent_path=".")
    call("script_attach", "attach", node_path="ErrorProbe", script_path=script)
    call("scene_management", "save")
    try:
        call("game_run", "play", scene="res://test/native.tscn", bridge=True)
        for _ in range(40):
            errors = call("game_run", "get_errors")
            if errors["error_count"]:
                break
            time.sleep(0.1)
        assert any(item.get("file") == script and item.get("source_line") == 3
                   and "Probe: missing asset" in item["message"] for item in errors["items"]), errors
    finally:
        call("game_run", "stop")
    print("PASS  compiler and game error messages include the original file and line")


if __name__ == "__main__":
    catalog()
    scene_path = scene()
    editor_actions()
    runtime(scene_path)
    diagnostics()
