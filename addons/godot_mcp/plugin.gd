@tool
extends EditorPlugin

const Server = preload("res://addons/godot_mcp/mcp_server.gd")
const AutoSave = preload("res://addons/godot_mcp/core/auto_save.gd")
const UpdateChecker = preload("res://addons/godot_mcp/core/update_checker.gd")
const STUDIO_URL := "https://www.vberai.com/zh-CN/studio"
const REPOSITORY := "https://github.com/DaxianLee/godot-mcp"
const EMAIL := "Aaron@vberai.com"
const SERVER_NAME := "godot-mcp"
const Dock = preload("res://addons/godot_mcp/ui/dock.gd")
const SETTINGS_PATH := "user://godot_mcp_settings.json"

const LOCALES := [
	"zh", "zh_TW", "en", "ja", "ko",
	"vi", "th", "id", "ms", "fil", "hi",
	"fr", "de", "es", "it", "pt",
	"pl", "ru", "tr",
	"ar",
]
const LANG_OPTIONS := [
	["zh", "中文"],
	["zh_TW", "繁體中文"],
	["en", "English"],
	["ja", "日本語"],
	["ko", "한국어"],
	["vi", "Tiếng Việt"],
	["th", "ไทย"],
	["id", "Bahasa Indonesia"],
	["ms", "Bahasa Melayu"],
	["fil", "Filipino"],
	["hi", "हिन्दी"],
	["fr", "Français"],
	["de", "Deutsch"],
	["es", "Español"],
	["it", "Italiano"],
	["pt", "Português"],
	["pl", "Polski"],
	["ru", "Русский"],
	["tr", "Türkçe"],
	["ar", "العربية"],
]
const RTL_LOCALES := ["ar", "he", "fa", "ur"]
var _i18n := {}          # locale -> {key: string}
var _locale := "en"

var mcp_server: Server
var auto_save: AutoSave
var dock: Dock
var _update_request: UpdateChecker
var auto_check_updates := true
var skipped_version := ""
var update_save_failed := false
var _port_fallback := {}
var _tab := "server"
var settings := {
	"port": 2000, "host": "127.0.0.1", "auto_start": false, "debug_mode": false,
	"lang": "", "disabled_tools": [], "collapsed_categories": ["*"]
}


func _enter_tree() -> void:
	Engine.set_meta("GodotMCPPlugin", self)
	_load_settings()
	_load_update_preferences()
	_load_translations()
	auto_save = AutoSave.new()
	add_child(auto_save)
	mcp_server = Server.new()
	mcp_server.name = "MCPServer"
	add_child(mcp_server)
	mcp_server.initialize(settings.port, settings.host, settings.debug_mode)
	mcp_server.set_disabled_tools(settings.disabled_tools)
	if settings.collapsed_categories == ["*"]:
		settings.collapsed_categories = mcp_server.get_tools_by_category().keys()
	settings.disabled_tools = mcp_server.get_disabled_tools()
	_create_dock()
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_update_dock_ui)
	add_child(timer)
	timer.start()
	if settings.auto_start:
		mcp_server.start()
		_port_fallback = mcp_server.get_port_fallback()
		_refresh_config_tab()
	_update_dock_ui()
	dock.visibility_changed.connect(_on_first_dock_open)
	_on_first_dock_open.call_deferred()


func _on_first_dock_open() -> void:
	if not dock or not dock.is_visible_in_tree(): return
	if not dock.visibility_changed.is_connected(_on_first_dock_open): return
	dock.visibility_changed.disconnect(_on_first_dock_open)
	_check_updates(false)


func _exit_tree() -> void:
	_cancel_update_check()
	if auto_save: auto_save.flush()

	if mcp_server:
		mcp_server.stop()
		mcp_server.queue_free()
		mcp_server = null

	if auto_save:
		auto_save.queue_free()
		auto_save = null

	if dock:
		dock._close_update()
		remove_control_from_docks(dock)
		dock.queue_free()
		dock = null

	if Engine.has_meta("GodotMCPPlugin"):
		Engine.remove_meta("GodotMCPPlugin")

	print("[Godot MCP] Plugin unloaded")


