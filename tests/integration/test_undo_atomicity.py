#!/usr/bin/env python3
"""Check that one editor undo/redo restores the entire builder_tree transaction."""
from __future__ import annotations
import json, sys, urllib.request

DEFAULT_URL = "http://127.0.0.1:2000"


def _rpc(base, method, params=None):
    body = json.dumps({"jsonrpc": "2.0", "id": 1, "method": method, "params": params or {}}).encode()
    req = urllib.request.Request(f"{base}/mcp", data=body,
        headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())


def _call(base, name, args):
    r = _rpc(base, "tools/call", {"name": name, "arguments": args})
    return json.loads(r["result"]["content"][0]["text"])


def main():
    base = sys.argv[1].rstrip("/") if len(sys.argv) > 1 else DEFAULT_URL

    # Capture pre-state
    pre = _call(base, "scene_capture", {"action": "capture"})
    pre_count = pre["data"]["node_count"] if pre.get("success") else 0
    print(f"[1] pre-build node_count={pre_count}")

    spec = {
        "type": "VBoxContainer", "name": "UndoTest",
        "children": [
            {"type": "Label", "properties": {"text": "A"}},
            {"type": "Label", "properties": {"text": "B"}},
            {"type": "HBoxContainer", "children": [
                {"type": "Button", "properties": {"text": "X"}},
                {"type": "Button", "properties": {"text": "Y"}}
            ]}
        ]
    }
    expected_new = 6  # VBox + 2 Labels + HBox + 2 Buttons

    print(f"[2] builder_tree create {expected_new} nodes...")
    r = _call(base, "builder_tree", {
        "action": "tree", "tree": spec, "action_name": "MCP: undo atomicity test"
    })
    assert r.get("success"), f"build failed: {r}"
    print(f"    OK  created {r['data']['node_count']}")

    post = _call(base, "scene_capture", {"action": "capture"})
    post_count = post["data"]["node_count"] if post.get("success") else 0
    print(f"[3] post-build node_count={post_count}")

    delta = post_count - pre_count
    print(f"[4] delta = {delta} (expected ~{expected_new})")
    assert delta >= expected_new, f"expected at least {expected_new} new nodes, got {delta}"

    for action, expected in [("undo", pre_count), ("redo", post_count)]:
        result = _call(base, "editor_undo_redo", {"action": action})
        assert result["success"], result
        captured = _call(base, "scene_capture", {"action": "capture"})
        assert captured["success"], captured
        actual = captured["data"]["node_count"]
        assert actual == expected, (action, actual, expected)
        print(f"    OK  one {action} -> {actual} nodes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
