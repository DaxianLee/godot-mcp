@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

var catalog := []


func get_tools() -> Array[Dictionary]:
	return [_definition("get", "Discover enabled tools. Use index, category with a category name, or tool with a full tool name for its schema.",
		["index", "category", "tool"], {"category": "string", "tool": "string"}, [])]


func execute(_key: String, args: Dictionary) -> Dictionary:
	var action = args.get("action", "index")
	var categories := {}
	for item in catalog:
		if action == "tool" and item.name == args.get("tool"): return _success(item)
		var category: String = item.name.get_slice("_", 0)
		if not categories.has(category): categories[category] = []
		var record := {"tool": item.name, "actions": item.inputSchema.properties.action.get("enum", [])}
		if action == "category":
			record.description = item.description
		else:
			record.desc = item.description.get_slice("\n", 0).left(90)
		categories[category].append(record)
	if action == "tool": return _error("Unknown tool")
	if action == "category":
		var key = args.get("category")
		if not categories.has(key): return _error("Unknown category")
		return _success({"category": key, "tools": categories[key], "count": categories[key].size()})
	return _success({"tool_count": catalog.size(), "category_count": categories.size(), "categories": categories,
		"note": "Use help_get with action=tool and tool=<name> for a full schema."})