func _create_dock() -> void:
	dock = Dock.new()
	dock.setup(self)
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)


func _is_rtl() -> bool:
	return _locale in RTL_LOCALES


func _rebuild_dock() -> void:
	if dock: dock.rebuild()
	_update_dock_ui()


func _on_tab_pressed(tab_id: String) -> void:
	_tab = tab_id
	if dock: dock.show_page(tab_id)


func _update_dock_ui() -> void:
	if not dock: return
	dock.refresh()
	_apply_port_fallback()


func _open_link(url: String) -> void:
	if url not in [STUDIO_URL, REPOSITORY, REPOSITORY + "/issues", "mailto:" + EMAIL] and url != UpdateChecker.download_page(url):
		return
	if OS.shell_open(url) != OK:
		var dialog := AcceptDialog.new()
		dialog.title = "vberAI · Godot MCP"
		dialog.dialog_text = url
		dialog.dialog_hide_on_ok = true
		dialog.visibility_changed.connect(func():
			if not dialog.visible: dialog.queue_free())
		dock.add_child(dialog)
		dialog.popup_centered()


func _save_port(port: int) -> void:
	if mcp_server.is_running(): return
	var requested := clampi(port, 1024, 65535)
	if requested == settings.port: return
	settings.port = requested
	mcp_server.set_port(settings.port)
	_save_settings()
	_resync_configured_clients()
	_refresh_config_tab()
	_update_dock_ui()


func _on_start_pressed() -> void:
	if mcp_server.is_running(): return
	var port := dock.find_child("PortSpinBox", true, false) as SpinBox
	var previous := int(settings.port)
	var requested := int(port.value)
	mcp_server.set_port(requested)
	if not mcp_server.start():
		_show_message(_t("start_failed"))
		return
	_port_fallback = mcp_server.get_port_fallback()
	settings.port = _effective_port()
	port.value = settings.port
	mcp_server.set_port(settings.port)
	if previous != settings.port:
		_resync_configured_clients()
	_refresh_config_tab()
	_update_dock_ui()
	_save_settings()


func _on_stop_pressed() -> void:
	if mcp_server:
		mcp_server.stop()
	_port_fallback = {}
	_update_dock_ui()


func _on_auto_start_toggled(pressed: bool) -> void:
	settings.auto_start = pressed
	_save_settings()


func _on_lang_selected(idx: int) -> void:
	if idx < 0 or idx >= LANG_OPTIONS.size():
		return
	settings.lang = LANG_OPTIONS[idx][0]
	_save_settings()
	_locale = _detect_locale()
	call_deferred("_rebuild_dock")


func _on_debug_toggled(pressed: bool) -> void:
	settings.debug_mode = pressed
	if mcp_server:
		mcp_server.set_debug_mode(pressed)
	_save_settings()

func _read_plugin_version() -> String:
	var cfg := ConfigFile.new()
	if cfg.load("res://addons/godot_mcp/plugin.cfg") == OK:
		return String(cfg.get_value("plugin", "version", "0.0.0"))
	return "0.0.0"


func _check_updates(manual := true) -> void:
	if not dock or _update_request or (not manual and not auto_check_updates): return
	_update_request = UpdateChecker.new()
	add_child(_update_request)
	dock.set_checking(true)
	if manual: dock.show_update({"status": "checking"})
	_update_request.checked.connect(_on_update_checked.bind(manual), CONNECT_ONE_SHOT)
	_update_request.check(_read_plugin_version(), _locale, manual, skipped_version)


func _on_update_checked(result: Dictionary, manual: bool) -> void:
	_update_request.queue_free()
	_update_request = null
	dock.set_checking(false)
	if manual:
		# Closing a pending check must not reopen a window when the reply arrives.
		if dock.update_visible(): dock.show_update(result)
	elif auto_check_updates and result.status == "available":
		# A second editor may have skipped this release while the request was in flight.
		var prefs := ConfigFile.new()
		if prefs.load(_update_preferences_path()) == OK and prefs.get_value("updates", "skipped", "") == result.version:
			return
		dock.show_update(result)


