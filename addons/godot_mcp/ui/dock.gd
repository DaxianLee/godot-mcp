@tool
extends PanelContainer

const V = preload("res://addons/godot_mcp/ui/visuals.gd")
const PAGES := ["server", "tools", "config", "contact"]
const BULK := ["btn_select_all", "btn_deselect_all", "btn_expand_all", "btn_collapse_all"]
const CATEGORY_ICONS := {
	"scene": "layers", "node": "nodes", "resource": "cube", "script": "code", "project": "folder",
	"editor": "screen", "filesystem": "folder", "animation": "play", "audio": "sound", "ui": "tools",
	"builder": "nodes", "runtime": "pulse", "debug": "terminal", "help": "log", "game": "play",
	"validate": "check", "qa": "check", "composite": "layers", "tilemap": "tools", "shader": "code"
}
var v := V.new()
var plugin
var _tabs := {}
var _pages := {}
var _status: Label
var _card: PanelContainer
var _run: Button
var _metrics: Label
var _endpoint: Label
var _copy_endpoint: Button
var _port: SpinBox
var _search: LineEdit
var _tool_list: GridContainer
var _tool_count: Label
var _category_counts := {}
var _config: VBoxContainer
var _active := false
var _scroll: ScrollContainer
var _scroll_positions := {}
var _page := ""
var _wide := false
var _compact := true
var _badge: Label
var _save: Button
var _config_status: Label
var _manual := false
var _stage: PanelContainer
var _dot: Control
var _step_buttons: Array[Button] = []
var _version_button: Button
var _check_button: Button
var _update_error: Label
var _release: Window
var _backdrop: CanvasLayer


func setup(controller) -> void:
	plugin = controller
	name = "vberAI MCP"
	auto_translate_mode = Control.AUTO_TRANSLATE_MODE_DISABLED
	custom_minimum_size = Vector2(v.px(300), v.px(246))
	add_theme_stylebox_override("panel", v.box(V.BG, 5))
	resized.connect(_check_width, CONNECT_DEFERRED)
	rebuild()


func _t(key: String) -> String:
	return plugin._t(key)


func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func _row(parent: Node, gap := 8) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", v.px(gap))
	parent.add_child(row)
	return row


