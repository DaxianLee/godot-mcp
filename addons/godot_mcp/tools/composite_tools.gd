@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## Pre-built UI templates that compose into builder_tree specs.
## Saves AI clients from describing common patterns from scratch.

const BuilderTools = preload("res://addons/godot_mcp/tools/builder_tools.gd")

const ACTION_SPECS := {
	"theme": {"required": ["theme_action"]},
	"ui": {
		"required": ["template"],
		"optional": ["parent", "name", "args"],
		"enum": {"template": ["dialog", "list_view", "nav_bar", "form", "toolbar", "card", "menu", "tab_container"]}
	}
}


func get_tools() -> Array[Dictionary]:
	return [
		_definition("theme", "Create or apply a theme to a Control or project.", ["theme"], {
			"theme_action": {"type": "string", "enum": ["list_presets", "create", "apply"]},
			"preset": {"type": "string", "enum": ["dark", "light", "high_contrast"]},
			"save_to": "string", "scope": "string", "node_path": "string"}, ["action", "theme_action"]),
		{
		"name": "ui",
		"description": """COMPOSITE_UI: One-call generation of common UI patterns.

Each template emits a builder_tree spec internally. Templates:
- card         title, subtitle, body, image, buttons and size
- menu         title, buttons and button_size
- tab_container tabs (strings or objects with a name)

- dialog       Title + message + button row inside a centered Panel.
                args: {title, message, buttons:["OK","Cancel"], size:{x,y}}
- list_view    Scrollable list of items.
                args: {items:[{text,icon?}], header_title?, selection_mode}
- nav_bar      Horizontal/vertical toggle button group.
                args: {tabs:["Home","Settings"], orientation:"horizontal"}
- form         GridContainer with Label + input pairs + submit/cancel row.
                args: {fields:[{label, type, name, options?}], submit_label, cancel_label}
                field types: text, number, bool, option
- toolbar      HBoxContainer of buttons with separators.
                args: {buttons:[{text, icon?, tooltip?}], spacing}

Examples:
- Dialog: {"template":"dialog","args":{"title":"Confirm","message":"Save changes?","buttons":["Save","Discard","Cancel"]}}
- Form:   {"template":"form","args":{"fields":[
            {"label":"Name","type":"text","name":"username"},
            {"label":"Age","type":"number","name":"age"},
            {"label":"Active","type":"bool","name":"active"}
          ],"submit_label":"Submit"}}""",
		"inputSchema": {
			"type": "object",
			"properties": {
				"action": {"type": "string", "enum": ["ui"]},
				"template": {"type": "string", "enum": ["dialog","list_view","nav_bar","form","toolbar", "card", "menu", "tab_container"]},
				"parent": {"type": "string"},
				"name": {"type": "string"},
				"args": {"type": "object"}
			},
			"required": ["action","template"]
		}
	}]


func _run(tool_name: String, args: Dictionary, ctx) -> Dictionary:
	if tool_name == "theme": return _theme(args, ctx)
	if tool_name != "ui":
		return _error("Unknown tool: %s" % tool_name)
	var template := str(args.get("template", ""))
	var template_args: Dictionary = args.get("args", {}) if args.get("args", {}) is Dictionary else {}
	var name := str(args.get("name", template.capitalize()))

	var spec: Dictionary
	match template:
		"card", "menu", "tab_container":
			spec = _panel_spec(template, name, template_args)
		"dialog":
			spec = _spec_dialog(name, template_args)
		"list_view":
			spec = _spec_list_view(name, template_args)
		"nav_bar":
			spec = _spec_nav_bar(name, template_args)
		"form":
			spec = _spec_form(name, template_args)
		"toolbar":
			spec = _spec_toolbar(name, template_args)
		_:
			return _error("Unknown template: %s" % template)

	# Delegate to builder_tree (it handles UndoRedo + selection + auto-save)
	var builder := BuilderTools.new()
	var build_args := {
		"action": "tree",
		"tree": spec,
		"parent": args.get("parent", ""),
		"action_name": "MCP: composite_ui %s" % template
	}
	return builder.execute_framework("tree", build_args, ctx)


# ============================================================================
# Templates
# ============================================================================

