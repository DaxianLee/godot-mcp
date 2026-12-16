@tool
extends RefCounted

## Shared vberAI dark palette. Icons are rasterized at the editor's actual scale.
const BG := Color("090c0f")
const INK := Color("f5f8f6")
const SUB := Color("9da8ac")
const FAINT := Color("838f95")
const LINE := Color("272e31")
const PANEL := Color("111619")
const HOVER := Color("1b2226")
const ACCENT := Color("a1fa72")
const TINT := Color("1a2b1e")
const FIELD := Color("0b0f12")
const EDGE := Color("384044")
const AMBER := Color("f4cf72")
const ICONS := {
	"refresh": '<path d="M20 10a8 8 0 0 0-14-3L3 10m0-6v6h6m-5 4a8 8 0 0 0 14 3l3-3m0 6v-6h-6"/>',
	"verified": '<path d="M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0ZM7.5 12l3 3 6-6"/>',
	"alert": '<path d="M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0ZM12 7v6m0 4v-.2"/>',
	"notes": '<path d="M6 3h12a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2ZM8 8h8M8 12h8M8 16h4"/>',
	"spinner": '<circle cx="12" cy="12" r="10" stroke-opacity=".25"/><path d="M5 5a10 10 0 0 1 14 14"/>',
	"server": '<rect x="3" y="4" width="18" height="7" rx="2"/><rect x="3" y="13" width="18" height="7" rx="2"/><path d="M7 7.5h1M7 16.5h1"/>',
	"tools": '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
	"contact": '<path d="M21 11c0 5-4 8-9 8-1.4 0-2.8-.2-4-.7L3 21l1.4-5A8 8 0 0 1 3 11c0-4.8 4-8 9-8s9 3.2 9 8Z"/><path d="M8 11h.1m3.9 0h.1m3.9 0h.1"/>',
	"globe": '<circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4.2" ry="9"/><path d="M3 12h18"/>',
	"link": '<path d="m10 7 2.9-3a5 5 0 0 1 7.1 7L17 14m-3 3-3 3a5 5 0 0 1-7-7l3-3m1.5 5.5 7-7"/>',
	"issue": '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="1.5"/>',
	"next": '<path d="M4 12h16m-7-7 7 7-7 7"/>',
	"save": '<path d="M5 3h11l5 5v12a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V5a2 2 0 0 1 2-2ZM7 3v6h9V4M7 21v-8h10v8"/>',
	"config": '<path d="M8 3v5m8-5v5M4 8h16m-15 0v3a7 7 0 0 0 14 0V8m-7 10v3"/>',
	"settings": '<path d="M4 8h5m5 0h6M4 16h10m5 0h1"/><circle cx="11.5" cy="8" r="2.5"/><circle cx="16.5" cy="16" r="2.5"/>',
	"start": '<path fill="currentColor" d="M7 4.5v15L19 12z"/>',
	"stop": '<rect x="5" y="5" width="14" height="14" rx="2" fill="currentColor"/>',
	"copy": '<rect x="8" y="8" width="12" height="13" rx="2"/><path d="M15 5V4a1 1 0 0 0-1-1H5a2 2 0 0 0-2 2v10a1 1 0 0 0 1 1h1"/>',
	"check": '<path d="m4 12 5 5L20 6"/>',
	"port": '<path d="M8 3 5 21M18 3l-3 18M3 9h18M2 15h18"/>',
	"power": '<path d="M12 2v10M6.3 5.5a9 9 0 1 0 11.4 0"/>',
	"log": '<path d="M6 3h8l4 4v14H6a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1zM14 3v5h4M9 12h5M9 16h4"/>',
	"external": '<path d="M5 19 19 5M6 5h13v13"/>',
	"right": '<path d="m9 5 7 7-7 7"/>',
	"left": '<path d="m15 5-7 7 7 7"/>',
	"down": '<path d="m5 9 7 7 7-7"/>',
	"search": '<circle cx="10.5" cy="10.5" r="6.8"/><path d="m16 16 5 5"/>',
	"more": '<path stroke-width="3.3" d="M4 12h.1m7.8 0h.1m7.8 0h.1"/>',
	"terminal": '<path d="m4 6 6 6-6 6m9 0h7"/>',
	"folder": '<path d="M3 19V5h7l2 3h9v11z"/>',
	"cube": '<path d="m12 2 9 5v10l-9 5-9-5V7zM3 7l9 5 9-5M12 12v10"/>',
	"nodes": '<rect x="3" y="3" width="7" height="6" rx="1"/><rect x="13" y="15" width="8" height="6" rx="1"/><path d="M6 9v7q0 2 2 2h5"/>',
	"code": '<path d="m7 7-5 5 5 5m10-10 5 5-5 5M14 4l-4 16"/>',
	"layers": '<path d="m12 3 10 5-10 5L2 8zM2 12l10 5 10-5M2 16l10 5 10-5"/>',
	"pulse": '<path d="M2 12h5l3-9 4 18 3-9h5"/>',
	"sound": '<path d="M3 10v4M7 6v12M12 3v18M17 8v8M21 10v4"/>',
	"screen": '<rect x="2.5" y="4" width="19" height="13" rx="2"/><path d="M12 17v4m-5 0h10"/>',
	"play": '<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M10 9v6l5-3z"/>'
}
var _icons := {}
var _bold: FontVariation
var _images := {}
var _backdrop: ShaderMaterial


