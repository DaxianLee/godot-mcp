@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## Atomic multi-node tree construction.
## A single builder_tree call creates a whole subtree (any depth, any number
## of nodes/properties/signals/scripts) inside ONE EditorUndoRedoManager
## action — so a single Ctrl+Z reverts the entire build.
##
## See ACTION_SPECS below for the JSON spec.

const InlineScriptWriter = preload("res://addons/godot_mcp/utils/inline_script_writer.gd")

const ACTION_SPECS := {
	"tree": {
		"required": ["tree"],
		"optional": ["parent", "action_name"],
		"enum": {}
	}
}

## Control.LayoutPreset string → int mapping.
const ANCHOR_PRESET_MAP := {
	"TOP_LEFT": 0, "TOP_RIGHT": 1, "BOTTOM_LEFT": 2, "BOTTOM_RIGHT": 3,
	"CENTER_LEFT": 4, "CENTER_TOP": 5, "CENTER_RIGHT": 6, "CENTER_BOTTOM": 7,
	"CENTER": 8, "LEFT_WIDE": 9, "TOP_WIDE": 10, "RIGHT_WIDE": 11,
	"BOTTOM_WIDE": 12, "VCENTER_WIDE": 13, "HCENTER_WIDE": 14, "FULL_RECT": 15
}


func get_tools() -> Array[Dictionary]:
	return [{
		"name": "tree",
		"description": """BUILDER_TREE: Atomically create a multi-level node hierarchy in one Ctrl+Z step.

Pass a JSON tree describing nodes, properties, theme overrides, anchors,
groups, signals, scripts, and special construction (Tree columns, OptionButton
items, TabContainer titles). The whole construction is one undo step.

Spec for each node:
{
  "type": "Button",                    // ClassDB class name (required)
  "name": "OK",                        // optional, auto-named if missing
  "properties": {"text": "OK", ...},   // raw editable properties
  "theme_overrides": {                 // expanded into theme_override_<bucket>/<key>
    "colors": {...}, "fonts": {...}, "font_sizes": {...},
    "constants": {...}, "styles": {...}, "icons": {...}
  },
  "anchors_preset": "FULL_RECT",       // Control.LayoutPreset string
  "groups": ["ui", "buttons"],
  "meta": {"role": "primary"},
  "signals": [
    {"signal": "pressed", "target": "/root/Main", "method": "_on_ok",
     "binds": [42], "flags": ["CONNECT_PERSIST"]}
  ],
  "script": {                          // one of:
    "path": "res://scripts/x.gd",
    "inline": "extends Button\\nfunc _on_ok():\\n\\tprint('ok')",
    "save_as": "res://scripts/optional_explicit_path.gd"
  },
  "add_items": [                       // OptionButton/MenuButton/PopupMenu/ItemList
    {"text": "A", "icon": "res://x.png", "id": 0},
    {"separator": true}
  ],
  "tab_titles": ["General", "Audio"],  // TabContainer/TabBar
  "tree_columns": 2,                   // Tree
  "tree_items": [...],                 // Tree
  "children": [ /* recursive */ ]
}

Parameters:
- parent: NodePath of where to attach the root of `tree` (default: scene root)
- tree:   the root spec node
- action_name: undo label (default: "MCP: build <name>")

Example — a panel with title and OK button:
{"action":"tree", "tree": {
  "type":"PanelContainer", "name":"Dialog",
  "anchors_preset":"CENTER",
  "children":[{
    "type":"VBoxContainer",
    "children":[
      {"type":"Label", "properties":{"text":"Confirm?"}},
      {"type":"Button", "name":"OK", "properties":{"text":"OK"}}
    ]
  }]
}}""",
		"inputSchema": {
			"type": "object",
			"properties": {
				"action": {"type": "string", "enum": ["tree"]},
				"parent": {"type": "string"},
				"tree": {"type": "object"},
				"action_name": {"type": "string"}
			},
			"required": ["action", "tree"]
		}
	}]


