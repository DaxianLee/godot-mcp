extends SceneTree

## Only used by game_run with the bridge enabled. No changes to project.godot.
func _initialize() -> void:
	var bridge := preload("res://addons/godot_mcp/runtime/mcp_runtime_bridge.gd").new()
	bridge.name = "MCPRuntimeBridge"
	root.add_child(bridge)
	var path := OS.get_cmdline_user_args()[1]
	if change_scene_to_file(path) != OK:
		push_error("Cannot run " + path)
		quit(1)
