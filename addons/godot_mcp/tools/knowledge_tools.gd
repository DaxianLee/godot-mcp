@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## Read-only Godot reference data for AI clients.
## Single tool with `topic` parameter — returns slices of constant tables.
## All data is embedded; no external file or network IO.

const TOPICS := [
	"index",
	"control_hierarchy",
	"critical_properties",
	"common_signals",
	"theme_overrides",
	"anchor_presets",
	"size_flags",
	"layout_modes",
	"script_templates"
]

const ACTION_SPECS := {
	"get": {
		"required": ["topic"],
		"optional": ["class", "search"],
		"enum": {"topic": ["index","control_hierarchy","critical_properties","common_signals",
			"theme_overrides","anchor_presets","size_flags","layout_modes","script_templates"]}
	}
}


func get_tools() -> Array[Dictionary]:
	return [{
		"name": "get",
		"description": """KNOWLEDGE_GET: Read-only Godot 4 reference data for AI clients.

Topics:
- index               List of all topics + counts; call this first to discover what's available
- control_hierarchy   Tree of Control subclasses
- critical_properties Per-class commonly-needed properties (with type, why, default)
- common_signals      Signal names + parameter types per class
- theme_overrides     theme_override_<bucket> keys per class
- anchor_presets      Control.LayoutPreset string -> int mapping
- size_flags          Container size flag bit values
- layout_modes        Container vs anchored Control rules
- script_templates    Inline GDScript templates (platformer_2d, ui_button_handler, ...)

Filters:
- class:    Restrict to a single class name (e.g. "Button", "Tree")
- search:   Substring filter on names/keys

Examples:
- {"topic":"index"}
- {"topic":"critical_properties", "class":"Tree"}
- {"topic":"common_signals", "class":"LineEdit"}
- {"topic":"script_templates"}""",
		"inputSchema": {
			"type": "object",
			"properties": {
				"action": {"type": "string", "enum": ["get"]},
				"topic": {"type": "string", "enum": TOPICS},
				"class": {"type": "string"},
				"search": {"type": "string"}
			},
			"required": ["topic"]
		}
	}]


func _run(tool_name: String, args: Dictionary, _ctx) -> Dictionary:
	if tool_name != "get":
		return _error("Unknown tool: %s" % tool_name)
	var topic := str(args.get("topic", ""))
	var cls := str(args.get("class", ""))
	var search := str(args.get("search", ""))

	match topic:
		"index":               return _success(_index(), "Available knowledge topics")
		"control_hierarchy":   return _success(_filter_class_dict(CONTROL_HIERARCHY, cls, search))
		"critical_properties": return _success(_filter_class_dict(CRITICAL_PROPERTIES, cls, search))
		"common_signals":      return _success(_filter_class_dict(COMMON_SIGNALS, cls, search))
		"theme_overrides":     return _success(_filter_theme(cls, search))
		"anchor_presets":      return _success(ANCHOR_PRESETS)
		"size_flags":          return _success(SIZE_FLAGS)
		"layout_modes":        return _success(LAYOUT_MODES)
		"script_templates":    return _success(_filter_templates(search))
		_:
			return _error("Unknown topic: %s" % topic)


func _index() -> Dictionary:
	return {
		"topics": TOPICS,
		"counts": {
			"control_hierarchy":   CONTROL_HIERARCHY.size(),
			"critical_properties": CRITICAL_PROPERTIES.size(),
			"common_signals":      COMMON_SIGNALS.size(),
			"theme_overrides":     THEME_OVERRIDES.size(),
			"anchor_presets":      ANCHOR_PRESETS.size(),
			"size_flags":          SIZE_FLAGS.size(),
			"layout_modes":        LAYOUT_MODES.size(),
			"script_templates":    SCRIPT_TEMPLATES.size()
		},
		"hint": "Pass topic + optional class for class-specific slices"
	}


func _filter_class_dict(d: Dictionary, cls: String, search: String) -> Dictionary:
	if cls != "":
		if d.has(cls):
			return {cls: d[cls]}
		return {}
	if search == "":
		return d
	var out := {}
	var s := search.to_lower()
	for k in d:
		if str(k).to_lower().contains(s):
			out[k] = d[k]
	return out