func _cancel_update_check() -> void:
	if not _update_request: return
	_update_request.cancel_request()
	_update_request.queue_free()
	_update_request = null
	if dock: dock.set_checking(false)


# Update choices apply across projects. Keep them outside the add-on and project.
func _update_preferences_path() -> String:
	return EditorInterface.get_editor_paths().get_config_dir().path_join("godot_mcp_updates.cfg")


func _load_update_preferences() -> void:
	var prefs := ConfigFile.new()
	if prefs.load(_update_preferences_path()) != OK: return
	auto_check_updates = is_same(prefs.get_value("updates", "automatic", true), true)
	var skipped = prefs.get_value("updates", "skipped", "")
	skipped_version = skipped if skipped is String else ""


func _save_update_preference(key: String, value: Variant) -> void:
	var prefs := ConfigFile.new()
	var path := _update_preferences_path()
	prefs.load(path)
	prefs.set_value("updates", key, value)
	update_save_failed = prefs.save(path) != OK
	if dock: dock.show_update_save_error(update_save_failed)


func _on_auto_check_toggled(enabled: bool) -> void:
	auto_check_updates = enabled
	if not enabled: _cancel_update_check()
	_save_update_preference("automatic", enabled)


func _skip_update(version: String) -> void:
	skipped_version = version
	_save_update_preference("skipped", version)


func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var file = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if file:
			var json = JSON.new()
			var error = json.parse(file.get_as_text())
			if error == OK:
				var data = json.get_data()
				if data is Dictionary:
					for key in settings:
						if key != "host" and data.has(key) and typeof(data[key]) == typeof(settings[key]):
							settings[key] = data[key]
					settings.port = clampi(int(data.get("port", 2000)), 1024, 65535)
			file.close()


func _save_settings() -> void:
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(settings, "\t"))
		file.close()


func get_server() -> Node:
	return mcp_server


func start_server() -> void:
	_on_start_pressed()


func stop_server() -> void:
	_on_stop_pressed()


func _ai_clients() -> Array:
	var win := OS.get_name() == "Windows"
	var home := OS.get_environment("USERPROFILE") if win else OS.get_environment("HOME")
	var roaming := ""
	var localapp := ""
	if win:
		roaming = OS.get_environment("APPDATA")
		localapp = OS.get_environment("LOCALAPPDATA")
	elif OS.get_name() == "Linux":
		roaming = home + "/.config"
		localapp = roaming
	else:
		roaming = home + "/Library/Application Support"
		localapp = roaming
	var url := "http://127.0.0.1:%d/mcp" % _effective_port()
	return [
		{"id": "cursor", "name": "Cursor", "paths": [home + "/.cursor/mcp.json"],
			"fmt": "json", "key": "mcpServers", "entry": {"url": url}},
		{"id": "windsurf", "name": "Windsurf", "paths": [home + "/.codeium/windsurf/mcp_config.json"],
			"fmt": "json", "key": "mcpServers", "entry": {"serverUrl": url}},
		{"id": "trae", "name": "Trae", "paths": [roaming + "/Trae/User/mcp.json", roaming + "/Trae CN/User/mcp.json"],
			"fmt": "json", "key": "mcpServers", "entry": {"url": url},
			"scan": {"roots": [roaming, localapp], "name": "Trae", "rel": "User/mcp.json"}},
		{"id": "vscode", "name": "VS Code", "paths": [roaming + "/Code/User/mcp.json", roaming + "/Code - Insiders/User/mcp.json"],
			"fmt": "json", "key": "servers", "entry": {"type": "http", "url": url},
			"scan": {"roots": [roaming, localapp], "name": "Code", "rel": "User/mcp.json"}},
		{"id": "kiro", "name": "Kiro", "paths": [home + "/.kiro/settings/mcp.json"],
			"fmt": "json", "key": "mcpServers", "entry": {"type": "streamable-http", "url": url, "disabled": false, "autoApprove": []}},
		{"id": "qoder", "name": "Qoder", "paths": [roaming + "/Qoder/SharedClientCache/mcp.json", localapp + "/Qoder/SharedClientCache/mcp.json"],
			"fmt": "json", "key": "mcpServers", "entry": {"url": url},
			"scan": {"roots": [roaming, localapp], "name": "Qoder", "rel": "SharedClientCache/mcp.json"}},
		{"id": "codex", "name": "Codex", "paths": [home + "/.codex/config.toml"],
			"fmt": "toml", "key": "", "entry": {}},
		{"id": "devin", "name": "Devin", "paths": [roaming + "/Devin/User/mcp.json", localapp + "/Devin/User/mcp.json"],
			"fmt": "json", "key": "servers", "entry": {"type": "http", "url": url},
			"scan": {"roots": [roaming, localapp], "name": "Devin", "rel": "User/mcp.json"}},
	]