func _stack(parent: Node, gap := 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", v.px(gap))
	parent.add_child(box)
	return box


func _pad(parent: Node, x: int, top: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, v.px(x))
	margin.add_theme_constant_override("margin_top", v.px(top))
	margin.add_theme_constant_override("margin_bottom", v.px(bottom))
	parent.add_child(margin)
	return margin


func _label(parent: Node, text: String, size := 12, color := V.INK, bold := false) -> Label:
	var label := Label.new()
	label.text = text
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.font(label, size, color, bold)
	parent.add_child(label)
	return label


func _flex(item: Control) -> void:
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if item is Label: item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _glyph(parent: Node, key: String, color := V.SUB, size := 16) -> TextureRect:
	var image := TextureRect.new()
	image.texture = v.icon(key, size, color)
	image.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(image)
	return image


func _button(parent: Node, text: String, fn: Callable, primary := false, subtle := false) -> Button:
	var btn := Button.new()
	btn.text = text
	v.button(btn, primary, subtle)
	if fn.is_valid(): btn.pressed.connect(fn)
	parent.add_child(btn)
	return btn


func _line(parent: Node) -> void:
	var line := ColorRect.new()
	line.color = V.LINE
	line.custom_minimum_size.y = maxf(1, v.px(0.5))
	parent.add_child(line)


func _check_width() -> void:
	# A dock can lose a scrollbar's width when the layout changes. Keep that
	# small adjustment from bouncing back and forth between two layouts.
	var wide := size.x >= v.px(674 if _wide else 690)
	var compact := size.x < v.px(548 if _compact else 532)
	if _wide == wide and _compact == compact: return
	_wide = wide
	_compact = compact
	rebuild.call_deferred()


func _panel(parent: Node, style: StyleBoxFlat) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	return panel


func _wrapped(parent: Node, text: String, size := 12, color := V.SUB, bold := false) -> Label:
	var label := _label(parent, text, size, color, bold)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func rebuild() -> void:
	var query := _search.text if is_instance_valid(_search) else ""
	var port := int(_port.value) if is_instance_valid(_port) else int(plugin.settings.port)
	if _page: _scroll_positions[_page] = _scroll.scroll_vertical
	_clear(self)
	_tabs.clear()
	_pages.clear()
	_step_buttons.clear()
	_badge = null
	_version_button = null
	_page = ""
	layout_direction = Control.LAYOUT_DIRECTION_RTL if plugin._is_rtl() else Control.LAYOUT_DIRECTION_LTR
	var body := _stack(self, 0)
	# Measure the finished layout, after translated labels can wrap or clip.
	body.hide()
	_header(body)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(_scroll)
	var content := _stack(_pad(_scroll, 26 if _wide else 13, 22 if _wide else 14, 16), 0)
	for key in PAGES:
		var page := _stack(content, 18 if _wide else 12)
		page.name = "Tab" + key.capitalize()
		page.visible = false
		_pages[key] = page
	_server_page(_pages.server)
	set_checking(plugin._update_request != null)
	_port.value = port
	_tools_page(_pages.tools)
	_search.text = query
	_config = _pages.config
	refresh_config()
	_contact_page(_pages.contact)
	_footer(body)
	show_page(plugin._tab)
	refresh()
	body.show()


func _header(body: VBoxContainer) -> void:
	var gutter := 26 if _wide else 12
	var head := _row(_pad(body, gutter, 19 if _wide else 12, 10), 9 if _wide else 5)
	head.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var brand := _panel(head, v.box(Color.TRANSPARENT))
	brand.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var mark := _row(brand, 9 if _wide else 5)
	var logo := TextureRect.new()
	logo.texture = v.asset("vberai.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.custom_minimum_size = Vector2.ONE * v.px(38 if _wide else 27)
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel(mark, v.box(Color.BLACK, 10, 1, 1, V.LINE)).add_child(logo)
	logo.get_parent().clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	logo.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	logo.get_parent().size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _compact:
		var names := _stack(mark, 0)
		_label(names, "vberAI", 15, V.INK, true)
		_label(names, "Godot MCP", 10, V.SUB)
	else:
		_label(mark, "vberAI", 22 if _wide else 17, V.INK, true)
		_label(head, " / ", 17, Color("526064"))
		_label(head, "Godot MCP", 17 if _wide else 14, V.INK, true)
	_studio_link(brand, "StudioBrand", _t("open_studio"))
	if _wide:
		_version_button = _button(head, "v" + plugin._read_plugin_version(), plugin._check_updates)
		_version_button.name = "PluginVersion"
		_version_button.tooltip_text = _t("check_for_updates")
		v.mono(_version_button)
		v.font(_version_button, 11, V.SUB)
		_version_button.add_theme_stylebox_override("normal", v.box(V.BG, 5, 6, 3, V.LINE))
		_version_button.add_theme_stylebox_override("hover", v.box(V.TINT, 5, 6, 3, V.ACCENT))
	_flex(_label(head, ""))
	var lang := MenuButton.new()
	lang.name = "LangOption"
	lang.clip_text = true
	lang.custom_minimum_size.x = v.px(36 if _compact else 86)
	v.button(lang, false, true)
	lang.icon = v.icon("globe", 16, V.SUB)
	for i in plugin.LANG_OPTIONS.size():
		var item = plugin.LANG_OPTIONS[i]
		lang.get_popup().add_radio_check_item(item[1], i)
		if item[0] == plugin._locale:
			lang.get_popup().set_item_checked(i, true)
			lang.tooltip_text = item[1]
			if not _compact: lang.text = item[1] if item[1].length() <= 7 else item[0].to_upper()
	lang.get_popup().id_pressed.connect(plugin._on_lang_selected)
	head.add_child(lang)
	var studio := _button(head, _t("open_studio"),
		plugin._open_link.bind(plugin.STUDIO_URL))
	studio.name = "OpenStudio"
	studio.clip_text = true
	if _compact and studio.text.length() > 13: studio.text = "vberAI"
	studio.custom_minimum_size.x = v.px(116 if _compact else 145)
	studio.tooltip_text = _t("open_studio") + "\n" + plugin.STUDIO_URL
	studio.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	studio.icon = v.icon("external", 14, V.ACCENT)
	v.font(studio, 12 if not _compact else 11, V.ACCENT, true)
	studio.add_theme_stylebox_override("normal", v.box(Color("161e18"), 8, 7 if _compact else 11, 8, Color("33472c")))
	studio.add_theme_stylebox_override("hover", v.box(V.TINT, 8, 7 if _compact else 11, 8, V.ACCENT))
	var tabs := _row(_pad(body, gutter, 0, 0), 16 if _wide else 2)
	for key in PAGES:
		var btn := _button(tabs, _t("tab_" + key), plugin._on_tab_pressed.bind(key))
		btn.name = "Tab_" + key
		btn.toggle_mode = true
		v.tab(btn, key)
		if not _wide: btn.text = _t("short_" + key)
		if _compact:
			btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.add_theme_font_size_override("font_size", v.px(11))
			btn.add_theme_constant_override("h_separation", v.px(4))
		elif _wide:
			var face := btn.get_theme_font("font")
			var length := face.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, v.px(12)).x
			if length > v.px(95): btn.text = _t("short_" + key)
			btn.clip_text = false
			btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_tabs[key] = btn
		if key == "tools" and _wide:
			var tag := _panel(tabs, v.box(V.HOVER, 5, 5, 3))
			tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_badge = _label(tag, "", 11, V.SUB)
			v.mono(_badge)
	if _wide: _flex(_label(tabs, ""))
	_line(body)


func _footer(body: VBoxContainer) -> void:
	_line(body)
	var row := _row(_pad(body, 24 if _wide else 10, 5, 5), 4)
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_glyph(row, "code", V.SUB, 14)
	var version := _label(row, "MCP " + plugin.Server.MCP_VERSION, 10 if _compact else 11, V.SUB)
	_flex(version)
	for key in ["Issues", "GitHub"]:
		var url: String = plugin.REPOSITORY + ("/issues" if key == "Issues" else "")
		var btn := _button(row, key, plugin._open_link.bind(url), false, true)
		btn.tooltip_text = url
		btn.icon = v.icon("issue" if key == "Issues" else "external", 13, V.SUB)
		if key == "GitHub": btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.font(btn, 11, V.SUB)


func show_page(key: String) -> void:
	if _page != "": _scroll_positions[_page] = _scroll.scroll_vertical
	_page = key
	for tab in PAGES:
		_pages[tab].visible = tab == key
		_tabs[tab].set_pressed_no_signal(tab == key)
	if key == "tools": refresh_tools()
	_scroll.set_deferred("scroll_vertical", _scroll_positions.get(key, 0))


func _server_page(page: VBoxContainer) -> void:
	_card = _panel(page, v.box(V.PANEL, 15, 1, 1, V.LINE))
	var group := _stack(_card, 0)
	_stage = _panel(group, v.box(Color.TRANSPARENT))
	_stage.custom_minimum_size.y = v.px(186 if _wide else 149)
	_stage.draw.connect(_draw_status)
	var info := _stack(_pad(_stage, 25 if _wide else 14, 16, 16), 9)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var top := _row(info, 9)
	_dot = Control.new()
	_dot.custom_minimum_size = Vector2.ONE * v.px(20)
	_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dot.draw.connect(func():
		var tint := V.ACCENT if _active else V.SUB
		_dot.draw_circle(_dot.size / 2, v.px(10), Color(tint, 0.13))
		_dot.draw_circle(_dot.size / 2, v.px(5), tint))
	top.add_child(_dot)
	_status = _label(top, "", 27 if _wide else 21, V.INK, true)
	_status.name = "StatusValue"
	_flex(_status)
	var meta := _row(info, 8)
	_label(meta, "Streamable HTTP" if not _compact else "HTTP", 12 if _wide else 11, Color("afbcbd"))
	_label(meta, "│", 12, V.EDGE)
	_glyph(meta, "screen", V.SUB, 14)
	_metrics = _label(meta, "", 12 if _wide else 11, Color("afbcbd"))
	_flex(_metrics)
	var actions := _row(_pad(info, 0, 8, 0), 6)
	_run = _button(actions, "", _toggle_service)
	_run.custom_minimum_size.y = v.px(38 if _wide else 33)
	var setup_btn := _button(actions, _t("short_config" if _compact else "tab_config"), plugin._on_tab_pressed.bind("config"), false, true)
	setup_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	setup_btn.icon = v.icon("next", 15, V.SUB)
	setup_btn.clip_text = _compact
	setup_btn.tooltip_text = setup_btn.text
	setup_btn.custom_minimum_size.x = v.px(96 if _compact else 109)
	_line(group)
	var url := _row(_pad(group, 18 if _wide else 10, 9, 9), 7)
	url.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_glyph(url, "link", V.SUB, 16)
	_endpoint = _label(url, "", 14 if _wide else 11, V.INK)
	_endpoint.name = "InfoLabel"
	v.mono(_endpoint)
	_flex(_endpoint)
	_copy_endpoint = _button(url, _t("btn_copy") if not _compact else "", _copy_server_url)
	_copy_endpoint.name = "CopyEndpoint"
	_copy_endpoint.accessibility_name = _t("btn_copy")
	var notice := _wrapped(page, "", 11, V.AMBER)
	notice.name = "PortFallbackLabel"
	notice.hide()
	var section := _stack(page, 9)
	var heading := _row(section, 8)
	_glyph(heading, "settings", V.SUB, 18)
	_flex(_label(heading, _t("settings_title"), 15, V.INK, true))
	_save = _button(heading, _t("save_settings") if not _compact else "", _save_port)
	_save.icon = v.icon("save", 15, V.SUB)
	_save.tooltip_text = _t("save_settings")
	_label(section, _t("lbl_port").trim_suffix(":").trim_suffix("："), 12, V.SUB)
	var stepper := _row(_panel(section, v.box(V.PANEL, 9, 6, 5, V.EDGE)), 4)
	stepper.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_port = SpinBox.new()
	_port.name = "PortSpinBox"
	_port.min_value = 1024
	_port.max_value = 65535
	_port.value = plugin.settings.port
	_port.add_theme_icon_override("updown", ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8)))
	var edit := _port.get_line_edit()
	v.input(edit)
	v.mono(edit)
	edit.add_theme_font_size_override("font_size", v.px(14))
	for style in ["normal", "read_only"]: edit.add_theme_stylebox_override(style, v.box(V.PANEL, 4, 6, 3))
	_flex(_port)
	stepper.add_child(_port)
	_port.value_changed.connect(func(_n): _update_stepper())
	edit.text_changed.connect(func(_s): _save.disabled = _active)
	for step in [-1, 1]:
		var btn := _button(stepper, "−" if step < 0 else "+", func(): _port.value += step)
		btn.custom_minimum_size = Vector2.ONE * v.px(30)
		btn.add_theme_stylebox_override("normal", v.box(Color("20272b"), 6, 5, 3))
		btn.add_theme_stylebox_override("disabled", v.box(V.PANEL, 6, 5, 3))
		v.font(btn, 15, V.SUB)
		_step_buttons.append(btn)
	_switch(section, "power", "chk_autostart", _t("startup_help"), plugin.settings.auto_start, plugin._on_auto_start_toggled)
	_line(section)
	_switch(section, "log", "debug_log", _t("debug_help"), plugin.settings.debug_mode, plugin._on_debug_toggled)
	_line(section)
	_switch(section, "refresh", "update_auto", "vberAI · Godot MCP v" + plugin._read_plugin_version(),
		plugin.auto_check_updates, plugin._on_auto_check_toggled)
	_update_error = _wrapped(section, _t("config_failed"), 12, V.AMBER)
	show_update_save_error(plugin.update_save_failed)
	_studio_example(section)