func _run(tool_name: String, args: Dictionary, ctx) -> Dictionary:
	if tool_name != "tree":
		return _error("Unknown tool: %s" % tool_name)
	return _execute_tree(args, ctx)


func _execute_tree(args: Dictionary, ctx) -> Dictionary:
	var spec = args.get("tree", null)
	if not (spec is Dictionary):
		return _error("Missing or invalid 'tree' spec (must be Dictionary)")

	var scene_root := _get_edited_scene_root()
	if scene_root == null:
		return _error("No scene currently open in editor")

	# Resolve parent
	var parent_node: Node
	var parent_arg = args.get("parent", "")
	if parent_arg == "" or parent_arg == "/root":
		parent_node = scene_root
	else:
		parent_node = _find_node_by_path(parent_arg)
		if parent_node == null:
			return _error("Parent not found: %s" % parent_arg)

	# Pass 0 — validate spec recursively
	var errors: Array = []
	_validate_spec(spec, "tree", errors)
	if not errors.is_empty():
		return _error("Spec validation failed", null, errors)

	var action_name: String = str(args.get("action_name", "MCP: build %s" % spec.get("name", spec.get("type", "tree"))))
	var undo = _make_undo()
	var auto_save = _MCPAutoSave.singleton

	if auto_save:
		auto_save.suspend()

	# Pending signal connections — resolved after Pass 1
	var pending_signals: Array = []
	# All newly-created nodes for do_reference
	var created: Array = []

	var build_errors: Array = []
	var build_warnings: Array = []

	# All mutations are eager. UndoRedo registers a single root-level
	# remove_child for undo, and commit_action(false) skips re-execution.
	var root_node := _build_subtree(spec, parent_node, scene_root, pending_signals, created, build_errors, build_warnings, "tree")

	if root_node == null or not build_errors.is_empty():
		if root_node != null:
			root_node.free()
		if auto_save: auto_save.resume()
		# Free orphans we created
		for n in created:
			if is_instance_valid(n) and not n.is_inside_tree():
				n.free()
		return _error("Build failed", null, build_errors)

	# Pass 2 — connect signals (now that all nodes exist)
	for ps in pending_signals:
		_apply_signal(ps, scene_root, build_warnings)

	# Register single atomic undo: a remove_child of the root undoes the
	# entire subtree. add_do_reference keeps every created node alive in
	# the undo history so redo can re-attach them.
	var ok := undo.begin(action_name)
	if ok:
		undo.do_method(parent_node, "add_child", [root_node])
		undo.undo_method(parent_node, "remove_child", [root_node])
		undo.do_reference(root_node)
		for n in created:
			undo.do_property(n, "owner", scene_root)
		# commit_action(false) registers without re-running do_methods —
		# the eager pass already added everything to the tree.
		undo.commit_no_execute()

	if auto_save: auto_save.resume()
	_mark_mutated(ctx)

	# Select the new root node in the editor for visual feedback
	if Engine.is_editor_hint():
		EditorInterface.get_selection().clear()
		EditorInterface.get_selection().add_node(root_node)

	return _success({
		"root_path": _get_scene_path(root_node),
		"root_name": str(root_node.name),
		"root_type": root_node.get_class(),
		"node_count": created.size(),
		"warnings": build_warnings
	}, "Created %d node(s) under %s" % [created.size(), str(parent_node.get_path())])


# ============================================================================
# Pass 0 — recursive validation
# ============================================================================

func _validate_spec(spec, path_trace: String, errors: Array) -> void:
	if not (spec is Dictionary):
		errors.append("[%s] node spec must be Dictionary" % path_trace)
		return
	var type = spec.get("type", "")
	if not (type is String) or type == "":
		errors.append("[%s] missing 'type'" % path_trace)
		return
	if not ClassDB.can_instantiate(type) or not ClassDB.is_parent_class(type, "Node"):
		errors.append("[%s] class '%s' cannot be instantiated (abstract or unknown)" % [path_trace, type])

	var children = spec.get("children", [])
	if not children is Array:
		errors.append("[%s] children must be an array" % path_trace)
	else:
		for i in range(children.size()):
			_validate_spec(children[i], "%s/%s[%d]" % [path_trace, str(spec.get("name", type)), i], errors)