func _filter_theme(cls: String, search: String) -> Dictionary:
	if cls == "" and search == "":
		return THEME_OVERRIDES
	var out := {}
	for bucket in THEME_OVERRIDES:
		var classes_dict: Dictionary = THEME_OVERRIDES[bucket]
		if cls != "":
			if classes_dict.has(cls):
				out[bucket] = {cls: classes_dict[cls]}
		else:
			var sub := {}
			var s := search.to_lower()
			for k in classes_dict:
				if str(k).to_lower().contains(s):
					sub[k] = classes_dict[k]
			if not sub.is_empty():
				out[bucket] = sub
	return out


func _filter_templates(search: String) -> Dictionary:
	if search == "":
		return SCRIPT_TEMPLATES
	var out := {}
	var s := search.to_lower()
	for k in SCRIPT_TEMPLATES:
		if str(k).to_lower().contains(s) or str(SCRIPT_TEMPLATES[k]).to_lower().contains(s):
			out[k] = SCRIPT_TEMPLATES[k]
	return out


# ============================================================================
# DATA TABLES
# ============================================================================

const CONTROL_HIERARCHY := {
	"Control": {"parent": "CanvasItem", "abstract": false,
		"subclasses": ["Container","Label","RichTextLabel","Button","BaseButton","Range",
			"TextureRect","NinePatchRect","Panel","ColorRect","ReferenceRect",
			"Separator","TextEdit","CodeEdit","LineEdit","Tree","ItemList",
			"GraphEdit","GraphNode","TabBar","MenuBar","VideoStreamPlayer",
			"SubViewportContainer","ColorPicker","FileDialog","AcceptDialog","Popup"]},
	"Container": {"parent": "Control", "abstract": true,
		"subclasses": ["BoxContainer","FlowContainer","GridContainer","SplitContainer",
			"TabContainer","ScrollContainer","MarginContainer","PanelContainer",
			"CenterContainer","AspectRatioContainer","SubViewportContainer"]},
	"BoxContainer": {"parent": "Container", "abstract": true,
		"subclasses": ["HBoxContainer","VBoxContainer"]},
	"FlowContainer": {"parent": "Container", "abstract": true,
		"subclasses": ["HFlowContainer","VFlowContainer"]},
	"SplitContainer": {"parent": "Container", "abstract": true,
		"subclasses": ["HSplitContainer","VSplitContainer"]},
	"BaseButton": {"parent": "Control", "abstract": true,
		"subclasses": ["Button","CheckBox","CheckButton","OptionButton","MenuButton",
			"LinkButton","TextureButton","ColorPickerButton"]},
	"Range": {"parent": "Control", "abstract": true,
		"subclasses": ["ProgressBar","HSlider","VSlider","SpinBox","ScrollBar"]},
	"ScrollBar": {"parent": "Range", "abstract": true,
		"subclasses": ["HScrollBar","VScrollBar"]},
	"Separator": {"parent": "Control", "abstract": true,
		"subclasses": ["HSeparator","VSeparator"]},
	"TextEdit": {"parent": "Control", "subclasses": ["CodeEdit"]},
	"AcceptDialog": {"parent": "Window", "subclasses": ["ConfirmationDialog","FileDialog"]},
	"Popup": {"parent": "Window", "subclasses": ["PopupMenu","PopupPanel"]}
}