func px(n: float) -> int:
	return roundi(n * maxf(EditorInterface.get_editor_scale(), 1.0))


func icon(key: String, size := 16, color := INK) -> Texture2D:
	var id := "%s/%d/%s" % [key, px(size), color.to_html()]
	if not _icons.has(id):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">%s</svg>' % ICONS[key]
		var img := Image.new()
		if img.load_svg_from_string(svg.replace("currentColor", "#" + color.to_html(false)), px(size) / 24.0) != OK: return null
		_icons[id] = ImageTexture.create_from_image(img)
	return _icons[id]


func asset(file: String) -> Texture2D:
	if not _images.has(file):
		var bytes := FileAccess.get_file_as_bytes("res://addons/godot_mcp/ui/" + file)
		var img := Image.new()
		var err: Error
		match file.get_extension():
			"webp": err = img.load_webp_from_buffer(bytes)
			"jpg": err = img.load_jpg_from_buffer(bytes)
			_: err = img.load_png_from_buffer(bytes)
		if err != OK: return null
		img.generate_mipmaps()
		_images[file] = ImageTexture.create_from_image(img)
	return _images[file]


func mono(control: Control) -> void:
	control.add_theme_font_override("font", EditorInterface.get_editor_theme().get_font("source", "EditorFonts"))


func spinner(parent: Control, diameter: int) -> void:
	var ring := TextureRect.new()
	ring.name = "UpdateSpinner"
	ring.texture = icon("spinner", diameter, ACCENT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.pivot_offset = Vector2.ONE * px(diameter) / 2.0
	parent.add_child(ring)
	if parent is Button:
		ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, px(9))
	if not DisplayServer.accessibility_should_reduce_animation():
		ring.create_tween().set_loops().tween_property(ring, "rotation", TAU, 0.8).from(0.0)


func backdrop_material() -> ShaderMaterial:
	if DisplayServer.accessibility_should_reduce_transparency(): return null
	if _backdrop: return _backdrop
	_backdrop = ShaderMaterial.new()
	_backdrop.shader = Shader.new()
	_backdrop.shader.code = """
		shader_type canvas_item;
		uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
		void fragment() {
			vec3 blurred = textureLod(screen, SCREEN_UV, 1.6).rgb;
			COLOR = vec4(mix(blurred, COLOR.rgb, COLOR.a), 1.0);
		}
	"""
	return _backdrop


func draw_release_art(canvas: Control, narrow: bool, rtl: bool) -> void:
	var bounds := canvas.size
	var left := Color("112019") if rtl else Color("151c1e")
	var right := Color("151c1e") if rtl else Color("112019")
	var quad := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	canvas.draw_polygon(Transform2D.IDENTITY.scaled(bounds) * quad, PackedColorArray([left, right, right, left]))
	var width := bounds.x * 0.57
	var overflow := bounds.x * (0.12 if narrow else 0.04)
	var offset := Vector2(-overflow if rtl else bounds.x - width + overflow, (bounds.y - width * 0.5) / 2)
	var rect := Transform2D.IDENTITY.scaled(Vector2(width, width * 0.5))
	rect.origin = offset
	var full := Color(Color.WHITE, 0.28 if narrow else 1.0)
	var clear := Color(Color.WHITE, 0.0)
	# Fade the side nearest the text without mirroring the VB mark in RTL.
	for half in 2:
		var uv := Transform2D(Vector2(0.5, 0), Vector2.DOWN, Vector2(half * 0.5, 0)) * quad
		var a := clear if half == 0 and not rtl else full
		var b := clear if half == 1 and rtl else full
		canvas.draw_polygon(rect * uv, PackedColorArray([a, b, b, a]), uv, asset("server.png"))