func _spec_dialog(name: String, a: Dictionary) -> Dictionary:
	var title := str(a.get("title", "Dialog"))
	var message := str(a.get("message", ""))
	var buttons: Array = a.get("buttons", ["OK"])
	var size: Dictionary = a.get("size", {"x": 320, "y": 180})

	var btn_row_children: Array = []
	for i in range(buttons.size()):
		btn_row_children.append({
			"type": "Button",
			"name": "Btn_%s" % str(buttons[i]).validate_filename(),
			"properties": {
				"text": str(buttons[i]),
				"custom_minimum_size": {"x": 80, "y": 32}
			}
		})

	var content_children: Array = [
		{
			"type": "Label",
			"name": "Title",
			"properties": {"text": title},
			"theme_overrides": {"font_sizes": {"font_size": 18}}
		},
		{
			"type": "HSeparator",
			"name": "Sep"
		},
		{
			"type": "Label",
			"name": "Message",
			"properties": {
				"text": message,
				"autowrap_mode": TextServer.AUTOWRAP_WORD_SMART
			}
		},
		{
			"type": "HBoxContainer",
			"name": "Buttons",
			"properties": {"alignment": BoxContainer.ALIGNMENT_END},
			"children": btn_row_children
		}
	]

	return {
		"type": "PanelContainer",
		"name": name,
		"properties": {"custom_minimum_size": size},
		"anchors_preset": "CENTER",
		"children": [{
			"type": "MarginContainer",
			"name": "Margin",
			"theme_overrides": {"constants": {
				"margin_left": 12, "margin_top": 12,
				"margin_right": 12, "margin_bottom": 12
			}},
			"children": [{
				"type": "VBoxContainer",
				"name": "Body",
				"theme_overrides": {"constants": {"separation": 8}},
				"children": content_children
			}]
		}]
	}


func _spec_list_view(name: String, a: Dictionary) -> Dictionary:
	var items: Array = a.get("items", [])
	var header_title = a.get("header_title", null)
	var selection_mode := str(a.get("selection_mode", "single"))

	var add_items: Array = []
	for it in items:
		if it is Dictionary:
			add_items.append(it)
		else:
			add_items.append({"text": str(it)})

	var item_list_spec := {
		"type": "ItemList",
		"name": "Items",
		"properties": {
			"select_mode": ItemList.SELECT_MULTI if selection_mode == "multi" else ItemList.SELECT_SINGLE
		},
		"add_items": add_items
	}

	var children: Array = []
	if header_title != null:
		children.append({
			"type": "Label",
			"name": "Header",
			"properties": {"text": str(header_title)},
			"theme_overrides": {"font_sizes": {"font_size": 16}}
		})
	children.append(item_list_spec)

	return {
		"type": "VBoxContainer",
		"name": name,
		"anchors_preset": "FULL_RECT",
		"theme_overrides": {"constants": {"separation": 6}},
		"children": children
	}


func _spec_nav_bar(name: String, a: Dictionary) -> Dictionary:
	var tabs: Array = a.get("tabs", [])
	var orientation := str(a.get("orientation", "horizontal"))

	var btns: Array = []
	for t in tabs:
		btns.append({
			"type": "Button",
			"name": "Tab_%s" % str(t).validate_filename(),
			"properties": {
				"text": str(t),
				"toggle_mode": true
			}
		})
	if not btns.is_empty():
		# Mark first as pressed
		btns[0]["properties"]["button_pressed"] = true

	var container_type := "HBoxContainer" if orientation == "horizontal" else "VBoxContainer"

	return {
		"type": container_type,
		"name": name,
		"theme_overrides": {"constants": {"separation": 4}},
		"children": btns
	}