const CRITICAL_PROPERTIES := {
	"Control": [
		{"name":"custom_minimum_size","type":"Vector2","why":"Minimum size for Container layout"},
		{"name":"size_flags_horizontal","type":"int","why":"How Container distributes horizontal space"},
		{"name":"size_flags_vertical","type":"int","why":"How Container distributes vertical space"},
		{"name":"mouse_filter","type":"int","why":"MOUSE_FILTER_PASS|STOP|IGNORE for input handling"},
		{"name":"focus_mode","type":"int","why":"FOCUS_NONE|CLICK|ALL for keyboard navigation"}
	],
	"Button": [
		{"name":"text","type":"String","why":"Visible label"},
		{"name":"icon","type":"Texture2D","why":"Optional icon (res:// path)"},
		{"name":"flat","type":"bool","why":"Borderless flat style"},
		{"name":"toggle_mode","type":"bool","default":false,"why":"Two-state button"},
		{"name":"button_pressed","type":"bool","why":"Initial pressed state when toggle_mode=true"},
		{"name":"alignment","type":"int","common_values":["LEFT","CENTER","RIGHT"]},
		{"name":"button_group","type":"ButtonGroup","why":"Mutual exclusion with other Buttons"}
	],
	"CheckBox": [
		{"name":"text","type":"String"},
		{"name":"button_pressed","type":"bool","why":"Initial check state"}
	],
	"CheckButton": [
		{"name":"text","type":"String"},
		{"name":"button_pressed","type":"bool"}
	],
	"OptionButton": [
		{"name":"selected","type":"int","why":"Index of selected item"},
		{"name":"allow_reselect","type":"bool"},
		{"setup":"Use builder add_items spec — items not settable as a property"}
	],
	"MenuButton": [
		{"name":"text","type":"String"},
		{"setup":"Use builder add_items spec; PopupMenu accessible via get_popup()"}
	],
	"LinkButton": [
		{"name":"text","type":"String"},
		{"name":"uri","type":"String","why":"URL opened on click"},
		{"name":"underline","type":"int","common_values":["NEVER","ALWAYS","ON_HOVER"]}
	],
	"TextureButton": [
		{"name":"texture_normal","type":"Texture2D"},
		{"name":"texture_pressed","type":"Texture2D"},
		{"name":"texture_hover","type":"Texture2D"},
		{"name":"stretch_mode","type":"int","common_values":["SCALE","TILE","KEEP","KEEP_CENTERED","KEEP_ASPECT","KEEP_ASPECT_CENTERED","KEEP_ASPECT_COVERED"]}
	],
	"ColorPickerButton": [
		{"name":"color","type":"Color"},
		{"name":"edit_alpha","type":"bool","default":true}
	],
	"Label": [
		{"name":"text","type":"String"},
		{"name":"horizontal_alignment","type":"int","common_values":["LEFT","CENTER","RIGHT","FILL"]},
		{"name":"vertical_alignment","type":"int","common_values":["TOP","CENTER","BOTTOM","FILL"]},
		{"name":"autowrap_mode","type":"int","common_values":["OFF","ARBITRARY","WORD","WORD_SMART"]},
		{"name":"text_overrun_behavior","type":"int","common_values":["TRIM_NONE","TRIM_CHAR","TRIM_WORD","TRIM_ELLIPSIS","TRIM_WORD_ELLIPSIS"]}
	],
	"RichTextLabel": [
		{"name":"text","type":"String","why":"Plain text or BBCode"},
		{"name":"bbcode_enabled","type":"bool","why":"Required to render BBCode markup"},
		{"name":"fit_content","type":"bool","why":"Auto-resize to content"},
		{"name":"scroll_active","type":"bool"}
	],
	"LineEdit": [
		{"name":"text","type":"String"},
		{"name":"placeholder_text","type":"String"},
		{"name":"editable","type":"bool","default":true},
		{"name":"secret","type":"bool","why":"Password mode"},
		{"name":"max_length","type":"int"}
	],
	"TextEdit": [
		{"name":"text","type":"String"},
		{"name":"placeholder_text","type":"String"},
		{"name":"editable","type":"bool","default":true},
		{"name":"wrap_mode","type":"int"}
	],
	"CodeEdit": [
		{"name":"text","type":"String"},
		{"name":"syntax_highlighter","type":"SyntaxHighlighter","why":"Attach CodeHighlighter for colored code"}
	],
	"ProgressBar": [
		{"name":"value","type":"float"},
		{"name":"min_value","type":"float","default":0.0},
		{"name":"max_value","type":"float","default":100.0},
		{"name":"step","type":"float","default":0.01},
		{"name":"show_percentage","type":"bool","default":true},
		{"name":"indeterminate","type":"bool","why":"Marquee-style without value"},
		{"name":"fill_mode","type":"int","common_values":["BEGIN_TO_END","END_TO_BEGIN","TOP_TO_BOTTOM","BOTTOM_TO_TOP"]}
	],
	"HSlider": [
		{"name":"value","type":"float"},
		{"name":"min_value","type":"float","default":0.0},
		{"name":"max_value","type":"float","default":100.0},
		{"name":"step","type":"float","default":1.0},
		{"name":"tick_count","type":"int"}
	],
	"VSlider": [
		{"name":"value","type":"float"},
		{"name":"min_value","type":"float"},
		{"name":"max_value","type":"float"},
		{"name":"step","type":"float"}
	],
	"SpinBox": [
		{"name":"value","type":"float"},
		{"name":"min_value","type":"float"},
		{"name":"max_value","type":"float"},
		{"name":"step","type":"float"},
		{"name":"prefix","type":"String"},
		{"name":"suffix","type":"String"},
		{"name":"alignment","type":"int"}
	],
	"Tree": [
		{"name":"columns","type":"int","why":"Must set before populating"},
		{"name":"hide_root","type":"bool"},
		{"name":"select_mode","type":"int","common_values":["SINGLE","ROW","MULTI"]},
		{"name":"allow_search","type":"bool"},
		{"setup":"Use builder tree_columns + tree_items spec; or call create_item() in script"}
	],
	"ItemList": [
		{"name":"select_mode","type":"int","common_values":["SINGLE","MULTI"]},
		{"name":"max_columns","type":"int"},
		{"name":"icon_mode","type":"int","common_values":["TOP","LEFT"]},
		{"setup":"Use builder add_items spec"}
	],
	"TabContainer": [
		{"name":"current_tab","type":"int"},
		{"name":"tab_alignment","type":"int","common_values":["LEFT","CENTER","RIGHT"]},
		{"name":"clip_tabs","type":"bool"},
		{"setup":"Children become tabs; use builder tab_titles spec to set titles"}
	],
	"TabBar": [
		{"name":"current_tab","type":"int"},
		{"setup":"Use add_tab() per tab title; standalone (not auto-tied to children)"}
	],
	"BoxContainer": [
		{"name":"alignment","type":"int","common_values":["BEGIN","CENTER","END"]}
	],
	"GridContainer": [
		{"name":"columns","type":"int","why":"Required (default 1)"}
	],
	"FlowContainer": [
		{"name":"alignment","type":"int"}
	],
	"SplitContainer": [
		{"name":"split_offset","type":"int"},
		{"name":"collapsed","type":"bool"}
	],
	"ScrollContainer": [
		{"name":"horizontal_scroll_mode","type":"int"},
		{"name":"vertical_scroll_mode","type":"int"},
		{"name":"follow_focus","type":"bool"}
	],
	"MarginContainer": [
		{"setup":"Use theme_overrides.constants.margin_left/top/right/bottom"}
	],
	"AspectRatioContainer": [
		{"name":"ratio","type":"float","default":1.0},
		{"name":"stretch_mode","type":"int"},
		{"name":"alignment_horizontal","type":"int"},
		{"name":"alignment_vertical","type":"int"}
	],
	"ColorPicker": [
		{"name":"color","type":"Color"},
		{"name":"edit_alpha","type":"bool","default":true},
		{"name":"presets_visible","type":"bool"}
	],
	"ColorRect": [
		{"name":"color","type":"Color"}
	],
	"TextureRect": [
		{"name":"texture","type":"Texture2D"},
		{"name":"expand_mode","type":"int","common_values":["KEEP_SIZE","IGNORE_SIZE","FIT_WIDTH","FIT_WIDTH_PROPORTIONAL","FIT_HEIGHT","FIT_HEIGHT_PROPORTIONAL"]},
		{"name":"stretch_mode","type":"int","common_values":["SCALE","TILE","KEEP","KEEP_CENTERED","KEEP_ASPECT","KEEP_ASPECT_CENTERED","KEEP_ASPECT_COVERED"]}
	],
	"NinePatchRect": [
		{"name":"texture","type":"Texture2D"},
		{"name":"patch_margin_left","type":"int"},
		{"name":"patch_margin_top","type":"int"},
		{"name":"patch_margin_right","type":"int"},
		{"name":"patch_margin_bottom","type":"int"}
	],
	"Panel": [
		{"setup":"Use theme_overrides.styles.panel for background StyleBox"}
	],
	"PanelContainer": [
		{"setup":"Use theme_overrides.styles.panel"}
	],
	"FileDialog": [
		{"name":"file_mode","type":"int","common_values":["OPEN_FILE","OPEN_FILES","OPEN_DIR","OPEN_ANY","SAVE_FILE"]},
		{"name":"access","type":"int","common_values":["RESOURCES","USERDATA","FILESYSTEM"]},
		{"name":"filters","type":"PackedStringArray","why":"e.g. ['*.png ; PNG Images']"},
		{"name":"current_path","type":"String"}
	],
	"AcceptDialog": [
		{"name":"dialog_text","type":"String"},
		{"name":"title","type":"String"},
		{"name":"ok_button_text","type":"String"}
	],
	"ConfirmationDialog": [
		{"name":"dialog_text","type":"String"},
		{"name":"title","type":"String"},
		{"name":"cancel_button_text","type":"String"}
	],
	"PopupMenu": [
		{"setup":"Use builder add_items; menu items only via add_item() / add_separator()"}
	],
	"GraphEdit": [
		{"name":"zoom","type":"float"},
		{"name":"show_grid","type":"bool"},
		{"name":"snapping_enabled","type":"bool"},
		{"setup":"Children must be GraphNode; connect via connect_node()"}
	],
	"GraphNode": [
		{"name":"title","type":"String"},
		{"name":"position_offset","type":"Vector2","why":"Position within GraphEdit canvas"},
		{"name":"resizable","type":"bool"}
	],
	"VideoStreamPlayer": [
		{"name":"stream","type":"VideoStream"},
		{"name":"playing","type":"bool"},
		{"name":"loop","type":"bool"},
		{"name":"autoplay","type":"bool"}
	]
}