func _studio_link(parent: PanelContainer, id: String, title: String) -> void:
	# One focusable target covers the artwork, text and arrow.
	var link := _button(parent, "", plugin._open_link.bind(plugin.STUDIO_URL))
	link.name = id
	link.accessibility_name = title
	link.tooltip_text = title + "\n" + plugin.STUDIO_URL
	link.size_flags_vertical = Control.SIZE_FILL
	var radius := 13 if id == "StudioExample" else 8
	link.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	link.add_theme_stylebox_override("hover", v.box(Color(V.ACCENT, 0.03), radius, 0, 0, Color("57734a")))
	link.add_theme_stylebox_override("pressed", v.box(Color(V.ACCENT, 0.08), radius))
	link.add_theme_stylebox_override("focus", v.box(Color.TRANSPARENT, radius, 0, 0, V.ACCENT))


func _studio_example(section: VBoxContainer) -> void:
	var card := _panel(section, v.box(Color("141b19"), 13, 0, 0, Color("303c36")))
	var row := _row(_pad(card, 10, 10, 10), 16 if _wide else 10)
	var frame := _panel(row, v.box(V.PANEL, 7))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var art := Control.new()
	art.custom_minimum_size = Vector2(v.px(112), v.px(63)) if _wide else Vector2(v.px(90), v.px(51))
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.draw.connect(_draw_lobby.bind(art))
	frame.add_child(art)
	var copy := _stack(row, 3)
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wrapped(copy, _t("studio_title"), 14, V.INK, true)
	_wrapped(copy, _t("studio_summary"), 12, Color("b6c2bd"))
	var action := _row(copy if _compact else row, 4)
	action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_label(action, _t("studio_action"), 11 if _compact else 12, V.ACCENT, true)
	_glyph(action, "external", V.ACCENT, 13 if _compact else 15)
	_studio_link(card, "StudioExample", _t("studio_action") + " · " + _t("studio_title"))