func _spec_form(name: String, a: Dictionary) -> Dictionary:
	var fields: Array = a.get("fields", [])
	var submit_label := str(a.get("submit_label", "Submit"))
	var cancel_label := str(a.get("cancel_label", ""))

	var grid_children: Array = []
	for f in fields:
		if not (f is Dictionary):
			continue
		var lbl := str(f.get("label", str(f.get("name", ""))))
		var ftype := str(f.get("type", "text"))
		var fname := str(f.get("name", lbl))
		var options = f.get("options", null)

		grid_children.append({
			"type": "Label",
			"properties": {"text": lbl}
		})

		match ftype:
			"text":
				grid_children.append({
					"type": "LineEdit",
					"name": "Field_%s" % fname,
					"properties": {
						"placeholder_text": str(f.get("placeholder", "")),
						"text": str(f.get("default", ""))
					}
				})
			"number":
				grid_children.append({
					"type": "SpinBox",
					"name": "Field_%s" % fname,
					"properties": {
						"min_value": float(f.get("min", -999999)),
						"max_value": float(f.get("max", 999999)),
						"step": float(f.get("step", 1)),
						"value": float(f.get("default", 0))
					}
				})
			"bool":
				grid_children.append({
					"type": "CheckBox",
					"name": "Field_%s" % fname,
					"properties": {
						"button_pressed": bool(f.get("default", false)),
						"text": ""
					}
				})
			"option":
				var opts: Array = options if options is Array else []
				var add_items: Array = []
				for o in opts:
					add_items.append({"text": str(o)})
				grid_children.append({
					"type": "OptionButton",
					"name": "Field_%s" % fname,
					"add_items": add_items
				})
			_:
				grid_children.append({
					"type": "LineEdit",
					"name": "Field_%s" % fname
				})

	var btn_row: Array = [
		{"type": "Button", "name": "Submit",
		 "properties": {"text": submit_label, "custom_minimum_size": {"x": 100, "y": 32}}}
	]
	if cancel_label != "":
		btn_row.append({"type": "Button", "name": "Cancel",
		 "properties": {"text": cancel_label, "custom_minimum_size": {"x": 100, "y": 32}}})

	return {
		"type": "VBoxContainer",
		"name": name,
		"theme_overrides": {"constants": {"separation": 8}},
		"children": [
			{
				"type": "GridContainer",
				"name": "Fields",
				"properties": {"columns": 2},
				"theme_overrides": {"constants": {
					"h_separation": 12, "v_separation": 6
				}},
				"children": grid_children
			},
			{
				"type": "HBoxContainer",
				"name": "Actions",
				"properties": {"alignment": BoxContainer.ALIGNMENT_END},
				"children": btn_row
			}
		]
	}


func _spec_toolbar(name: String, a: Dictionary) -> Dictionary:
	var buttons: Array = a.get("buttons", [])
	var spacing := int(a.get("spacing", 4))

	var children: Array = []
	for i in range(buttons.size()):
		var b = buttons[i]
		if not (b is Dictionary):
			continue
		var props := {"text": str(b.get("text", ""))}
		if b.has("tooltip"):
			props["tooltip_text"] = str(b.tooltip)
		var btn_spec := {
			"type": "Button",
			"name": "Tool_%d" % i,
			"properties": props
		}
		if b.has("icon"):
			btn_spec["properties"]["icon"] = str(b.icon)
		children.append(btn_spec)
		# Add separator between buttons except after last
		if i < buttons.size() - 1:
			children.append({"type": "VSeparator", "name": "Sep_%d" % i})

	return {
		"type": "HBoxContainer",
		"name": name,
		"theme_overrides": {"constants": {"separation": spacing}},
		"children": children
	}