func _client_path(client: Dictionary) -> String:
	var paths: Array = client.get("paths", [])
	for p in paths:
		if FileAccess.file_exists(String(p)):
			return String(p)
	var scanned := _scan_for_config(client)
	if scanned != "":
		return scanned
	return String(paths[0]) if paths.size() > 0 else ""


func _scan_for_config(client: Dictionary) -> String:
	var scan: Dictionary = client.get("scan", {})
	if scan.is_empty():
		return ""
	var want := String(scan.get("name", "")).to_lower()
	var rel := String(scan.get("rel", ""))
	if want == "" or rel == "":
		return ""
	for root in scan.get("roots", []):
		var dir := DirAccess.open(String(root))
		if dir == null:
			continue
		dir.list_dir_begin()
		var sub := dir.get_next()
		while sub != "":
			if dir.current_is_dir() and sub != "." and sub != "..":
				var low := sub.to_lower()
				if low == want or low.begins_with(want + " ") or low.begins_with(want + "-"):
					var candidate := String(root).path_join(sub).path_join(rel)
					if FileAccess.file_exists(candidate):
						dir.list_dir_end()
						return candidate
			sub = dir.get_next()
		dir.list_dir_end()
	return ""


func _read_text_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return ""
	var t := f.get_as_text()
	f.close()
	return t