func _draw_lobby(art: Control) -> void:
	var original := v.asset("lobby-original.webp")
	var tropical := v.asset("lobby-tropical.webp")
	if not original or not tropical: return
	art.draw_texture_rect(original, Rect2(Vector2.ZERO, art.size), false)
	# Keep both scenes aligned across the diagonal split.
	var uv := PackedVector2Array([Vector2(0.54, 0), Vector2(1, 0), Vector2.ONE, Vector2(0.38, 1)])
	art.draw_colored_polygon(Transform2D.IDENTITY.scaled(art.size) * uv, Color.WHITE, uv, tropical)


func _save_port() -> void:
	if _port.get_line_edit().has_focus(): _port.apply()
	plugin._save_port(int(_port.value))
	_update_stepper()


func _update_stepper() -> void:
	_save.disabled = _active or int(_port.value) == int(plugin.settings.port)
	for btn in _step_buttons: btn.disabled = _active


func _switch(parent: Node, icon: String, key: String, hint: String, state: bool, fn: Callable) -> void:
	var row := _row(parent, 12)
	row.custom_minimum_size.y = v.px(60 if _wide else 46)
	_glyph(row, icon, V.SUB, 18)
	var copy := _stack(row, 3)
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wrapped(copy, _t(key), 13, V.INK, true)
	_wrapped(copy, hint, 11)
	if key == "update_auto":
		_check_button = _button(copy if _compact else row, _t("check_for_updates"), plugin._check_updates)
		_check_button.name = "CheckUpdateButton"
		_check_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var waiting := v.box(V.PANEL, 7, 9, 7, V.LINE)
		if plugin._is_rtl(): waiting.content_margin_right = v.px(28)
		else: waiting.content_margin_left = v.px(28)
		_check_button.add_theme_stylebox_override("disabled", waiting)
		if _compact:
			_check_button.clip_text = true
			_check_button.custom_minimum_size.x = v.px(164)
			v.font(_check_button, 11, V.INK)
	var toggle := Button.new()
	toggle.name = {"power": "AutoStartCheck", "log": "DebugCheck", "refresh": "AutoUpdateCheck"}[icon]
	toggle.toggle_mode = true
	toggle.button_pressed = state
	toggle.tooltip_text = _t(key)
	toggle.custom_minimum_size = Vector2(v.px(38), v.px(28))
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggle.icon = v.switch_texture(state)
	for mode in ["normal", "hover", "pressed", "hover_pressed"]:
		toggle.add_theme_stylebox_override(mode, StyleBoxEmpty.new())
		toggle.add_theme_color_override("icon_" + mode + "_color", Color.WHITE)
	toggle.toggled.connect(func(on):
		toggle.icon = v.switch_texture(on)
		fn.call(on))
	row.add_child(toggle)


func show_update_save_error(failed: bool) -> void:
	_update_error.visible = failed


func set_checking(busy: bool) -> void:
	if is_instance_valid(_version_button): _version_button.disabled = busy
	_check_button.disabled = busy
	_check_button.text = _t("update_checking" if busy else "check_for_updates")
	_check_button.tooltip_text = _check_button.text
	var spinner := _check_button.get_node_or_null("UpdateSpinner")
	if busy and not spinner:
		v.spinner(_check_button, 14)
	elif not busy and spinner:
		_check_button.remove_child(spinner)
		spinner.queue_free()


func update_visible() -> bool:
	return is_instance_valid(_release) and _release.visible


func _close_update() -> void:
	if not is_instance_valid(_release): return
	_release.hide()
	_release.queue_free()
	_release = null
	_backdrop.hide()
	_backdrop.queue_free()
	_backdrop = null


func _create_update_window() -> void:
	_backdrop = CanvasLayer.new()
	_backdrop.layer = 100
	plugin.add_child(_backdrop)
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color("040709b8")
	shade.material = v.backdrop_material()
	_backdrop.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_release = Window.new()
	_release.name = "ReleaseDialog"
	_release.title = "vberAI · Godot MCP"
	_release.visible = false
	_release.transient = true
	_release.exclusive = true
	_release.borderless = true
	_release.unresizable = true
	_release.transparent_bg = true
	_release.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_release.close_requested.connect(_close_update)
	_release.window_input.connect(func(event: InputEvent):
		if event.is_action_pressed("ui_cancel"): _close_update())
	plugin.add_child(_release)


func show_update(result: Dictionary) -> void:
	var opening := not update_visible()
	if opening: _create_update_window()
	else: _clear(_release)
	var width := mini(v.px(500), int(get_viewport_rect().size.x * 0.92))
	var inset := clampi(roundi(width * 0.052), v.px(18), v.px(26))
	var panel := _panel(_release, v.box(Color("101517"), 18, 1, 1, Color("394641")))
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var content := _stack(scroll, 0)
	content.layout_direction = layout_direction
	var installed: String = plugin._read_plugin_version()
	var title := _release_header(content, result, installed, width, inset)
	var matching: bool = result.status == "current" and result.get("version") == installed
	var notes: String = result.get("notes", "")
	if result.status == "available" or (matching and not notes.is_empty()):
		_release_notes(content, notes, inset)
	_release_actions(content, result, inset)
	# Refit in place when a retry completes or translated text wraps.
	content.minimum_size_changed.connect(_fit_release.bind(content), CONNECT_DEFERRED)
	if opening: _release.popup_centered(Vector2i(width, v.px(224)))
	_fit_release.call_deferred(content)
	title.grab_focus()


