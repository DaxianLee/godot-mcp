@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

const ACTIONS := {
	"inspect": ["get_scene_tree", "get_node_info", "get_property", "find_nodes", "get_performance"],
	"control": ["set_property", "call_method", "eval", "emit_signal", "pause", "resume", "quit"],
	"input": ["action_press", "action_release", "key", "mouse_click", "mouse_move", "type_text"],
	"capture": ["screenshot"]
}
var game


func _init(runner) -> void:
	game = runner


func get_tools() -> Array[Dictionary]:
	var common := {"path": "string", "property": "string", "value": {}, "timeout_ms": "integer"}
	return [
		_definition("inspect", "Read the live game tree and performance. Requires game_run play with bridge:true.", ACTIONS.inspect,
			common.merged({"name": "string", "type": "string", "max_depth": "integer", "max_nodes": "integer", "max": "integer"})),
		_definition("control", "Control the running game. Use current for its scene root.", ACTIONS.control,
			common.merged({"method": "string", "args": {"type": "array", "items": {}}, "signal": "string", "expression": "string"})),
		_definition("input", "Simulate input. Set action_name to the InputMap action for action_press / action_release.", ACTIONS.input,
			{"action_name": "string", "strength": "number", "x": "number", "y": "number", "button": "integer",
			"keycode": "integer", "pressed": "boolean", "text": "string", "timeout_ms": "integer"}),
		_definition("capture", "Capture the game viewport as a base64 PNG.", ACTIONS.capture, {"max_size": "integer", "timeout_ms": "integer"})
	]


func execute_async(key: String, args: Dictionary) -> Dictionary:
	var action := str(args.get("action", ""))
	if action not in ACTIONS.get(key, []): return _error("Invalid action for runtime_" + key)
	var timeout := 5000 if key == "capture" else (4000 if action == "eval" else 2000)
	return await game.request(action, args, clampi(args.get("timeout_ms", timeout), 1, 15000))