const COMMON_SIGNALS := {
	"BaseButton": ["pressed", "button_down", "button_up", "toggled(bool)"],
	"Button": ["pressed", "button_down", "button_up", "toggled(bool)"],
	"CheckBox": ["pressed", "toggled(bool)"],
	"CheckButton": ["pressed", "toggled(bool)"],
	"OptionButton": ["item_selected(int)", "item_focused(int)"],
	"MenuButton": ["about_to_popup"],
	"LinkButton": ["pressed"],
	"ColorPickerButton": ["color_changed(Color)", "popup_closed"],
	"LineEdit": ["text_changed(String)", "text_submitted(String)", "text_change_rejected(String)"],
	"TextEdit": ["text_changed", "text_set", "lines_edited_from(int,int)", "caret_changed"],
	"CodeEdit": ["code_completion_requested", "symbol_lookup", "breakpoint_toggled(int)"],
	"Range": ["value_changed(float)", "changed"],
	"HSlider": ["value_changed(float)", "drag_started", "drag_ended(bool)"],
	"VSlider": ["value_changed(float)", "drag_started", "drag_ended(bool)"],
	"SpinBox": ["value_changed(float)"],
	"Tree": ["item_selected", "item_activated", "item_edited", "item_collapsed(TreeItem)",
		"cell_selected", "multi_selected(TreeItem,int,bool)", "button_clicked(TreeItem,int,int,int)"],
	"ItemList": ["item_selected(int)", "item_activated(int)", "multi_selected(int,bool)",
		"empty_clicked(Vector2,int)"],
	"TabContainer": ["tab_changed(int)", "tab_clicked(int)", "tab_selected(int)"],
	"TabBar": ["tab_changed(int)", "tab_clicked(int)", "tab_close_pressed(int)"],
	"ScrollContainer": ["scroll_started", "scroll_ended"],
	"ColorPicker": ["color_changed(Color)", "preset_added(Color)", "preset_removed(Color)"],
	"Window": ["close_requested", "go_back_requested", "visibility_changed", "about_to_popup",
		"theme_changed", "window_input(InputEvent)"],
	"AcceptDialog": ["confirmed", "canceled", "custom_action(StringName)"],
	"FileDialog": ["file_selected(String)", "files_selected(PackedStringArray)", "dir_selected(String)"],
	"PopupMenu": ["id_pressed(int)", "index_pressed(int)", "menu_changed"],
	"GraphEdit": ["connection_request(StringName,int,StringName,int)",
		"disconnection_request(StringName,int,StringName,int)",
		"node_selected(Node)", "node_deselected(Node)"],
	"GraphNode": ["dragged(Vector2,Vector2)", "raise_request", "delete_request",
		"resize_request(Vector2)", "slot_updated(int)"],
	"VideoStreamPlayer": ["finished"],
	"Control": ["resized", "size_flags_changed", "minimum_size_changed", "theme_changed",
		"focus_entered", "focus_exited", "mouse_entered", "mouse_exited",
		"gui_input(InputEvent)"]
}

