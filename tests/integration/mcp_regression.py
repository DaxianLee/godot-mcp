#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Exercise common editor operations over JSON-RPC.

Use a disposable project with the server running. This test creates files
and edits the active scene. See tests/README.md for setup and test order.
"""
import json, sys, time, urllib.request, argparse

ap = argparse.ArgumentParser()
ap.add_argument("--port", type=int, default=2000)
args_cli = ap.parse_args()
URL = f"http://127.0.0.1:{args_cli.port}/mcp"
_id = [0]

def rpc(method, params=None):
    _id[0] += 1
    body = json.dumps({"jsonrpc": "2.0", "id": _id[0], "method": method, "params": params or {}}).encode()
    req = urllib.request.Request(URL, data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())

def call(name, a):
    resp = rpc("tools/call", {"name": name, "arguments": a})
    if "error" in resp:
        return False, {"rpc_error": resp["error"]}
    res = resp.get("result", {})
    return (not res.get("isError", False)), res.get("structuredContent", {})

results = []
def T(label, name, a):
    try:
        ok, sc = call(name, a)
        results.append((label, ok, str(sc.get("message") or sc.get("error") or "")[:80]))
        return ok, sc
    except Exception as e:
        results.append((label, False, "EXC: " + str(e)[:70]))
        return False, {}

# ---- Scene and representative controls ----
SCENE = "res://test/mcp_regression.tscn"
T("scene create", "scene_management", {"action": "create", "root_type": "Node", "name": "Root", "path": SCENE})
T("scene open", "scene_management", {"action": "open", "path": SCENE})
time.sleep(1.0)
WIDGETS = ["Label","Button","CheckBox","LineEdit","TextEdit","RichTextLabel","SpinBox","ProgressBar",
           "HSlider","TextureRect","ColorRect","Panel","PanelContainer","VBoxContainer","HBoxContainer",
           "GridContainer","MarginContainer","CenterContainer","ScrollContainer","TabContainer","ItemList",
           "Tree","ColorPicker","GraphEdit","OptionButton","TextureButton","VScrollBar","HSeparator"]
made = sum(1 for w in WIDGETS if T(f"widget {w}", "node_lifecycle",
                                    {"action": "create", "type": w, "name": w, "parent_path": ""})[0])

# ---- Additional editor operations ----
T("node property set", "node_property", {"action": "set", "path": "Label", "property": "text", "value": "hi"})
T("node transform", "node_transform", {"action": "set_position", "path": "Label", "x": 10, "y": 20})
T("script create", "script_manage", {"action": "create", "path": "res://test/r.gd", "content": "extends Node\n"})
T("resource query", "resource_query", {"action": "list", "path": "res://addons"})
T("project info", "project_info", {"action": "get_info"})
T("editor status", "editor_status", {"action": "get_info"})
T("debug perf", "debug_performance", {"action": "get_fps"})
T("filesystem write", "filesystem_file", {"action": "write", "path": "res://test/n.txt", "content": "x"})
T("shader manage", "shader_manage", {"action": "create", "path": "res://test/s.gdshader"})
T("tilemap create", "node_lifecycle", {"action": "create", "type": "TileMapLayer", "name": "TML", "parent_path": ""})
T("tilemap fill", "tilemap_cells", {"action": "fill_rect", "node_path": "TML", "rect": [0,0,3,3], "source_id": 0, "atlas_coords": [0,0]})
T("particles preset", "particles_manage", {"action": "list_presets"})
T("audio bus", "audio_bus", {"action": "list"})
T("navigation region", "navigation_manage", {"action": "create_region", "dim": "2d", "name": "Nav", "parent_path": ""})
T("refactor list_types", "refactor_batch", {"action": "list_types"})
T("qa check", "qa_check", {"action": "run", "assertions": [{"kind": "node_exists", "path": "Label"}]})
T("help index", "help_get", {"action": "index"})
T("builder tree", "builder_tree", {"action": "tree", "tree": {"type": "Panel", "name": "P"}})
T("composite ui", "composite_ui", {"action": "ui", "template": "dialog", "args": {"title": "t"}})
T("composite theme", "composite_theme", {"action": "theme", "theme_action": "list_presets"})
T("validate scene", "validate_scene", {"action": "validate"})
T("knowledge get", "knowledge_get", {"action": "get", "topic": "index"})
T("scene save", "scene_management", {"action": "save"})

# ---- report ----
passed = sum(1 for _, ok, _ in results if ok)
total = len(results)
print(f"[mcp_regression] widgets created {made}/{len(WIDGETS)}")
for label, ok, msg in results:
    if not ok:
        print(f"  [FAIL] {label} <- {msg}")
print(f"[mcp_regression] {passed}/{total} checks passed")
sys.exit(0 if passed == total else 1)