# ============================================================================
# Pass 1 — build subtree
# ============================================================================

func _build_subtree(spec: Dictionary, parent: Node, scene_root: Node,
		pending_signals: Array, created: Array, errors: Array, warnings: Array,
		path_trace: String) -> Node:

	var type: String = spec.type
	var node := ClassDB.instantiate(type) as Node
	if node == null:
		errors.append("[%s] failed to instantiate '%s'" % [path_trace, type])
		return null

	created.append(node)

	# Eagerly add to tree so subsequent property setters / special handlers
	# can run during build. ALL mutations are eager — UndoRedo registers
	# only the structural undo (remove_child) for the root via commit_action(false)
	# so a single Ctrl+Z reverses the whole tree without re-running add_child.
	parent.add_child(node)
	# Apply name AFTER add_child so Godot's sibling-dedupe yields readable
	# numeric suffixes (Label, Label2) instead of @Label@<id> internal names.
	if spec.has("name") and str(spec.name) != "":
		node.name = str(spec.name)
	else:
		node.name = type
	# owner makes the node serializable into the .tscn — must be the scene
	# root, not the immediate parent.
	node.owner = scene_root

	# Apply properties
	if spec.has("properties") and spec.properties is Dictionary:
		_apply_properties(node, spec.properties, warnings, path_trace)

	# Apply theme overrides
	if spec.has("theme_overrides") and spec.theme_overrides is Dictionary:
		_apply_theme_overrides(node, spec.theme_overrides, warnings, path_trace)

	# Apply anchors preset (Control nodes only)
	if spec.has("anchors_preset") and node is Control:
		_apply_anchors_preset(node, str(spec.anchors_preset), bool(spec.get("anchors_keep_offsets", false)))

	# Groups
	if spec.has("groups") and spec.groups is Array:
		for g in spec.groups:
			var gname := str(g)
			node.add_to_group(gname, true)

	# Meta
	if spec.has("meta") and spec.meta is Dictionary:
		for k in spec.meta:
			node.set_meta(k, spec.meta[k])

	# Script
	if spec.has("script"):
		_apply_script(node, spec.script, warnings, path_trace)

	# Special handlers (Tree/OptionButton/TabContainer/etc.)
	_apply_special(node, spec, warnings, path_trace)

	# Collect signals for Pass 2 (after whole tree exists)
	var signals = spec.get("signals", spec.get("signal_connections", []))
	if signals is Array:
		for s in signals:
			pending_signals.append({"source": node, "spec": s, "trace": path_trace})

	# Recurse children
	if spec.has("children") and spec.children is Array:
		for i in range(spec.children.size()):
			var child_spec = spec.children[i]
			if not (child_spec is Dictionary):
				warnings.append("[%s/children[%d]] not a Dictionary, skipped" % [path_trace, i])
				continue
			_build_subtree(child_spec, node, scene_root,
				pending_signals, created, errors, warnings,
				"%s/%s[%d]" % [path_trace, node.name, i])

	return node


# ============================================================================
# Helpers
# ============================================================================

func _apply_properties(node: Node, props: Dictionary, warnings: Array, trace: String) -> void:
	for prop_name in props:
		var name_str := str(prop_name)
		var raw_value = props[prop_name]
		# Use base_tools _deserialize_value for type conversion
		var current = node.get(name_str)
		var value = _deserialize_value(raw_value, current)
		if node is SubViewport and name_str == "size" and node.get_parent() is SubViewportContainer and node.get_parent().stretch:
			continue
		if name_str not in node:
			warnings.append("[%s] unknown property %s" % [trace, name_str])
			continue
		node.set(name_str, value)


