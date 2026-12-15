@tool
extends RefCounted
class_name MCPActionSpec

## Declarative parameter validation for tool actions.
##
## Each tool exposes ACTION_SPECS as:
##   {
##     "<action_name>": {
##       "required": ["field1", "field2"],
##       "optional": ["field3"],
##       "enum":     {"field1": ["a","b","c"]},
##       "types":    {"field2": TYPE_INT}        # optional Variant.Type
##     }
##   }
##
## validate() returns:
##   { ok: bool, missing: [], unknown_action: bool, enum_violations: {field: [allowed]},
##     type_violations: {field: expected}, hints: [String] }


static func validate(action: String, args: Dictionary, spec: Dictionary) -> Dictionary:
	var result := {
		"ok": true,
		"missing": [],
		"unknown_action": false,
		"enum_violations": {},
		"type_violations": {},
		"hints": []
	}

	# Empty spec means tool is not declaring strictness — pass-through
	if spec.is_empty():
		return result

	if action.is_empty():
		result.ok = false
		result.hints.append("Missing 'action' field. Available: " + ", ".join(spec.keys()))
		result.unknown_action = true
		return result

	if not spec.has(action):
		result.ok = false
		result.unknown_action = true
		result.hints.append("Unknown action '%s'. Available: %s" % [action, ", ".join(spec.keys())])
		return result

	var rule: Dictionary = spec[action]
	var required: Array = rule.get("required", [])
	var enum_values: Dictionary = rule.get("enum", {})
	var types: Dictionary = rule.get("types", {})

	# Required field check
	for field in required:
		if not args.has(field) or args[field] == null:
			result.ok = false
			result.missing.append(field)
	if not result.missing.is_empty():
		result.hints.append("Missing required: " + ", ".join(result.missing))

	# Enum check
	for field in enum_values:
		if args.has(field) and args[field] != null:
			var allowed: Array = enum_values[field]
			if not allowed.has(args[field]):
				result.ok = false
				result.enum_violations[field] = allowed
				result.hints.append("Field '%s'='%s' must be one of: %s" % [
					field, str(args[field]), ", ".join(allowed)
				])

	# Type check (Variant.Type)
	for field in types:
		if args.has(field) and args[field] != null:
			var expected: int = types[field]
			var actual: int = typeof(args[field])
			if actual != expected and not _compatible(actual, expected):
				result.ok = false
				result.type_violations[field] = expected
				result.hints.append("Field '%s' expected type %d, got %d" % [field, expected, actual])

	return result


static func _compatible(actual: int, expected: int) -> bool:
	# int <-> float is fine
	if (actual == TYPE_INT and expected == TYPE_FLOAT) or \
	   (actual == TYPE_FLOAT and expected == TYPE_INT):
		return true
	# string <-> string_name <-> node_path
	if actual in [TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH] and \
	   expected in [TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH]:
		return true
	return false


## Helper for tools to format an inputSchema entry from a spec rule.
## Returns a JSONSchema-ish dict suitable for MCP tools/list responses.
static func to_schema(rule: Dictionary) -> Dictionary:
	var props := {}
	var required: Array = rule.get("required", []).duplicate()
	for field in required:
		props[field] = {"type": "string"}
	for field in rule.get("optional", []):
		props[field] = {"type": "string"}
	for field in rule.get("enum", {}):
		props[field] = {"type": "string", "enum": rule.enum[field]}
	return {
		"type": "object",
		"properties": props,
		"required": required
	}
