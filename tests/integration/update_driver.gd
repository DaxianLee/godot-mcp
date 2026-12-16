@tool
extends EditorPlugin
## Only run in the disposable project created by test_updates.py.
var plugin
var dock


func _enter_tree() -> void:
	var home := OS.get_environment("MCP_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().begins_with(home) or not FileAccess.file_exists("res://.scenario"):
		return
	get_tree().create_timer(60).timeout.connect(get_tree().quit.bind(1))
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


func _check_pending() -> void:
	assert(dock._check_button.disabled and dock.update_visible())
	assert(dock._check_button.has_node("UpdateSpinner") and _item("UpdateSpinner"))
	assert(_item("UpdateTitle").text == plugin._t("update_checking"))
	assert(_item("InstalledVersion").text == "v" + plugin._read_plugin_version())
	assert(not _item("RetryUpdate") and not _item("DownloadUpdate"))


func _manual(scenario: String) -> void:
	_scenario(scenario)
	dock._check_button.pressed.emit()
	_check_pending()
	plugin._check_updates()
	await _wait()
	assert(not dock._check_button.disabled and dock.update_visible(), scenario)
	assert(not dock._check_button.has_node("UpdateSpinner") and not _item("UpdateSpinner"))


func _start_mcp() -> void:
	plugin.settings.port = int(OS.get_environment("MCP_TEST_PORT"))
	dock._port.value = plugin.settings.port
	assert(not dock._run.disabled)
	dock._run.pressed.emit()
	assert(plugin.mcp_server.is_running() and not dock._copy_endpoint.disabled)


func _rpc(method: String, params := {}) -> Dictionary:
	var client := HTTPRequest.new()
	client.timeout = 3.0
	add_child(client)
	var url := "http://127.0.0.1:%d/mcp" % plugin._effective_port()
	var body := JSON.stringify({"jsonrpc": "2.0", "id": 1, "method": method, "params": params})
	var err := client.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
	assert(err == OK)
	var response: Array = await client.request_completed
	client.queue_free()
	assert(response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200)
	var reply: Dictionary = JSON.parse_string(response[3].get_string_from_utf8())
	assert(reply.id == 1 and reply.has("result"))
	return reply.result


func _verify_mcp(phase: String) -> void:
	assert(not dock.update_visible() and not dock._backdrop)
	var hello := await _rpc("initialize", {"protocolVersion": "2025-06-18"})
	assert(hello.protocolVersion == "2025-06-18")
	var catalog := await _rpc("tools/list")
	assert(catalog.tools.size() == plugin.mcp_server.get_tool_count() and catalog.tools.size() > 0)
	var info := await _rpc("tools/call", {"name": "editor_status", "arguments": {"action": "get_info"}})
	assert(not info.isError and not info.structuredContent.data.godot_version.is_empty())
	print("PASS local MCP ", phase, " (", catalog.tools.size(), " tools)")


func _test_copy_endpoint() -> void:
	var btn: Button = dock._copy_endpoint
	assert(btn.disabled)
	btn.pressed.emit()
	assert(not dock.has_meta("test_copy"))
	_start_mcp()
	assert(not btn.disabled)
	btn.pressed.emit()
	assert(dock.get_meta("test_copy") == "http://127.0.0.1:%d/mcp" % plugin._effective_port())
	assert(btn.tooltip_text == plugin._t("copied"))
	plugin._on_stop_pressed()
	assert(btn.disabled and btn.get_node("CopyTimer").is_stopped())
	plugin._on_start_pressed()
	assert(not btn.disabled and btn.tooltip_text == plugin._t("btn_copy"))
	btn.pressed.emit()
	await get_tree().create_timer(1.8).timeout
	assert(btn.tooltip_text == plugin._t("btn_copy"))
	plugin._on_stop_pressed()
	print("PASS endpoint copy, stop, restart and feedback timeout")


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
	# Start the local service and use it before the first automatic check finishes.
	assert(plugin._update_request and dock._check_button.disabled)
	_start_mcp()
	await _verify_mcp("during startup timeout")
	assert(plugin._update_request)
	await _wait()
	assert(not dock._check_button.disabled)
	await _verify_mcp("after startup timeout")
	plugin._on_stop_pressed()
	_scenario("available")
	plugin._check_updates(false)
	await _wait()
	assert(dock.update_visible() and plugin.opened.is_empty())
	assert(_item("ReleaseArt") and _item("InstalledVersion").text == "v" + plugin._read_plugin_version())
	assert(_item("UpdateTitle").has_focus())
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
	for scenario in ["current_empty", "older"]:
		await _manual(scenario)
		assert(_item("UpdateTitle").text == plugin._t("update_no_update"))
		assert(not _item("ReleaseNotes") and not _item("DownloadUpdate"))
		await _close()
	dock.show_update({"status": "current", "version": "0.0.1", "notes": "outdated notes"})
	assert(not _item("ReleaseNotes") and not _item("DownloadUpdate"))
	await _close()
	await _manual("new_empty")
	assert(_item("ReleaseNotes").text == plugin._t("update_changelog_empty") and _item("DownloadUpdate"))
	await _close()
	print("PASS preferences, fallback notes, download restrictions and downgrade guard")

	for scenario in ["invalid", "wrong", "broken", "redirect", "oversize", "timeout"]:
		await _manual(scenario)
		assert(_item("UpdateTitle").text == plugin._t("update_failed"), scenario)
		assert(_item("RetryUpdate") and not _item("DownloadUpdate") and not _item("ReleaseNotes"))
		await _close()
	await _manual("unavailable")
	var dialog: Window = dock._release
	_scenario("retry_ok")
	_item("RetryUpdate").pressed.emit()
	_check_pending()
	plugin._check_updates()
	await _wait()
	assert(dock._release == dialog and _item("DownloadUpdate") and not _item("RetryUpdate"))
	await _close()
	await _manual("unavailable")
	_scenario("slow")
	_item("RetryUpdate").pressed.emit()
	_check_pending()
	await _close()
	await _wait()
	assert(not dock.update_visible())
	print("PASS retry in place and dismiss pending retry")
	dock.find_child("AutoUpdateCheck", true, false).button_pressed = true
	_scenario("slow")
	plugin._check_updates(false)
	# Simulate a second project skipping the release before this editor receives the reply.
	var prefs := ConfigFile.new()
	var path: String = plugin._update_preferences_path()
	assert(prefs.load(path) == OK)
	prefs.set_value("updates", "skipped", "9.11.0")
	assert(prefs.save(path) == OK)
	await _wait()
	assert(not dock.update_visible())
	print("PASS shared skip preference changed during check")
	_scenario("unavailable")
	plugin._check_updates(false)
	await _wait()
	assert(not dock.update_visible())
	_scenario("slow")
	plugin._check_updates(false)
	dock.find_child("AutoUpdateCheck", true, false).button_pressed = false
	await get_tree().create_timer(0.6).timeout
	assert(not dock.update_visible() and not dock._check_button.disabled)
	await _test_copy_endpoint()
	dock.find_child("AutoUpdateCheck", true, false).button_pressed = true
	_start_mcp()
	_scenario("shutdown")
	plugin._check_updates(false)
	await _wait()
	await _verify_mcp("after HTTP 503")
	_scenario("refused")
	plugin._check_updates(false)
	await _wait()
	assert(not dock._check_button.disabled)
	await _verify_mcp("after connection refused")
	await _manual("refused")
	assert(_item("RetryUpdate") and not _item("DownloadUpdate"))
	await _close()
	await _verify_mcp("after closing manual failure")
	plugin._on_stop_pressed()
	print("PASS update panel, response errors, timeout, dismiss and cancellation")
	get_tree().quit()