func _write_text_file(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(text)
	f.close()
	return true


func _toml_section() -> String:
	return "[mcp_servers.%s]" % SERVER_NAME


func _toml_has_server(text: String) -> bool:
	for line in text.split("\n"):
		if line.strip_edges() == _toml_section():
			return true
	return false


func _toml_add_server(text: String, url: String) -> String:
	if _toml_has_server(text):
		return text
	var t := text
	if t != "" and not t.ends_with("\n"):
		t += "\n"
	t += "\n%s\nurl = \"%s\"\n" % [_toml_section(), url]
	return t


func _toml_remove_server(text: String) -> String:
	var out: Array = []
	var skip := false
	for line in text.split("\n"):
		var s := line.strip_edges()
		if s == _toml_section():
			skip = true
			continue
		if skip:
			if s.begins_with("["):
				skip = false
				out.append(line)
			continue
		out.append(line)
	return "\n".join(out)


func _read_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return {}
	var txt := f.get_as_text()
	f.close()
	var d = JSON.parse_string(txt)
	return d if d is Dictionary else {}


func _write_json_file(path: String, data: Dictionary) -> bool:
	var d := path.get_base_dir()
	if d != "" and not DirAccess.dir_exists_absolute(d):
		DirAccess.make_dir_recursive_absolute(d)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	return true


func _client_configured(client: Dictionary) -> bool:
	var path := _client_path(client)
	if not FileAccess.file_exists(path):
		return false
	if String(client.get("fmt", "json")) == "toml":
		return _toml_has_server(_read_text_file(path))
	var top = _read_json_file(path).get(String(client.get("key", "mcpServers")))
	return top is Dictionary and top.has(SERVER_NAME)


func _do_client_add(client: Dictionary) -> void:
	var path := _client_path(client)
	if not FileAccess.file_exists(path):
		push_warning("[Godot MCP] config file not found for " + String(client.name))
		_show_message(_t("config_failed_detail").format([String(client.name)]))
		return
	var url := "http://127.0.0.1:%d/mcp" % _effective_port()
	var ok := false
	if String(client.get("fmt", "json")) == "toml":
		ok = _write_text_file(path, _toml_add_server(_read_text_file(path), url))
	else:
		var parsed = JSON.parse_string(_read_text_file(path))
		var key := String(client.get("key", "mcpServers"))
		if not parsed is Dictionary or (parsed.has(key) and not parsed[key] is Dictionary):
			_show_message(_t("config_failed"))
			return
		var d: Dictionary = parsed
		if not d.has(key):
			d[key] = {}
		if d[key].has(SERVER_NAME) and not d[key][SERVER_NAME] is Dictionary:
			_show_message(_t("config_failed"))
			return
		var entry: Dictionary = d[key].get(SERVER_NAME, {})
		if entry.is_empty():
			entry = client.entry
		else:
			entry["serverUrl" if client.entry.has("serverUrl") else "url"] = url
		d[key][SERVER_NAME] = entry
		ok = _write_json_file(path, d)
	if ok:
		print("[Godot MCP] configured " + String(client.name))
		_refresh_config_tab()
	else:
		push_warning("[Godot MCP] failed to configure " + String(client.name))
		_show_message(_t("config_failed"))


func _show_message(msg: String) -> void:
	var dlg := AcceptDialog.new()
	dlg.title = "vberAI · Godot MCP"
	dlg.dialog_text = msg
	dlg.exclusive = false
	dlg.confirmed.connect(dlg.queue_free)
	dlg.canceled.connect(dlg.queue_free)
	EditorInterface.get_base_control().add_child(dlg)
	dlg.popup_centered()

func _do_client_remove(client: Dictionary) -> void:
	var path := _client_path(client)
	if not FileAccess.file_exists(path):
		_refresh_config_tab()
		return
	if String(client.get("fmt", "json")) == "toml":
		_write_text_file(path, _toml_remove_server(_read_text_file(path)))
	else:
		var d := _read_json_file(path)
		var key := String(client.get("key", "mcpServers"))
		if d.get(key) is Dictionary and d[key].has(SERVER_NAME):
			d[key].erase(SERVER_NAME)
			_write_json_file(path, d)
	print("[Godot MCP] removed from " + String(client.name))
	_refresh_config_tab()


func _effective_port() -> int:
	if mcp_server != null and mcp_server.has_method("get_active_port"):
		var p := int(mcp_server.get_active_port())
		if p > 0:
			return p
	return int(settings.port)


func _apply_port_fallback() -> void:
	if not dock:
		return
	var notice = dock.find_child("PortFallbackLabel", true, false) as Label
	if not notice:
		return
	if _port_fallback.is_empty():
		notice.visible = false
		return
	notice.text = _t("port_fallback_notice") % [
		int(_port_fallback.get("requested", 0)), int(_port_fallback.get("actual", 0))]
	notice.visible = true


func _resync_configured_clients() -> void:
	for client in _ai_clients():
		if not _client_configured(client):
			continue
		if String(client.get("fmt", "json")) == "toml":
			var path := _client_path(client)
			var rows := _read_text_file(path).split("\n")
			var inside := false
			for i in rows.size():
				var row := rows[i].strip_edges()
				if row.begins_with("["): inside = row == _toml_section()
				if inside and row.get_slice("=", 0).strip_edges() == "url":
					rows[i] = 'url = "http://127.0.0.1:%d/mcp"' % _effective_port()
					if not _write_text_file(path, "\n".join(rows)): _show_message(_t("config_failed"))
					break
		else:
			_do_client_add(client)


func _refresh_config_tab() -> void:
	if dock: dock.refresh_config()


func _open_dir(dir: String) -> void:
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	OS.shell_open(dir)


func _load_translations() -> void:
	_i18n.clear()
	for loc in LOCALES:
		var p := "res://addons/godot_mcp/i18n/%s.po" % loc
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			if f:
				_i18n[loc] = _parse_po(f.get_as_text())
				f.close()
	_locale = _detect_locale()
	if not _i18n.has(_locale):
		_locale = "en"


func _detect_locale() -> String:
	var pinned := String(settings.get("lang", "")).strip_edges()
	if pinned != "" and pinned in LOCALES:
		return pinned
	var code := TranslationServer.get_tool_locale()
	if code.is_empty(): code = TranslationServer.get_locale()
	return _normalize_locale(code)


func _normalize_locale(code: String) -> String:
	code = code.strip_edges().to_lower()
	if code.begins_with("zh"):
		return "zh_TW" if (code.contains("tw") or code.contains("hk")) else "zh"
	for loc in LOCALES:
		if code == String(loc).to_lower():
			return loc
	var two := code.substr(0, 2)
	return two if two in LOCALES else "en"


func _t(key: String) -> String:
	var d: Dictionary = _i18n.get(_locale, {})
	if d.has(key) and String(d[key]) != "":
		return String(d[key])
	var en: Dictionary = _i18n.get("en", {})
	if en.has(key) and String(en[key]) != "":
		return String(en[key])
	return key


func _cat_display(cat: String) -> String:
	var k := "cat_" + cat
	var v := _t(k)
	return cat if v == k else v


func _tool_detail(desc: String, name: String) -> String:
	var key := "tooldetail_" + name
	var loc := _t(key)
	if loc != key and loc != "":
		return loc
	var parts := desc.split("\n\n", false)
	if parts.size() >= 2:
		var rest := ""
		for i in range(1, parts.size()):
			rest += parts[i] + "\n\n"
		return rest.strip_edges().get_slice("\n", 0)
	return desc.get_slice("\n", 0)


func _parse_po(text: String) -> Dictionary:
	var out := {}
	var cur_id := ""
	var mode := ""  # "id" | "str"
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("msgid "):
			cur_id = _po_unquote(line.substr(6))
			mode = "id"
		elif line.begins_with("msgstr "):
			var s := _po_unquote(line.substr(7))
			if cur_id != "":
				out[cur_id] = s
			mode = "str"
		elif line.begins_with("\""):
			var frag := _po_unquote(line)
			if mode == "id":
				cur_id += frag
			elif mode == "str" and cur_id != "":
				out[cur_id] = String(out.get(cur_id, "")) + frag
	return out


func _po_unquote(s: String) -> String:
	s = s.strip_edges()
	if s.begins_with("\""):
		s = s.substr(1)
	if s.ends_with("\""):
		s = s.substr(0, s.length() - 1)
	s = s.replace("\\n", "\n").replace("\\t", "\t").replace("\\\"", "\"").replace("\\\\", "\\")
	return s


func _toggle_tool(enabled: bool, key: String) -> void:
	settings.disabled_tools.erase(key)
	if not enabled: settings.disabled_tools.append(key)
	mcp_server.set_disabled_tools(settings.disabled_tools)
	dock.refresh()
	_save_settings()


func _bulk_tools(operation: String, category: String) -> void:
	var groups := mcp_server.get_tools_by_category()
	if operation in ["btn_expand_all", "btn_collapse_all"]:
		dock.find_child("ToolSearch", true, false).text = ""
		settings.collapsed_categories = [] if operation == "btn_expand_all" else groups.keys()
	else:
		for key in groups:
			if category != "" and category != key: continue
			for item in groups[key]:
				var name := str(key) + "_" + str(item.name)
				settings.disabled_tools.erase(name)
				if operation == "btn_deselect_all": settings.disabled_tools.append(name)
		mcp_server.set_disabled_tools(settings.disabled_tools)
	_save_settings()
	dock.refresh_tools.call_deferred()


func _mcp_client_config_json() -> String:
	return '{\n  "mcpServers": {\n    "godot-mcp": {\n      "url": "http://127.0.0.1:%d/mcp"\n    }\n  }\n}' % _effective_port()


func _cli_commands() -> Array:
	var url := "http://127.0.0.1:%d/mcp" % _effective_port()
	return [
		{"label": "Codex", "cmd": "codex mcp add godot-mcp --url " + url},
		{"label": "Claude", "cmd": "claude mcp add --transport http godot-mcp " + url},
		{"label": "Gemini", "cmd": "gemini mcp add godot-mcp " + url + " --transport http"},
	]


func _copy_to_clipboard(text: String, btn: Button) -> void:
	DisplayServer.clipboard_set(text)
	if btn:
		var old := btn.text
		btn.text = _t("copied")
		await get_tree().create_timer(1.2).timeout
		if is_instance_valid(btn): btn.text = old
