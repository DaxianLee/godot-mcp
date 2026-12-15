#!/usr/bin/env python3
"""Check two live action runs and export per-action evidence without payloads."""
import argparse
import csv
import json
import re
from collections import defaultdict
from pathlib import Path

TESTS = Path(__file__).resolve().parents[1]
# These generic properties are unused by the input and capture handlers.
UNUSED = {tool: {"path", "property", "value"} for tool in ("runtime_input", "runtime_capture")}
# State replaces guidance in the editor. Screenshots expose a single PNG field.
REMOVED = {
    "animation_tween": {"note"}, "debug_profiler": {"note"}, "editor_undo_redo": {"note"},
    "editor_notification": {"note"}, "editor_status": {"message"}, "scene_capture": {"image_base64"},
}


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def require(condition, message):
    if not condition:
        raise ValueError(message)


def load_run(path):
    catalog = read(path / "catalog.json")
    calls = defaultdict(list)
    for r in read(path / "calls.json"):
        calls[r["tool"], r["action"]].append(r)
    expected = set()
    for name, schema in catalog.items():
        actions = schema["properties"]["action"]["enum"]
        require(actions and len(set(actions)) == len(actions), f"Empty or duplicate actions in {name}")
        expected.update((name, a) for a in actions)
    require(expected == calls.keys(), f"Coverage mismatch in {path}: {expected ^ calls.keys()}")
    return catalog, calls


def signatures(rows):
    return {json.dumps(row["args"], sort_keys=True) for row in rows}


def fields(rows):
    return {key for row in rows if row.get("responded") for key in row["keys"]}


def reference_result(rows):
    if not rows:
        return "原生扩展"
    if not all(row.get("responded") for row in rows):
        return "调用报错"
    if not all(row["ok"] for row in rows):
        return "行为检查未通过"
    return "调用成功"


def compare(native, cpp, output):
    tools, calls = load_run(native)
    reference, other = load_run(cpp)
    require(not read(native / "failures.json"), "Native action failures")
    require(not read(native / "diagnostics.json"), "Unexpected Godot diagnostic")
    require(read(native / "exit.json") == 0, "Unclean shutdown")
    negatives = read(native / "negative.json")
    require(negatives and all(r["rejected"] for r in negatives), "Expected rejection did not occur")
    baseline = read(TESTS / "fixtures/cpp_actions.json")
    require({(k, a) for k, v in baseline.items() for a in v} == other.keys(), "C++ baseline drift")
    require(other.keys() <= calls.keys(), f"Missing C++ actions: {other.keys() - calls.keys()}")
    index = (TESTS.parent / "docs/TOOLS.md").read_text(encoding="utf-8")
    rows = re.findall(r"^\| \x60(\w+)\x60 \| (.+) \|$", index, re.MULTILINE)
    documented = [(k, a) for k, row in rows for a in re.findall(r"\x60(\w+)\x60", row)]
    require(len(rows) == len(tools) and sorted(documented) == sorted(calls), "Tool index drift")
    for name, schema in reference.items():
        current = tools[name]
        missing = schema["properties"].keys() - current["properties"].keys() - UNUSED.get(name, set())
        require(not missing, f"{name}: missing input fields {missing}")
        required = set(current.get("required", [])) - set(schema.get("required", []))
        require(not required, f"{name}: stricter required fields {required}")
        for key in schema["properties"].keys() & current["properties"].keys():
            before, after = schema["properties"][key], current["properties"][key]
            if "type" in before and "type" in after:
                require(before["type"] == after["type"], f"{name}: changed type of {key}")
    report = []
    for tool, action in documented:
        now, then = calls[tool, action], other.get((tool, action), [])
        label = f"{tool}.{action}"
        require(all(r["ok"] for r in now), f"{label}: failed native invocation")
        common = signatures(now) & signatures(then)
        if then:
            require(common, f"{label}: no identical input case")
        removed = fields(then) - fields(now)
        require(removed <= REMOVED.get(tool, set()), f"{label}: missing output fields {removed}")
        report.append((tool, action, "通过", len(now), reference_result(then), len(then),
                       len(common), " ".join(sorted(removed)), " ".join(sorted(fields(now) - fields(then))) if then else ""))
    with output.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(("工具", "动作", "原生结果", "原生调用次数", "C++ 结果", "C++ 调用次数",
                         "共同参数样例数", "仅 C++ 返回的字段", "仅原生返回的字段"))
        writer.writerows(report)
    print(f"{len(calls)} native actions, {len(other)} shared, {len(calls) - len(other)} native-only, "
          f"{len(negatives)} invalid requests rejected")
    print(f"Reference failures recorded: {len(read(cpp / 'failures.json'))}. Check its editor.log separately.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("native", type=Path)
    parser.add_argument("cpp", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    compare(args.native, args.cpp, args.output)