const THEME_OVERRIDES := {
	"colors": {
		"Button":      ["font_color","font_pressed_color","font_hover_color",
			"font_disabled_color","font_focus_color","icon_normal_color"],
		"Label":       ["font_color","font_outline_color","font_shadow_color"],
		"RichTextLabel":["default_color","font_outline_color","font_shadow_color",
			"selection_color","table_odd_row_bg","table_even_row_bg"],
		"LineEdit":    ["font_color","font_uneditable_color","font_selected_color",
			"caret_color","selection_color"],
		"TextEdit":    ["font_color","font_selected_color","font_readonly_color",
			"caret_color","background_color","selection_color"],
		"ProgressBar": ["font_color","font_outline_color"],
		"Tree":        ["title_button_color","custom_button_font_highlight",
			"font_color","guide_color","relationship_line_color"],
		"OptionButton":["font_color","font_pressed_color","font_hover_color"],
		"CheckBox":    ["font_color","font_pressed_color"]
	},
	"fonts": {
		"Button":["font"], "Label":["font"], "LineEdit":["font"],
		"TextEdit":["font"], "RichTextLabel":["normal_font","bold_font",
			"italic_font","bold_italic_font","mono_font"],
		"ProgressBar":["font"], "Tree":["font","title_button_font"]
	},
	"font_sizes": {
		"Button":["font_size"], "Label":["font_size"], "LineEdit":["font_size"],
		"TextEdit":["font_size"], "RichTextLabel":["normal_font_size","bold_font_size",
			"italic_font_size","bold_italic_font_size","mono_font_size"],
		"ProgressBar":["font_size"]
	},
	"constants": {
		"BoxContainer":["separation"],
		"GridContainer":["h_separation","v_separation"],
		"FlowContainer":["h_separation","v_separation"],
		"MarginContainer":["margin_left","margin_top","margin_right","margin_bottom"],
		"ScrollContainer":["separation"],
		"SplitContainer":["separation","autohide","minimum_grab_thickness"],
		"TabContainer":["side_margin","icon_separation"],
		"Tree":["item_margin","button_margin","draw_relationship_lines","scroll_speed"],
		"Button":["h_separation"],
		"OptionButton":["h_separation","arrow_margin"]
	},
	"styles": {
		"Button":["normal","hover","pressed","disabled","focus"],
		"Panel":["panel"], "PanelContainer":["panel"],
		"LineEdit":["normal","focus","read_only"],
		"TextEdit":["normal","focus","read_only"],
		"OptionButton":["normal","hover","pressed","disabled","focus"],
		"PopupMenu":["panel","hover","separator","labeled_separator_left","labeled_separator_right"],
		"ProgressBar":["background","fill"],
		"ScrollContainer":["panel"],
		"Tree":["panel","focus","selected","selected_focus","cursor","button_pressed"]
	},
	"icons": {
		"Button":["icon"], "CheckBox":["checked","unchecked","radio_checked","radio_unchecked"],
		"OptionButton":["arrow"], "MenuButton":["arrow"],
		"PopupMenu":["checked","unchecked","radio_checked","radio_unchecked","submenu"],
		"Tree":["select_arrow","arrow_collapsed","arrow"]
	}
}

