@tool
extends EditorPlugin
## Only run in the disposable project created by test_updates.py.
var plugin
var dock


func _enter_tree() -> void:
	var home := OS.get_environment("MCP_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().begins_with(home) or not FileAccess.file_exists("res://.scenario"):
		return
	get_tree().create_timer(35).timeout.connect(get_tree().quit.bind(1))
	_run.call_deferred()


func _scenario(value: String) -> void:
	var file := FileAccess.open("res://.scenario", FileAccess.WRITE)
	file.store_string(value)
	file.close()


func _wait() -> void:
	while plugin._update_request: await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame


func _item(key: String) -> Node:
	if not dock.update_visible(): return null
	return dock._release.find_child(key, true, false)


func _close() -> void:
	_item("CloseUpdate").pressed.emit()
	await get_tree().process_frame


func _manual(scenario: String) -> void:
	_scenario(scenario)
	dock._check_button.pressed.emit()
	assert(dock._check_button.disabled and dock.update_visible())
	assert(_item("UpdateTitle").text == plugin._t("update_checking"))
	plugin._check_updates()
	await _wait()
	assert(not dock._check_button.disabled and dock.update_visible(), scenario)


func _run() -> void:
	await get_tree().create_timer(1.5).timeout
	plugin = Engine.get_meta("GodotMCPPlugin")
	assert(plugin._update_preferences_path().begins_with(OS.get_environment("MCP_TEST_HOME")))
	dock = plugin.dock
	# Newer editors wrap legacy plugin panels in an EditorDock.
	var child: Node = dock
	while child.get_parent() and not child.get_parent() is TabContainer:
		child = child.get_parent()
	var tabs := child.get_parent() as TabContainer
	if tabs: tabs.current_tab = tabs.get_tab_idx_from_control(child)
	await get_tree().process_frame
	if not dock.is_visible_in_tree():
		push_error("Could not select the MCP dock in the test editor")
		get_tree().quit(1)
		return
	await _wait()
	assert(dock.update_visible() and plugin.opened.is_empty())
	assert(_item("ReleaseNotes").get_parsed_text() == "Notes [b]plain text[/b]")
	_item("DownloadUpdate").pressed.emit()
	assert(plugin.opened == ["https://www.vberai.com/zh-CN/game-engines/godot"])
	_item("SkipUpdate").pressed.emit()
	await get_tree().process_frame
	assert(not dock.update_visible() and plugin.skipped_version == "9.10.0")
	plugin._check_updates(false)
	await _wait()
	assert(not dock.update_visible())
	plugin._locale = "zh_TW"
	plugin._rebuild_dock()
	await _manual("available")
	assert(_item("SkipUpdate").text.contains("9.10.0"))
	await _close()
	print("PASS startup, matching changelog, download, skip and manual override")

	_scenario("disabled")
	dock.find_child("AutoUpdateCheck", true, false).button_pressed = false
	plugin._check_updates(false)
	assert(not plugin._update_request)
	plugin.auto_check_updates = true
	plugin.skipped_version = ""
	plugin._load_update_preferences()
	assert(not plugin.auto_check_updates and plugin.skipped_version == "9.10.0")
	plugin._locale = "fr"
	plugin._rebuild_dock()
	await _manual("fallback")
	assert(_item("ReleaseNotes").text == "English")
	_item("DownloadUpdate").pressed.emit()
	assert(plugin.opened.back() == "https://www.vberai.com/game-engines/godot")
	for url in ["https://example.invalid/", "https://www.vberai.com/game-engines/godot?x=1",
			"https://www.vberai.com/game-engines/godot/../", "file:///example"]:
		plugin._open_link(url)
	assert(plugin.opened.size() == 2)
	await _close()
	await _manual("current")
	assert(_item("ReleaseNotes") and not _item("DownloadUpdate"))
	await _close()
	await _manual("older")
	assert(not _item("ReleaseNotes") and not _item("DownloadUpdate"))
	await _close()
	print("PASS preferences, fallback notes, download restrictions and downgrade guard")

	for scenario in ["invalid", "unavailable", "wrong", "broken", "redirect", "oversize", "timeout"]:
		await _manual(scenario)
		assert(_item("UpdateTitle").text == plugin._t("update_failed"), scenario)
		assert(not _item("DownloadUpdate"))
		await _close()
	_scenario("slow")
	dock._check_button.pressed.emit()
	await _close()
	await _wait()
	assert(not dock.update_visible())
	dock.find_child("AutoUpdateCheck", true, false).button_pressed = true
	_scenario("unavailable")
	plugin._check_updates(false)
	await _wait()
	assert(not dock.update_visible())
	_scenario("slow")
	plugin._check_updates(false)
	dock.find_child("AutoUpdateCheck", true, false).button_pressed = false
	await get_tree().create_timer(0.6).timeout
	assert(not dock.update_visible() and not dock._check_button.disabled)
	print("PASS update panel, response errors, timeout, dismiss and cancellation")
	get_tree().quit()