func _apply_theme_overrides(node: Node, overrides: Dictionary, warnings: Array, trace: String) -> void:
	if not (node is Control):
		warnings.append("[%s] theme_overrides on non-Control node ignored" % trace)
		return
	const BUCKETS := {
		"colors": "theme_override_colors",
		"fonts": "theme_override_fonts",
		"font_sizes": "theme_override_font_sizes",
		"constants": "theme_override_constants",
		"styles": "theme_override_styles",
		"icons": "theme_override_icons"
	}
	for bucket in overrides:
		if not BUCKETS.has(bucket):
			warnings.append("[%s] unknown theme bucket '%s'" % [trace, bucket])
			continue
		var entries = overrides[bucket]
		if not (entries is Dictionary):
			continue
		var prefix: String = BUCKETS[bucket]
		for key in entries:
			var prop := "%s/%s" % [prefix, key]
			var raw = entries[key]
			var current = node.get(prop)
			var value = _deserialize_value(raw, current)
			# For style/font/icon string -> resource paths, resolve via load
			if value is String and value.begins_with("res://"):
				var res = load(value)
				if res != null:
					value = res
			if bucket == "colors": value = _deserialize_value(raw, Color.WHITE)
			node.set(prop, value)


func _apply_anchors_preset(node: Control, preset_name: String, keep_offsets: bool) -> void:
	if not ANCHOR_PRESET_MAP.has(preset_name):
		return
	var preset: int = ANCHOR_PRESET_MAP[preset_name]
	if keep_offsets:
		node.set_anchors_preset(preset, true)
	else:
		node.set_anchors_and_offsets_preset(preset)


func _apply_script(node: Node, script_spec, warnings: Array, trace: String) -> void:
	if not (script_spec is Dictionary):
		warnings.append("[%s] script must be Dictionary" % trace)
		return
	var path: String = ""
	if script_spec.has("path") and str(script_spec.path) != "":
		path = str(script_spec.path)
	elif script_spec.has("inline"):
		var save_as: String = str(script_spec.get("save_as", ""))
		path = InlineScriptWriter.write(str(script_spec.inline), save_as)
	if path == "":
		return
	var res = load(path)
	if not (res is GDScript):
		warnings.append("[%s] script path '%s' is not a GDScript" % [trace, path])
		return
	node.set_script(res)


func _apply_special(node: Node, spec: Dictionary, warnings: Array, trace: String) -> void:
	# Tree
	if node is Tree and spec.has("tree_columns"):
		var cols := int(spec.tree_columns)
		node.columns = cols
		if spec.has("tree_items") and spec.tree_items is Array:
			# Tree items aren't easy to do_method — we eagerly populate.
			for top_item in spec.tree_items:
				_build_tree_item(node, null, top_item)
		return

	# OptionButton / MenuButton / PopupMenu / ItemList
	if spec.has("add_items") and spec.add_items is Array:
		_apply_add_items(node.get_popup() if node is MenuButton else node, spec.add_items, warnings, trace)

	# TabContainer / TabBar
	if (node is TabContainer or node is TabBar) and spec.has("tab_titles") and spec.tab_titles is Array:
		# Apply titles AFTER children added — but children are added during recursion
		# above. Since recursion already happened by the time _apply_special is called?
		# No — _apply_special runs inside _build_subtree, BEFORE children recurse.
		# So titles are applied lazily via call_deferred to ensure tabs exist.
		var titles: Array = []
		for t in spec.tab_titles:
			titles.append(str(t))
		# Defer to next frame so children are present
		node.call_deferred("_mcp_apply_tab_titles", titles) if node.has_method("_mcp_apply_tab_titles") else _defer_tab_titles(node, titles)