const ANCHOR_PRESETS := {
	"TOP_LEFT": 0, "TOP_RIGHT": 1, "BOTTOM_LEFT": 2, "BOTTOM_RIGHT": 3,
	"CENTER_LEFT": 4, "CENTER_TOP": 5, "CENTER_RIGHT": 6, "CENTER_BOTTOM": 7,
	"CENTER": 8, "LEFT_WIDE": 9, "TOP_WIDE": 10, "RIGHT_WIDE": 11,
	"BOTTOM_WIDE": 12, "VCENTER_WIDE": 13, "HCENTER_WIDE": 14, "FULL_RECT": 15
}

const SIZE_FLAGS := {
	"FILL": 1,
	"EXPAND": 2,
	"EXPAND_FILL": 3,
	"SHRINK_CENTER": 4,
	"SHRINK_END": 8,
	"description": "Combine via bitwise OR. EXPAND_FILL=3 is the most common (fill available space). SHRINK_CENTER=4 centers without filling."
}

const LAYOUT_MODES := {
	"anchors": "Free positioning via anchor_left/top/right/bottom + offset_left/top/right/bottom. Use when parent is a plain Control or the scene root.",
	"container": "Parent (Container subclass) controls child position+size automatically. Children should not set anchors — only size_flags_horizontal/vertical and custom_minimum_size.",
	"hint": "Use anchors_preset (FULL_RECT/CENTER/TOP_LEFT/...) for anchored mode. For Container children, use builder spec without anchors_preset.",
	"common_pitfalls": [
		"Setting anchors_preset on a Container child — the Container will silently override it.",
		"Forgetting custom_minimum_size on a Container child — collapses to zero.",
		"Mixing Node2D and Control under the same parent — they don't share coordinate systems."
	]
}