func _fit_release(content: VBoxContainer) -> void:
	if not update_visible() or not is_instance_valid(content) or not content.is_inside_tree(): return
	var height := ceili(content.get_combined_minimum_size().y) + v.px(2)
	height = mini(height, int(get_viewport_rect().size.y * 0.92))
	if height == _release.size.y or height <= v.px(2): return
	_release.size.y = height
	_release.move_to_center()


func _release_header(content: VBoxContainer, result: Dictionary, installed: String, width: int, inset: int) -> Label:
	var narrow := width <= v.px(455)
	var style := v.box(Color("151c1e"), 17)
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	var hero := _panel(content, v.box(Color.TRANSPARENT))
	# The artwork and logo need separate masks. Godot cannot nest clipping nodes.
	var mask := _panel(hero, style)
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var art := Control.new()
	art.name = "ReleaseArt"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(art)
	var rtl: bool = plugin._is_rtl()
	art.draw.connect(v.draw_release_art.bind(art, narrow, rtl))
	var pad := _pad(hero, 0, 22, 22)
	pad.add_theme_constant_override("margin_right" if rtl else "margin_left", inset)
	pad.add_theme_constant_override("margin_left" if rtl else "margin_right", inset if narrow else roundi(width * 0.34))
	var info := _stack(pad, 0)
	var brand := _row(info, 9)
	brand.layout_direction = Control.LAYOUT_DIRECTION_LTR
	brand.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var mark := TextureRect.new()
	mark.texture = v.asset("vberai.png")
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark.custom_minimum_size = Vector2.ONE * v.px(30)
	var logo := _panel(brand, v.box(Color.BLACK, 8, 1, 1, V.LINE))
	logo.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	logo.add_child(mark)
	_label(brand, "vberAI", 19, V.INK, true)
	_label(brand, "/", 18, Color("637371"))
	_label(brand, "Godot MCP", 14, Color("d2dcd9"), true)
	var line := _row(_pad(info, 0, 20, 6), 9)
	match result.status:
		"checking": v.spinner(line, 22)
		"current": _glyph(line, "verified", V.ACCENT, 24)
		"error": _glyph(line, "alert", Color("ffc57c"), 24)
	var key: String = {"available": "update_available_title", "checking": "update_checking",
		"current": "update_no_update", "error": "update_failed"}[result.status]
	var title_size := 19 if narrow else 22
	var title := _wrapped(line, _t(key), title_size, V.INK, true)
	title.name = "UpdateTitle"
	title.focus_mode = Control.FOCUS_CLICK
	title.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	title.accessibility_name = title.text
	if result.status == "available":
		var version := _label(line, "v" + result.version, title_size, V.ACCENT, true)
		version.text_direction = Control.TEXT_DIRECTION_LTR
		var natural := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, v.px(title_size)).x
		var space := width - pad.get_theme_constant("margin_left") - pad.get_theme_constant("margin_right") - v.px(14)
		if natural + version.get_combined_minimum_size().x <= space:
			title.autowrap_mode = TextServer.AUTOWRAP_OFF
			title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		else:
			version.reparent(info)
			version.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		title.accessibility_name += " " + version.text
	var detail := _row(info, 6)
	_label(detail, _t("update_installed"), 12, Color("a7b6b2"))
	var current := _label(detail, "v" + installed, 12, Color("a7b6b2"))
	current.name = "InstalledVersion"
	current.text_direction = Control.TEXT_DIRECTION_LTR
	v.mono(current)
	title.accessibility_description = _t("update_installed") + " " + current.text
	_line(content)
	return title


func _release_notes(content: VBoxContainer, text: String, inset: int) -> void:
	var pad := _pad(content, 0, 20, 20)
	for side in ["left", "right"]: pad.add_theme_constant_override("margin_" + side, inset)
	var box := _stack(pad, 10)
	var heading := _row(box, 8)
	_glyph(heading, "notes", V.ACCENT, 17)
	_label(heading, _t("update_changelog"), 14, V.INK, true)
	var notes := RichTextLabel.new()
	notes.name = "ReleaseNotes"
	notes.bbcode_enabled = false
	notes.selection_enabled = true
	notes.text_direction = Control.TEXT_DIRECTION_AUTO
	notes.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	notes.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	notes.text = text if not text.is_empty() else _t("update_changelog_empty")
	notes.add_theme_font_size_override("normal_font_size", v.px(13))
	notes.add_theme_color_override("default_color", Color("c4cfd0"))
	notes.add_theme_constant_override("line_separation", v.px(7))
	notes.custom_minimum_size.y = v.px(24)
	box.add_child(notes)
	notes.resized.connect(func():
		var limit := int(get_viewport_rect().size.y * 0.38)
		notes.custom_minimum_size.y = clampi(notes.get_content_height(), v.px(24), limit))
	_line(content)


func _release_actions(content: VBoxContainer, result: Dictionary, inset: int) -> void:
	var pad := _pad(content, 0, 16, 16)
	for side in ["left", "right"]: pad.add_theme_constant_override("margin_" + side, inset)
	var actions := HFlowContainer.new()
	actions.alignment = FlowContainer.ALIGNMENT_END
	actions.add_theme_constant_override("h_separation", v.px(8))
	actions.add_theme_constant_override("v_separation", v.px(6))
	pad.add_child(actions)
	if result.status == "available":
		var skip := _button(actions, _t("update_skip_version").format([result.version]), func():
			_close_update()
			plugin._skip_update(result.version), false, true)
		skip.name = "SkipUpdate"
		skip.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
		v.font(skip, 12, Color("b9c5c2"))
		skip.add_theme_stylebox_override("normal", v.box(Color.TRANSPARENT, 7, 2, 7))
	_button(actions, _t("update_close"), _close_update).name = "CloseUpdate"
	if result.status == "error":
		var retry := _button(actions, _t("update_retry"), plugin._check_updates, true)
		retry.name = "RetryUpdate"
		retry.icon = v.icon("refresh", 15, V.BG)
	elif result.status == "available":
		var download := _button(actions, _t("update_download"), plugin._open_link.bind(result.download), true)
		download.name = "DownloadUpdate"
		download.icon = v.icon("external", 14, V.BG)
		download.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		download.tooltip_text = result.download