func _panel_spec(template: String, name: String, a: Dictionary) -> Dictionary:
	if template == "tab_container":
		var pages := []
		for item in a.get("tabs", ["Tab 1", "Tab 2"]):
			var title := str(item.get("name", "Tab") if item is Dictionary else item)
			pages.append({"type": "VBoxContainer", "name": title.validate_filename()})
		return {"type": "TabContainer", "name": name, "anchors_preset": "FULL_RECT", "children": pages}
	var menu := template == "menu"
	var children := []
	if not menu and a.get("image", "") != "":
		children.append({"type": "TextureRect", "name": "Image", "properties": {"texture": a.image,
			"expand_mode": 1, "stretch_mode": 5, "custom_minimum_size": {"x": 0, "y": 140}}})
	children.append({"type": "Label", "name": "Title", "properties": {
		"text": a.get("title", "Main Menu" if menu else "Card"), "horizontal_alignment": 1 if menu else 0},
		"theme_overrides": {"font_sizes": {"font_size": 32 if menu else 18}}})
	for key in ["subtitle", "body"]:
		if not menu and a.has(key):
			children.append({"type": "Label", "name": key.capitalize(), "properties": {"text": a[key], "autowrap_mode": TextServer.AUTOWRAP_WORD_SMART}})
	var buttons := []
	for label in a.get("buttons", ["Start", "Options", "Quit"] if menu else []):
		var props := {"text": label}
		if menu: props.custom_minimum_size = a.get("button_size", {"x": 200, "y": 44})
		buttons.append({"type": "Button", "name": "Btn_" + str(label).validate_filename(), "properties": props})
	if menu: children.append_array(buttons)
	elif buttons: children.append({"type": "HBoxContainer", "name": "Actions", "properties": {"alignment": 2}, "children": buttons})
	var body := {"type": "VBoxContainer", "name": "Content", "children": children,
		"theme_overrides": {"constants": {"separation": 12 if menu else 6}}}
	if menu: return {"type": "CenterContainer", "name": name, "anchors_preset": "FULL_RECT", "children": [body]}
	return {"type": "PanelContainer", "name": name, "properties": {"custom_minimum_size": a.get("size", {"x": 280, "y": 0})},
		"children": [{"type": "MarginContainer", "name": "Margin", "children": [body],
		"theme_overrides": {"constants": {"margin_left": 12, "margin_right": 12, "margin_top": 12, "margin_bottom": 12}}}]}


const PALETTES := {
	"dark": ["262629", "33363b", "e0e0e6", "19191c", "3d4045", "4d4f57", "2b2e33", "4a8fd9"],
	"light": ["f0f0f2", "ffffff", "1f1f24", "b8b8bd", "e6e6eb", "d1d1d9", "bfbfc7", "2166cc"],
	"high_contrast": ["000000", "000000", "ffffff", "ffffff", "000000", "262626", "404000", "ffff00"]
}


func _theme(args: Dictionary, ctx) -> Dictionary:
	var action = args.get("theme_action")
	if action == "list_presets": return _success({"presets": PALETTES.keys(), "count": PALETTES.size()})
	var preset := str(args.get("preset", "dark"))
	if action not in ["create", "apply"] or not PALETTES.has(preset): return _error("Unknown theme action or preset")
	var colors: Array = PALETTES[preset]
	var theme := Theme.new()
	theme.default_font_size = 14
	for cls in ["Label", "Button", "LineEdit", "CheckBox"]:
		theme.set_color("font_color", cls, Color(colors[2]))
	theme.set_color("caret_color", "LineEdit", Color(colors[7]))
	for spec in [["PanelContainer", "panel", 1, 3, 6, 8], ["Panel", "panel", 1, 3, 6, 8],
			["Button", "normal", 4, 3, 5, 8], ["Button", "hover", 5, 7, 5, 8],
			["Button", "pressed", 6, 7, 5, 8], ["LineEdit", "normal", 0, 3, 4, 6]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(colors[spec[2]])
		box.border_color = Color(colors[spec[3]])
		box.set_border_width_all(2 if preset == "high_contrast" else 1)
		box.set_corner_radius_all(spec[4])
		box.set_content_margin_all(spec[5])
		theme.set_stylebox(spec[1], spec[0], box)
	var path := str(args.get("save_to", ""))
	var project: bool = args.get("scope") == "project"
	if path == "" and action == "create": return _error("save_to is required")
	if project and path == "": path = "res://mcp_theme_%s.tres" % preset
	if path != "":
		if not path.begins_with("res://"): path = "res://" + path
		if path.get_extension() not in ["tres", "res"]: path += ".tres"
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		if ResourceSaver.save(theme, path) != OK: return _error("Cannot save theme")
	if action == "create": return _success({"preset": preset, "path": path})
	if project:
		ProjectSettings.set_setting("gui/theme/custom", path)
		if ProjectSettings.save() != OK: return _error("Failed to save project settings")
		return _success({"preset": preset, "path": path, "scope": "project"})
	var node := _find_node_by_path(args.get("node_path", "")) as Control
	if not node: return _error("Expected a Control")
	node.theme = theme
	_mark_mutated(ctx)
	return _success({"preset": preset, "node": _get_scene_path(node), "saved_to": path})
