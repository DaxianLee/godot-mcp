#!/usr/bin/env python3
"""scene_capture -> builder_tree round-trip test.

Builds a small known tree, captures it, reconstructs from the capture, and
verifies the reconstructed tree has matching type/name/key-property fields.
"""
from __future__ import annotations
import json
import sys
import urllib.request
from pathlib import Path

DEFAULT_URL = "http://127.0.0.1:2000"


def _rpc(base, method, params=None, id_=1):
    body = json.dumps({"jsonrpc": "2.0", "id": id_, "method": method, "params": params or {}}).encode()
    req = urllib.request.Request(f"{base}/mcp", data=body,
        headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode())


def _call(base, name, args):
    r = _rpc(base, "tools/call", {"name": name, "arguments": args})
    return json.loads(r["result"]["content"][0]["text"])


SAMPLE_TREE = {
    "type": "VBoxContainer", "name": "Sample",
    "theme_overrides": {"constants": {"separation": 6}},
    "children": [
        {"type": "Label", "name": "Title", "properties": {"text": "Hello"}},
        {"type": "Button", "name": "OK", "properties": {"text": "OK"}},
        {"type": "HBoxContainer", "name": "Row", "children": [
            {"type": "Label", "name": "L", "properties": {"text": "L"}},
            {"type": "LineEdit", "name": "Input", "properties": {"placeholder_text": "..."}}
        ]}
    ]
}


def _normalize(node, ignore_paths=True):
    """Strip path/instance-id type fields so two captures can be compared."""
    keep = {}
    for k in ("type", "name", "child_count"):
        if k in node:
            keep[k] = node[k]
    if "properties" in node:
        keep["properties"] = node["properties"]
    if "children" in node:
        keep["children"] = [_normalize(c, ignore_paths) for c in node["children"]]
    return keep


def main():
    base = sys.argv[1].rstrip("/") if len(sys.argv) > 1 else DEFAULT_URL

    print(f"[1] builder_tree create sample subtree under scene root")
    r = _call(base, "builder_tree", {"action": "tree", "tree": SAMPLE_TREE, "action_name": "MCP: roundtrip"})
    assert r.get("success"), f"builder failed: {r}"
    root_path = r["data"]["root_path"]
    print(f"    OK  root={root_path}")

    print(f"[2] scene_capture from {root_path}")
    r1 = _call(base, "scene_capture", {"action": "capture", "root_path": root_path, "only_changed": True})
    assert r1.get("success"), r1
    captured1 = r1["data"]["tree"]
    print(f"    OK  {r1['data']['node_count']} nodes captured")

    # Reconstruct under a fresh sibling
    rebuild_spec = {"type": captured1["type"], "name": captured1["name"] + "_rebuilt"}
    if "properties" in captured1:
        rebuild_spec["properties"] = captured1["properties"]
    if "children" in captured1:
        rebuild_spec["children"] = captured1["children"]
    print(f"[3] builder_tree rebuild from capture")
    r2 = _call(base, "builder_tree", {"action": "tree", "tree": rebuild_spec, "action_name": "MCP: rebuilt"})
    assert r2.get("success"), r2
    rebuilt_root = r2["data"]["root_path"]
    print(f"    OK  rebuilt at {rebuilt_root}")

    print(f"[4] scene_capture rebuilt and compare structurally")
    r3 = _call(base, "scene_capture", {"action": "capture", "root_path": rebuilt_root, "only_changed": True})
    assert r3.get("success"), r3
    captured2 = r3["data"]["tree"]

    n1 = _normalize(captured1)
    n2 = _normalize(captured2)
    n2["name"] = n1["name"]  # mask the suffix we added
    if n1 != n2:
        print("    FAIL: captures differ after roundtrip (likely defaults filtering)")
        a = json.dumps(n1, sort_keys=True, indent=2)
        b = json.dumps(n2, sort_keys=True, indent=2)
        print(f"\n--- original ---\n{a}\n\n--- rebuilt ---\n{b}\n")
        return 1
    else:
        print(f"    OK  structures match after roundtrip")

    print("\nRoundtrip test complete.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