func _toggle_service() -> void:
	if plugin.mcp_server.is_running(): plugin._on_stop_pressed()
	else:
		if _port.get_line_edit().has_focus(): _port.apply()
		plugin._on_start_pressed()


func _draw_status() -> void:
	var art := v.asset("server.png")
	if not art: return
	var w := minf(_stage.size.x * (0.64 if _compact else 0.58), v.px(380))
	var x := 0.0 if plugin._is_rtl() else _stage.size.x - w
	var y := (_stage.size.y - w * 0.5) * 0.5
	var tint := Color.WHITE if _active else Color("b1bdb4")
	if _compact:
		tint.a = 0.62
		y = minf(y, v.px(9))
	_stage.draw_texture_rect(art, Rect2(x, maxf(0, y), w, minf(_stage.size.y, w * 0.5)), false, tint)


func refresh() -> void:
	if not is_instance_valid(_run) or not plugin.mcp_server: return
	var active: bool = plugin.mcp_server.is_running()
	var state_changed := _active != active or _run.text.is_empty()
	if state_changed:
		_active = active
		_status.text = _t("running" if active else "stopped")
		_status.tooltip_text = _status.text
		_card.add_theme_stylebox_override("panel", v.box(Color("131b1a") if active else V.PANEL, 15, 1, 1, Color("344738") if active else V.EDGE))
		_dot.queue_redraw()
		_stage.queue_redraw()
		_run.text = _t("btn_stop" if active else "btn_start")
		_run.tooltip_text = _run.text
		if _compact:
			var face := _run.get_theme_font("font")
			if face.get_string_size(_run.text, HORIZONTAL_ALIGNMENT_LEFT, -1, v.px(12)).x > v.px(80):
				_run.text = _t("short_stop" if active else "short_start")
		_run.icon = v.icon("stop" if active else "start", 13, V.INK if active else V.BG)
		v.button(_run, not active)
		_run.clip_text = _compact
		_run.custom_minimum_size.x = v.px(120 if _compact else 123)
		_port.editable = not active
		_update_stepper()
	if is_instance_valid(_badge):
		_badge.text = "%d/%d" % [plugin.mcp_server.get_enabled_tools().size(), plugin.mcp_server.get_tool_count()]
	if is_instance_valid(_config_status):
		_config_status.text = "● " + _status.text
		_config_status.add_theme_color_override("font_color", V.ACCENT if active else V.SUB)
	_metrics.text = "%s  %d" % [_t("connections"), plugin.mcp_server.get_connection_count()]
	var address := "http://127.0.0.1:%d/mcp" % plugin._effective_port()
	if _endpoint.text != address or state_changed:
		_endpoint.text = address
		_endpoint.tooltip_text = address
		_copy_endpoint.disabled = not active
		_reset_copy(_copy_endpoint)
	if _page == "tools": _update_counts()


func _copy_server_url() -> void:
	if not plugin.mcp_server.is_running(): return
	_copy_icon(_endpoint.text, _copy_endpoint)


func _reset_copy(btn: Button) -> void:
	var timer := btn.get_node_or_null("CopyTimer") as Timer
	if timer: timer.stop()
	btn.icon = v.icon("copy", 14 if btn == _copy_endpoint else 15, V.INK if btn == _copy_endpoint else V.SUB)
	if btn == _copy_endpoint:
		btn.tooltip_text = _t("btn_copy")
		btn.add_theme_color_override("font_color", V.INK)


func _copy_icon(value: String, btn: Button) -> void:
	if value.is_empty() or btn.disabled: return
	DisplayServer.clipboard_set(value)
	btn.icon = v.icon("check", 15, V.ACCENT)
	if btn == _copy_endpoint:
		btn.tooltip_text = _t("copied")
		btn.add_theme_color_override("font_color", V.ACCENT)
	var timer := btn.get_node_or_null("CopyTimer") as Timer
	if not timer:
		timer = Timer.new()
		timer.name = "CopyTimer"
		timer.one_shot = true
		btn.add_child(timer)
		timer.timeout.connect(_reset_copy.bind(btn))
	timer.start(1.6)


func _tools_page(page: VBoxContainer) -> void:
	var heading := _row(page, 6)
	_flex(_label(heading, _t("tools_title"), 16, V.INK, true))
	_tool_count = _label(heading, "", 11, V.SUB)
	_tool_count.name = "ToolsTitle"
	var top := _row(page, 6)
	_search = LineEdit.new()
	_search.name = "ToolSearch"
	_search.placeholder_text = _t("search_tools")
	_search.clear_button_enabled = true
	_search.right_icon = v.icon("search", 15, V.FAINT)
	_flex(_search)
	v.input(_search)
	_search.text_changed.connect(func(_value): refresh_tools())
	top.add_child(_search)
	if _wide:
		for op in ["btn_select_all", "btn_deselect_all"]:
			var bulk := _button(top, _t(op), plugin._bulk_tools.bind(op, ""))
			bulk.tooltip_text = _t(op)
	var menu := MenuButton.new()
	menu.icon = v.icon("more", 18)
	menu.tooltip_text = _t("tools_title")
	v.button(menu)
	top.add_child(menu)
	for i in BULK.size():
		if i == 2: menu.get_popup().add_separator()
		menu.get_popup().add_item(_t(BULK[i]), i)
	menu.get_popup().id_pressed.connect(func(id): plugin._bulk_tools(BULK[id], ""))
	_tool_list = GridContainer.new()
	_tool_list.columns = 2 if _wide else 1
	_tool_list.add_theme_constant_override("h_separation", v.px(9))
	_tool_list.add_theme_constant_override("v_separation", v.px(8))
	page.add_child(_tool_list)
	_tool_list.name = "ToolList"


