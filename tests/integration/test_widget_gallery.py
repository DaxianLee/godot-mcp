#!/usr/bin/env python3
"""Build, capture and validate the gallery in a disposable project.

Run test_undo_atomicity.py separately to exercise undo and redo.
"""
from __future__ import annotations
import argparse
import json
import sys
import urllib.request
import urllib.parse
import urllib.error
from pathlib import Path

DEFAULT_URL = "http://127.0.0.1:2000"


def _post(url: str, payload: dict, timeout: float = 35.0) -> dict:
    body = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": "application/json", "Accept": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _get(url: str, timeout: float = 5.0) -> dict:
    with urllib.request.urlopen(url, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _rpc(base: str, method: str, params: dict | None = None, id_: int = 1) -> dict:
    return _post(
        f"{base}/mcp",
        {"jsonrpc": "2.0", "id": id_, "method": method, "params": params or {}},
    )


def _tool_call(base: str, name: str, args: dict, id_: int = 1) -> dict:
    return _rpc(base, "tools/call", {"name": name, "arguments": args}, id_=id_)


def _unwrap_tool_result(rpc_result: dict) -> dict:
    """tools/call returns content[].text containing JSON-stringified tool result."""
    if "result" not in rpc_result:
        raise RuntimeError(f"RPC error: {rpc_result.get('error')}")
    content = rpc_result["result"].get("content", [])
    if not content:
        return {}
    return json.loads(content[0]["text"])


# ---------------------------------------------------------------------------
# Test steps
# ---------------------------------------------------------------------------

def step_health(base: str) -> None:
    print(f"[1] GET {base}/health")
    h = _get(f"{base}/health")
    assert h.get("status") == "ok", f"health status not ok: {h}"
    assert h.get("port") == urllib.parse.urlparse(base).port, f"unexpected port {h.get('port')}"
    assert h.get("running") is True, f"server not running: {h}"
    print(f"    OK  port={h['port']} version={h['version']} tools_count={h.get('tools_count')}")


def step_initialize(base: str) -> None:
    print(f"[2] initialize")
    r = _rpc(base, "initialize", {})
    assert "result" in r, f"initialize failed: {r}"
    meta = r["result"].get("meta")
    assert meta is not None, "initialize result missing 'meta'"
    assert "safety" in meta and "common_paths" in meta and "quick_reference" in meta, \
        f"meta missing required blocks: {meta}"
    print(f"    OK  meta has {len(meta)} keys; tools_overview entries={len(meta.get('tools_overview', []))}")


def step_tools_list(base: str) -> int:
    print(f"[3] tools/list")
    r = _rpc(base, "tools/list", {})
    tools = r["result"]["tools"]
    names = [t["name"] for t in tools]
    required_tools = ["builder_tree", "composite_ui", "scene_capture", "validate_scene", "knowledge_get"]
    for nt in required_tools:
        assert nt in names, f"tool '{nt}' missing from registry: {names}"
    print(f"    OK  {len(tools)} tools registered")
    return len(tools)


def step_knowledge_index(base: str) -> None:
    print(f"[4] knowledge_get topic=index")
    raw = _tool_call(base, "knowledge_get", {"action": "get", "topic": "index"})
    res = _unwrap_tool_result(raw)
    assert res.get("success") is True, f"knowledge_get failed: {res}"
    data = res.get("data", {})
    assert "topics" in data and "counts" in data, f"index missing topics/counts: {data}"
    print(f"    OK  topics={data['topics']}")


def step_builder_gallery(base: str, fixture: Path) -> dict:
    print(f"[5] builder_tree (gallery from {fixture.name})")
    spec = json.loads(fixture.read_text())
    raw = _tool_call(base, "builder_tree", {"action": "tree", "tree": spec, "action_name": "MCP: gallery"})
    res = _unwrap_tool_result(raw)
    assert res.get("success") is True, f"builder_tree failed: {res}"
    data = res.get("data", {})
    count = int(data.get("node_count", 0))
    assert count >= 90, f"expected >=90 nodes, got {count}"
    print(f"    OK  created {count} nodes under {data.get('root_path')}")
    return data


def step_capture(base: str, root_path: str) -> dict:
    print(f"[6] scene_capture (root={root_path})")
    raw = _tool_call(base, "scene_capture",
        {"action": "capture", "root_path": root_path, "only_changed": True})
    res = _unwrap_tool_result(raw)
    assert res.get("success") is True, f"scene_capture failed: {res}"
    data = res.get("data", {})
    nc = int(data.get("node_count", 0))
    assert nc >= 50, f"capture node_count {nc} < 50"
    print(f"    OK  captured {nc} nodes")
    return data


def step_validate(base: str) -> None:
    print(f"[7] validate_scene")
    raw = _tool_call(base, "validate_scene", {"action": "validate"})
    res = _unwrap_tool_result(raw)
    assert res.get("success") is True, f"validate_scene failed: {res}"
    summary = res.get("data", {}).get("summary", {})
    errors = int(summary.get("errors", 0))
    print(f"    summary: errors={errors} warnings={summary.get('warnings', 0)} info={summary.get('info', 0)}")
    if errors:
        for f in res["data"].get("findings", []):
            if f.get("severity") == "error":
                print(f"      ERROR  {f.get('node')}  {f.get('message')}")
    assert errors == 0, f"validate_scene reported {errors} errors"
    print(f"    OK")


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--url", default=DEFAULT_URL)
    p.add_argument("--fixture",
        default=str(Path(__file__).resolve().parent.parent / "fixtures" / "widget_gallery_spec.json"))
    args = p.parse_args()

    base = args.url.rstrip("/")
    fixture = Path(args.fixture)
    if not fixture.exists():
        print(f"fixture not found: {fixture}", file=sys.stderr)
        return 2

    print(f"Target: {base}\nFixture: {fixture}\n")
    try:
        step_health(base)
        step_initialize(base)
        step_tools_list(base)
        step_knowledge_index(base)
        gallery = step_builder_gallery(base, fixture)
        step_capture(base, gallery.get("root_path", "/root"))
        step_validate(base)
    except urllib.error.URLError as e:
        print(f"\nFAILED: cannot reach server — {e}", file=sys.stderr)
        print(f"        Make sure Godot is open with the addon enabled and listening on {base}", file=sys.stderr)
        return 1
    except AssertionError as e:
        print(f"\nFAILED: {e}", file=sys.stderr)
        return 1
    except Exception as e:
        print(f"\nFAILED: unexpected — {e}", file=sys.stderr)
        return 1

    print("\nAll automated checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
