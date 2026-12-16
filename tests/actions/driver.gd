@tool
extends EditorPlugin
## Loaded only by the disposable test project. Never mount it in a real project.
var mcp_server
var auto_save
var reference := false
var events := {}

func _enter_tree() -> void:
	set_process(false)
	if OS.get_environment("MCP_TEST_HOME").is_empty(): return
	if not FileAccess.file_exists("res://.actions-test") or not OS.get_user_data_dir().begins_with(OS.get_environment("MCP_TEST_HOME")):
		push_error("This test requires isolated editor storage")
		return
	set_process(true)
	reference = FileAccess.file_exists("res://.reference")
	var port := int(OS.get_environment("MCP_TEST_PORT"))
	if reference:
		Engine.set_meta("GodotMCPPlugin", self)
		mcp_server = ClassDB.instantiate("MCPServer")
		auto_save = ClassDB.instantiate("MCPAutoSave")
		add_child(mcp_server)
		add_child(auto_save)
		mcp_server.initialize(port, "127.0.0.1", false)
		mcp_server.start()
	else:
		var config := FileAccess.open("user://godot_mcp_settings.json", FileAccess.WRITE)
		config.store_string(JSON.stringify({"auto_start":true,"port":port,"lang":"en"}))
		config.close()
		var directory := EditorInterface.get_editor_paths().get_config_dir()
		if not directory.begins_with(OS.get_environment("MCP_TEST_HOME")):
			push_error("The editor configuration must be isolated")
			return
		var preferences := ConfigFile.new()
		preferences.set_value("updates", "automatic", false)
		preferences.save(directory.path_join("godot_mcp_updates.cfg"))
	_begin.call_deferred()

func _begin() -> void:
	await get_tree().create_timer(2).timeout
	if not reference:
		var plugin = Engine.get_meta("GodotMCPPlugin")
		mcp_server = plugin.mcp_server
		if not is_instance_valid(plugin.dock) or not plugin.dock.is_inside_tree() or not plugin.dock.find_child("Tab_server", true, false):
			push_error("Godot MCP dock did not load in the editor")
	var f := FileAccess.open("res://.ready", FileAccess.WRITE)
	f.store_string(str(mcp_server.get_active_port()))
	f.close()

func _process(_delta: float) -> void:
	if not FileAccess.file_exists("res://.actions-test"): return
	if FileAccess.file_exists("res://.quit"):
		if EditorInterface.is_playing_scene():
			EditorInterface.stop_playing_scene()
			return
		if EditorInterface.get_resource_filesystem().is_scanning(): return
		set_process(false)
		# Let deferred imports and debugger teardown finish with editor settings alive.
		await get_tree().create_timer(1.5).timeout
		get_tree().quit()
		return
	if not FileAccess.file_exists("res://.ready"): return
	if FileAccess.file_exists("res://.wait-for-scan") and not EditorInterface.get_resource_filesystem().is_scanning():
		DirAccess.remove_absolute("res://.wait-for-scan")
	var change := false
	var playing := EditorInterface.is_playing_scene()
	var running := EditorInterface.get_playing_scene()
	if events.get("playing") != playing or events.get("running") != running:
		events.playing = playing
		events.running = running
		change = true
	var base := EditorInterface.get_base_control()
	if base.has_node("MCPNotice") and not events.has("toast"):
		events.toast = true
		change = true
	for window in base.get_children() + get_window().get_children():
		if window is Window and window.visible and window.title.begins_with("ActionTest"):
			events[window.title] = window.get_class()
			if window is AcceptDialog:
				window.get_ok_button().pressed.emit()
			change = true
	if change:
		var f := FileAccess.open("res://.events", FileAccess.WRITE)
		f.store_string(JSON.stringify(events))

func _exit_tree() -> void:
	if reference and is_instance_valid(mcp_server):
		mcp_server.stop()
		Engine.remove_meta("GodotMCPPlugin")