func _disclosure(parent: Node, title: String, image_key: String, expanded: bool, gap := 6) -> Dictionary:
	var head := _button(parent, "", Callable(), false, true)
	head.toggle_mode = true
	head.button_pressed = expanded
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.custom_minimum_size.y = v.px(40)
	head.add_theme_stylebox_override("pressed", v.box(Color.TRANSPARENT))
	head.add_theme_stylebox_override("hover_pressed", v.box(V.HOVER, 6))
	var row := HBoxContainer.new()
	head.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = v.px(4)
	row.offset_right = -v.px(4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", v.px(9))
	if image_key: _glyph(row, image_key, V.SUB)
	var label := _label(row, title, 12, V.INK, true)
	_flex(label)
	var count := _label(row, "", 11, V.FAINT)
	var side := "left" if plugin._is_rtl() else "right"
	var arrow := _glyph(row, "down" if expanded else side, V.SUB, 13)
	for child in row.get_children(): child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var details := _stack(parent, gap)
	details.visible = expanded
	head.toggled.connect(func(on):
		arrow.texture = v.icon("down" if on else side, 13, V.SUB)
		details.visible = on)
	return {"head": head, "details": details, "count": count}


func refresh_tools() -> void:
	_clear(_tool_list)
	_category_counts.clear()
	var groups: Dictionary = plugin.mcp_server.get_tools_by_category()
	var query := _search.text.strip_edges().to_lower()
	var order := ["scene", "node", "script", "game", "runtime", "builder", "composite", "validate", "qa"]
	for category in groups:
		if category not in order: order.append(category)
	for category in order:
		if not groups.has(category): continue
		var items := []
		var names := []
		var title: String = plugin._cat_display(category)
		for tool in groups[category]:
			var key: String = category + "_" + tool.name
			names.append(key)
			var detail: String = plugin._tool_detail(tool.description, key)
			var lookup := " ".join([key, title, detail, " ".join(tool.inputSchema.properties.action.enum)])
			if query.is_empty() or query in lookup.to_lower():
				items.append([key, detail, tool.description])
		if items.is_empty(): continue
		var open: bool = not query.is_empty() or category not in plugin.settings.collapsed_categories
		var card := _panel(_tool_list, v.box(V.PANEL, 10, 9, 3, V.LINE))
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var section := _disclosure(_stack(card, 0), title, CATEGORY_ICONS.get(category, "cube"), open, 3)
		_category_counts[category] = [section.count, names]
		section.head.toggled.connect(_remember_category.bind(category))
		var actions := _row(section.details, 4)
		for key in ["btn_select_all", "btn_deselect_all"]:
			var b := _button(actions, _t(key), plugin._bulk_tools.bind(key, category), false, true)
			_flex(b)
			b.clip_text = true
			b.tooltip_text = _t(key)
			b.add_theme_font_size_override("font_size", v.px(11))
		for item in items:
			var group := _stack(_pad(section.details, 2, 0, 8), 0)
			var toggle := CheckBox.new()
			toggle.add_theme_icon_override("checked", v.switch_texture(true))
			toggle.add_theme_icon_override("unchecked", v.switch_texture(false))
			toggle.add_theme_color_override("icon_pressed_color", Color.WHITE)
			toggle.add_theme_color_override("icon_normal_color", Color.WHITE)
			toggle.add_theme_constant_override("h_separation", v.px(8))
			toggle.text = item[0]
			toggle.clip_text = true
			toggle.tooltip_text = item[2]
			toggle.button_pressed = plugin.mcp_server.is_tool_enabled(item[0])
			toggle.toggled.connect(plugin._toggle_tool.bind(item[0]))
			v.font(toggle, 11, V.INK)
			v.mono(toggle)
			toggle.add_theme_color_override("font_pressed_color", V.ACCENT)
			group.add_child(toggle)
			if item[1] != "":
				var subtitle := _label(_pad(group, 6, 1, 0), item[1], 11, V.SUB)
				subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				subtitle.max_lines_visible = 2
				subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				subtitle.tooltip_text = item[1]
				subtitle.mouse_filter = Control.MOUSE_FILTER_PASS
	if _category_counts.is_empty(): _label(_tool_list, _t("no_results"), 12, V.SUB)
	_update_counts()


func _remember_category(open: bool, category: String) -> void:
	if not _search.text.strip_edges().is_empty(): return
	plugin.settings.collapsed_categories.erase(category)
	if not open: plugin.settings.collapsed_categories.append(category)
	plugin._save_settings()


func _update_counts() -> void:
	var server = plugin.mcp_server
	_tool_count.text = _t("tools_enabled") % [server.get_enabled_tools().size(), server.get_tool_count()]
	for entry in _category_counts.values():
		var enabled := 0
		for key in entry[1]:
			if server.is_tool_enabled(key): enabled += 1
		entry[0].text = "%d / %d" % [enabled, entry[1].size()]
		entry[0].add_theme_color_override("font_color", V.ACCENT if enabled > 0 else V.FAINT)


func refresh_config() -> void:
	_clear(_config)
	var heading := _row(_config, 6)
	_flex(_label(heading, _t("clients"), 15, V.INK, true))
	_config_status = _label(heading, "● " + _status.text, 11, V.ACCENT if _active else V.SUB)
	var fields: BoxContainer = _stack(_config, 8) if _compact else _row(_config, 12)
	var url := "http://127.0.0.1:%d/mcp" % plugin._effective_port()
	for entry in [[_t("server_name"), plugin.SERVER_NAME], [_t("server_address"), url]]:
		var field := _stack(fields, 6)
		_label(field, entry[0], 11, V.SUB)
		var value := _label(_panel(field, v.box(V.PANEL, 8, 10, 8, V.LINE)), entry[1], 12)
		value.text_direction = Control.TEXT_DIRECTION_LTR
		v.mono(value)
	var modes := _row(_panel(_config, v.box(V.FIELD, 9, 3, 3, V.LINE)), 4)
	for manual in [false, true]:
		var btn := _button(modes, _t("manual_config" if manual else "auto_config"), _config_mode.bind(manual))
		_flex(btn)
		btn.clip_text = true
		btn.tooltip_text = btn.text
		btn.icon = v.icon("code" if manual else "config", 14, V.ACCENT if _manual == manual else V.SUB)
		btn.add_theme_stylebox_override("normal", v.box(V.HOVER if _manual == manual else Color.TRANSPARENT, 7, 3, 8))
		v.font(btn, 12, V.INK if _manual == manual else V.SUB, _manual == manual)
	if _manual:
		_manual_config(_config)
		return
	_wrapped(_config, _t("client_note"))
	var list := _stack(_config, 0)
	for client in plugin._ai_clients():
		var configured: bool = plugin._client_configured(client)
		var row := _row(_pad(list, 0, 9, 9), 5)
		var name_box := _stack(row, 2)
		name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var name_label := _label(name_box, client.name, 13, V.INK, true)
		_flex(name_label)
		var location: String = plugin._client_path(client)
		var home := OS.get_environment("USERPROFILE" if OS.get_name() == "Windows" else "HOME")
		var path := "~" + location.substr(home.length()) if not home.is_empty() and location.begins_with(home + "/") else location
		name_label.tooltip_text = path
		name_label.mouse_filter = Control.MOUSE_FILTER_PASS
		var state := _label(name_box, _t("status_configured" if configured else "status_not_configured"), 11, V.ACCENT if configured else V.FAINT)
		_flex(state)
		var action := _button(row, _t("btn_delete" if configured else "btn_auto_config"),
			plugin._do_client_remove.bind(client) if configured else plugin._do_client_add.bind(client))
		action.clip_text = true
		action.custom_minimum_size.x = v.px(84 if _compact else 150)
		action.tooltip_text = action.text + "\n" + path
		action.add_theme_color_override("font_color", Color("ff9a9f") if configured else V.ACCENT)
		var snippet := _client_snippet(client, url)
		var copy := _button(row, "", Callable())
		copy.icon = v.icon("copy", 14, V.SUB)
		copy.tooltip_text = _t("btn_copy") + " · " + client.name
		copy.pressed.connect(_copy_icon.bind(snippet, copy))
		var open := _button(row, "", plugin._open_dir.bind(location.get_base_dir()))
		open.icon = v.icon("folder", 14, V.SUB)
		open.tooltip_text = _t("btn_open_loc") + "\n" + path
		_line(list)


func _client_snippet(client: Dictionary, url: String) -> String:
	if client.fmt == "toml": return plugin._toml_add_server("", url).strip_edges()
	return JSON.stringify({client.key: {plugin.SERVER_NAME: client.entry}}, "  ")


func _config_mode(manual: bool) -> void:
	_manual = manual
	refresh_config.call_deferred()


func _manual_config(parent: Node) -> void:
	var code := TextEdit.new()
	code.name = "ConfigText"
	code.editable = false
	code.text = plugin._mcp_client_config_json()
	code.text_direction = Control.TEXT_DIRECTION_LTR
	code.custom_minimum_size.y = v.px(149)
	v.mono(code)
	code.add_theme_font_size_override("font_size", v.px(11))
	code.add_theme_stylebox_override("read_only", v.box(V.PANEL, 8, 9, 9, V.LINE))
	parent.add_child(code)
	var copy := _button(parent, _t("btn_copy_json"), Callable())
	copy.pressed.connect(func(): plugin._copy_to_clipboard(code.text, copy))
	_label(parent, _t("cli_title"), 13, V.INK, true)
	for cmd in plugin._cli_commands():
		var row := _row(parent)
		_flex(_label(row, cmd.label))
		var btn := _button(row, _t("btn_copy"), Callable(), false, true)
		btn.tooltip_text = cmd.cmd
		btn.pressed.connect(plugin._copy_to_clipboard.bind(cmd.cmd, btn))


func _contact_page(page: VBoxContainer) -> void:
	var space := 38 if _wide else 17
	var card := _panel(page, v.box(Color("121a19"), 16, space, space, V.LINE))
	var layout: BoxContainer = _stack(card, 19) if _compact else _row(card, 24)
	var intro := _stack(layout, 17 if _wide else 11)
	intro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mark := _row(intro, 9)
	mark.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_glyph(mark, "contact", V.ACCENT, 19)
	v.mono(_label(mark, "Aaron · vberAI", 13, V.ACCENT))
	var title := _wrapped(intro, _t("contact_title"), 26 if _wide else 20, V.INK, true)
	title.add_theme_constant_override("line_spacing", v.px(3))
	var note := _wrapped(intro, _t("contact_note"), 14 if _wide else 12, Color("b7c2c4"))
	note.add_theme_constant_override("line_spacing", v.px(5))
	var mail := _panel(intro, v.box(V.FIELD, 10, 5, 5, V.EDGE))
	mail.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := _row(mail, 4)
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var email := _button(row, plugin.EMAIL, plugin._open_link.bind("mailto:" + plugin.EMAIL), false, true)
	email.name = "ContactEmail"
	v.font(email, 13 if _wide else 12, V.INK)
	v.mono(email)
	var copy := _button(row, "", Callable())
	copy.name = "CopyEmail"
	copy.icon = v.icon("copy", 15, V.SUB)
	copy.tooltip_text = _t("btn_copy") + " · " + plugin.EMAIL
	copy.pressed.connect(_copy_icon.bind(plugin.EMAIL, copy))
	var image := TextureRect.new()
	image.name = "WeChat"
	image.texture = v.asset("wechat.jpg")
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var width := v.px(238 if _wide else (190 if _compact else 176))
	image.custom_minimum_size = Vector2(width, roundf(width * 1131.0 / 888.0))
	image.tooltip_text = _t("contact_qr")
	image.mouse_filter = Control.MOUSE_FILTER_PASS
	var frame := _panel(layout, v.box(Color.WHITE, 13, 7, 7))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_child(image)