func box(bg: Color, radius := 0, x := 0, y := 0, line := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(px(radius))
	if line.a:
		style.set_border_width_all(px(1))
		style.border_color = line
	style.content_margin_left = px(x)
	style.content_margin_right = px(x)
	style.content_margin_top = px(y)
	style.content_margin_bottom = px(y)
	return style


func font(control: Control, size: int, color: Color, bold := false) -> void:
	control.add_theme_font_size_override("font_size", px(size))
	control.add_theme_color_override("font_color", color)
	if bold:
		if not _bold:
			_bold = FontVariation.new()
			_bold.base_font = EditorInterface.get_editor_theme().get_font("bold", "EditorFonts")
			_bold.variation_embolden = 0.06
		control.add_theme_font_override("font", _bold)


func button(b: Button, primary := false, subtle := false) -> void:
	var bg := ACCENT if primary else (Color.TRANSPARENT if subtle else HOVER)
	var ink := BG if primary else (SUB if subtle else INK)
	font(b, 12, ink, primary)
	b.add_theme_color_override("font_disabled_color", FAINT)
	b.add_theme_stylebox_override("disabled", box(PANEL, 7, 9, 7, LINE))
	b.add_theme_color_override("font_hover_color", BG if primary else INK)
	b.add_theme_color_override("font_pressed_color", ink)
	b.add_theme_color_override("font_hover_pressed_color", ink)
	b.add_theme_constant_override("h_separation", px(5))
	b.add_theme_stylebox_override("normal", box(bg, 7, 9, 7, Color.TRANSPARENT if primary or subtle else EDGE))
	b.add_theme_stylebox_override("hover", box(Color("bbff97") if primary else Color("293236"), 7, 9, 7))
	b.add_theme_stylebox_override("pressed", box(bg.darkened(0.12), 7, 9, 7))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 6, 0, 0, ACCENT))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func tab(b: Button, key: String) -> void:
	button(b, false, true)
	b.icon = icon(key, 16, Color.WHITE)
	font(b, 12, SUB, true)
	b.add_theme_color_override("icon_normal_color", SUB)
	b.add_theme_color_override("icon_pressed_color", ACCENT)
	b.add_theme_color_override("icon_hover_pressed_color", ACCENT)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_hover_pressed_color", INK)
	for state in ["normal", "pressed", "hover", "hover_pressed"]:
		var active: bool = "pressed" in state
		var style := box(PANEL if "hover" in state else Color.TRANSPARENT, 0, 2, 10)
		style.border_width_bottom = px(2 if active else 0)
		style.border_color = ACCENT if active else LINE
		b.add_theme_stylebox_override(state, style)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.tooltip_text = b.text


func input(edit: LineEdit) -> void:
	font(edit, 12, INK)
	edit.add_theme_color_override("font_uneditable_color", SUB)
	edit.add_theme_color_override("font_placeholder_color", FAINT)
	edit.add_theme_stylebox_override("normal", box(PANEL, 6, 10, 7, LINE))
	edit.add_theme_stylebox_override("read_only", box(PANEL, 6, 10, 7, LINE))
	edit.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 6, 0, 0, ACCENT))
	edit.custom_minimum_size.y = px(32)


func switch_texture(on: bool) -> Texture2D:
	var id := "switch_" + str(on)
	if not _icons.has(id):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="37" height="21"><rect width="37" height="21" rx="10.5" fill="#%s"/><circle cx="%s" cy="10.5" r="7.5" fill="#%s"/></svg>' % ["a1fa72" if on else "394247", "26.5" if on else "10.5", "10230f" if on else "ebefee"]
		var img := Image.new()
		img.load_svg_from_string(svg, px(21) / 21.0)
		_icons[id] = ImageTexture.create_from_image(img)
	return _icons[id]
