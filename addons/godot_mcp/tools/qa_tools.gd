@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"


func get_tools() -> Array[Dictionary]:
	return [_definition("check", "Assert node_exists(path,type?), property_equals(path,property,value), or node_count(type,op,count). Returns all failures.",
		["run"], {"assertions": {"type": "array", "items": {"type": "object"}}}, ["assertions"])]


func execute(_key: String, args: Dictionary) -> Dictionary:
	if args.get("action", "run") != "run" or not args.get("assertions") is Array:
		return _error("Expected an assertions array for action run")
	var results := []
	var failed := 0
	for spec in args.assertions:
		var check := _check(spec) if spec is Dictionary else {"pass": false, "detail": "Expected an object"}
		results.append(check)
		if not check["pass"]: failed += 1
	var data := {"passed": failed == 0, "total": results.size(), "pass_count": results.size() - failed, "fail_count": failed, "results": results}
	if failed: return _error("QA failed: %d of %d" % [failed, results.size()], data, ["Inspect results where pass=false."])
	return _success(data, "All assertions passed")


func _check(spec: Dictionary) -> Dictionary:
	var kind := str(spec.get("kind", ""))
	var result := {"kind": kind, "pass": false, "detail": "Invalid assertion"}
	var type := str(spec.get("type", ""))
	if kind == "node_count":
		if not _get_edited_scene_root() or type == "": return result
		var actual := _find_nodes_by_type(type).size()
		var count := int(spec.get("count", 0))
		var op := str(spec.get("op", "=="))
		result.merge({"type": type, "op": op, "count": count, "actual": actual})
		result["pass"] = {"=": actual == count, "==": actual == count, ">=": actual >= count,
			"<=": actual <= count, ">": actual > count, "<": actual < count}.get(op, false)
	else:
		result.path = str(spec.get("path", ""))
		var node := _find_node_by_path(result.path) if result.path != "" else null
		if not node:
			result.detail = "Node not found or missing path"
			return result
		if kind == "node_exists":
			result["pass"] = type == "" or node.is_class(type)
		elif kind == "property_equals":
			result.property = str(spec.get("property", ""))
			if result.property not in node or not spec.has("value"): return result
			var actual = node.get(result.property)
			var expected = _deserialize_value(spec.value, actual)
			result.actual = _serialize_value(actual)
			result.expected = _serialize_value(expected)
			result["pass"] = is_same(actual, expected) or JSON.stringify(result.actual) == JSON.stringify(result.expected)
			if (actual is float or actual is int) and (expected is float or expected is int):
				result["pass"] = is_equal_approx(actual, expected)
	result.detail = "ok" if result["pass"] else "Assertion failed"
	return result