func _apply_add_items(node: Node, items: Array, warnings: Array, trace: String) -> void:
	for item in items:
		if not (item is Dictionary):
			continue
		if item.get("separator", false) and node.has_method("add_separator"):
			node.add_separator(str(item.get("text", "")))
			continue
		var text: String = str(item.get("text", ""))
		var icon_path = item.get("icon", null)
		var icon_res = null
		if icon_path is String and icon_path != "" and ResourceLoader.exists(icon_path):
			icon_res = load(icon_path)
		var id_val = item.get("id", -1)

		# OptionButton / MenuButton / PopupMenu / ItemList all expose add_item / add_icon_item
		if icon_res != null and node.has_method("add_icon_item"):
			if id_val >= 0:
				node.add_icon_item(icon_res, text, id_val)
			else:
				node.add_icon_item(icon_res, text)
		elif node.has_method("add_item"):
			# ItemList add_item signature: add_item(text, icon=null, selectable=true)
			if node is ItemList:
				if icon_res != null:
					node.add_item(text, icon_res)
				else:
					node.add_item(text)
			else:
				if id_val >= 0:
					node.add_item(text, id_val)
				else:
					node.add_item(text)


func _defer_tab_titles(node: Node, titles: Array) -> void:
	# Use a one-shot SceneTreeTimer to apply after children exist.
	if not is_instance_valid(node) or node.get_tree() == null:
		# Apply immediately if no tree (best effort)
		_apply_tab_titles_now(node, titles)
		return
	var timer := node.get_tree().create_timer(0.05)
	timer.timeout.connect(func(): _apply_tab_titles_now(node, titles))


func _apply_tab_titles_now(node: Node, titles: Array) -> void:
	if not is_instance_valid(node):
		return
	for i in range(titles.size()):
		if i >= node.get_child_count() and node is TabContainer:
			break
		if node.has_method("set_tab_title"):
			var max_tabs = node.get_tab_count() if node.has_method("get_tab_count") else node.get_child_count()
			if i < max_tabs:
				node.set_tab_title(i, str(titles[i]))


func _build_tree_item(tree: Tree, parent_item, item_spec) -> void:
	if not (item_spec is Dictionary):
		return
	var ti = tree.create_item(parent_item)
	var texts = item_spec.get("text", [])
	if texts is Array:
		for c in range(texts.size()):
			ti.set_text(c, str(texts[c]))
	elif texts is String:
		ti.set_text(0, str(texts))
	if item_spec.get("collapsed", false):
		ti.collapsed = true
	if item_spec.has("children") and item_spec.children is Array:
		for child_item in item_spec.children:
			_build_tree_item(tree, ti, child_item)


# ============================================================================
# Pass 2 — signal connections (after entire tree built)
# ============================================================================

func _apply_signal(pending: Dictionary, scene_root: Node, warnings: Array) -> void:
	var source: Node = pending.source
	var s = pending.spec
	if not (s is Dictionary):
		return
	var sig_name: String = str(s.get("signal", ""))
	if sig_name == "":
		return
	var method: String = str(s.get("method", ""))
	if method == "":
		return

	# Resolve target
	var target: Node = null
	if s.has("target") and str(s.target) != "":
		target = _find_node_by_path(str(s.target))
	elif s.has("target_ref") and str(s.target_ref) != "":
		target = source.get_node_or_null(NodePath(str(s.target_ref)))
	else:
		target = source  # connect to self

	if target == null:
		warnings.append("[signal %s.%s] target not found" % [source.name, sig_name])
		return

	var binds: Array = s.get("binds", [])
	var callable := Callable(target, method)
	if binds is Array and not binds.is_empty():
		callable = callable.bindv(binds)

	# Flags
	var flags := CONNECT_PERSIST
	for f in s.get("flags", []):
		match str(f):
			"CONNECT_DEFERRED": flags |= CONNECT_DEFERRED
			"CONNECT_ONE_SHOT": flags |= CONNECT_ONE_SHOT
			"CONNECT_PERSIST":  flags |= CONNECT_PERSIST
			"CONNECT_REFERENCE_COUNTED": flags |= CONNECT_REFERENCE_COUNTED

	if not source.has_signal(sig_name):
		warnings.append("Unknown signal: " + sig_name)
		return
	if source.is_connected(sig_name, callable):
		return

	source.connect(sig_name, callable, flags)