const SCRIPT_TEMPLATES := {
	"platformer_2d": "extends CharacterBody2D\n\n@export var speed: float = 300.0\n@export var jump_velocity: float = -400.0\nvar gravity: float = ProjectSettings.get_setting(\"physics/2d/default_gravity\")\n\nfunc _physics_process(delta: float) -> void:\n\tif not is_on_floor():\n\t\tvelocity.y += gravity * delta\n\tif Input.is_action_just_pressed(\"ui_accept\") and is_on_floor():\n\t\tvelocity.y = jump_velocity\n\tvar direction := Input.get_axis(\"ui_left\", \"ui_right\")\n\tif direction:\n\t\tvelocity.x = direction * speed\n\telse:\n\t\tvelocity.x = move_toward(velocity.x, 0, speed)\n\tmove_and_slide()\n",

	"rigidbody_3d_pickup": "extends RigidBody3D\n\n@export var rotate_speed: float = 1.0\nvar held: bool = false\n\nfunc _physics_process(delta: float) -> void:\n\tif not held:\n\t\trotation.y += rotate_speed * delta\n\nfunc pickup() -> void:\n\theld = true\n\tfreeze = true\n\nfunc drop() -> void:\n\theld = false\n\tfreeze = false\n",

	"ui_button_handler": "extends Button\n\nfunc _ready() -> void:\n\tpressed.connect(_on_pressed)\n\nfunc _on_pressed() -> void:\n\tprint(\"%s pressed\" % name)\n",

	"scene_loader": "extends Node\n\nfunc load_scene(path: String) -> void:\n\tassert(ResourceLoader.exists(path), \"Scene not found: %s\" % path)\n\tvar packed: PackedScene = load(path)\n\tget_tree().change_scene_to_packed(packed)\n",

	"tween_helper": "extends Node\n\nfunc fade_in(target: CanvasItem, duration: float = 0.3) -> Tween:\n\ttarget.modulate.a = 0.0\n\tvar tw := create_tween()\n\ttw.tween_property(target, \"modulate:a\", 1.0, duration)\n\treturn tw\n\nfunc fade_out(target: CanvasItem, duration: float = 0.3) -> Tween:\n\tvar tw := create_tween()\n\ttw.tween_property(target, \"modulate:a\", 0.0, duration)\n\treturn tw\n",

	"signal_bus": "extends Node\n## Autoload as 'EventBus' for global signals.\n\nsignal player_died\nsignal score_changed(new_score: int)\nsignal level_complete(level_name: String)\nsignal dialog_requested(text: String, options: Array)\n",

	"state_machine_basic": "extends Node\nclass_name StateMachine\n\n@export var initial_state: NodePath\nvar current_state: Node\n\nfunc _ready() -> void:\n\tif initial_state.is_empty(): return\n\tcurrent_state = get_node(initial_state)\n\tif current_state and current_state.has_method(\"enter\"):\n\t\tcurrent_state.enter()\n\nfunc transition(state_name: String) -> void:\n\tvar new_state := get_node_or_null(state_name)\n\tif new_state == null: return\n\tif current_state and current_state.has_method(\"exit\"):\n\t\tcurrent_state.exit()\n\tcurrent_state = new_state\n\tif current_state.has_method(\"enter\"):\n\t\tcurrent_state.enter()\n\nfunc _physics_process(delta: float) -> void:\n\tif current_state and current_state.has_method(\"physics_update\"):\n\t\tcurrent_state.physics_update(delta)\n",

	"input_action_helper": "extends Node\n\nfunc bind_action(action: String, callable: Callable) -> void:\n\tif not InputMap.has_action(action):\n\t\tpush_warning(\"Action '%s' not in InputMap\" % action)\n\t\treturn\n\tset_process_input(true)\n\nfunc _input(event: InputEvent) -> void:\n\tfor action in InputMap.get_actions():\n\t\tif event.is_action_pressed(action):\n\t\t\tprint(\"Action: %s\" % action)\n"
}
