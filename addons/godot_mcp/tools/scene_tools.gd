@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## Scene management tools for Godot MCP
## Provides scene operations: get, open, save, create, close, hierarchy


func get_tools() -> Array[Dictionary]:
	return [
		{
			"name": "management",
			"description": """SCENE MANAGEMENT: Control the currently edited scene in Godot Editor.

ACTIONS:
- get_current: Get info about the currently open scene
- open: Open a scene file by path
- save: Save the current scene
- save_as: Save current scene to a new path
- create: Create a new scene with a root node
- close: Save and close the current scene
- reload: Reload the current scene from disk

WORKFLOW:
1. Use 'get_current' to understand what scene is open
2. Use 'open' to switch to a different scene
3. Make modifications using node_* tools
4. Use 'save' to persist changes

EXAMPLES:
- Get current scene: {"action": "get_current"}
- Open scene: {"action": "open", "path": "res://scenes/main.tscn"}
- Save scene: {"action": "save"}
- Create new 2D scene: {"action": "create", "root_type": "Node2D", "name": "Level1"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["get_current", "open", "save", "save_as", "create", "close", "reload"],
						"description": "The scene operation to perform"
					},
					"path": {
						"type": "string",
						"description": "Scene file path (for open, save_as)"
					},
					"root_type": {
						"type": "string",
						"description": "Root node type for new scene (for create)"
					},
					"name": {
						"type": "string",
						"description": "Scene name (for create)"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "hierarchy",
			"description": """SCENE HIERARCHY: Get the complete node tree structure of the current scene.

ACTIONS:
- get_tree: Get full scene tree with all nodes
- get_selected: Get currently selected nodes in editor
- select: Select nodes by path

OPTIONS:
- depth: Maximum depth to traverse (default: unlimited)
- include_internal: Include internal nodes (default: false)

EXAMPLES:
- Get full tree: {"action": "get_tree"}
- Get tree with depth limit: {"action": "get_tree", "depth": 3}
- Get selected nodes: {"action": "get_selected"}
- Select node: {"action": "select", "paths": ["/root/Player"]}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["get_tree", "get_selected", "select"],
						"description": "Hierarchy operation"
					},
					"depth": {
						"type": "integer",
						"description": "Maximum depth for tree traversal"
					},
					"include_internal": {
						"type": "boolean",
						"description": "Include internal nodes"
					},
					"paths": {
						"type": "array",
						"items": {"type": "string"},
						"description": "Node paths to select"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "capture",
			"description": """SCENE CAPTURE: Dump the entire scene tree as structured JSON.

The output is round-trippable with builder_tree — feed it back to recreate
the scene structure. Use only_changed=true (default) to omit default-valued
properties for a compact payload.

ACTIONS:
- capture: Dump tree starting from root_path, or render a PNG with mode=image and optional scenePath, width, height, background, save_to

OPTIONS:
- root_path:        Where to start (default: scene root)
- max_depth:        Limit recursion (-1 = unlimited)
- only_changed:     Skip default-valued properties (default true)
- include_signals:  Include signal connections (default true)
- include_groups:   Include group membership (default true)
- include_script:   Include attached script path (default true)
- property_filter:  Restrict to a list of property names (default: all editor props)

EXAMPLES:
- Full dump: {"action":"capture"}
- Compact:   {"action":"capture", "only_changed": true, "max_depth": 3}
- Just text: {"action":"capture", "property_filter": ["text","name","visible"]}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {"type": "string", "enum": ["capture"]},
					"root_path": {"type": "string"},
					"mode": {"type": "string", "enum": ["json", "image", "image_inproc"]},
					"scenePath": {"type": "string"},
					"width": {"type": "integer"}, "height": {"type": "integer"},
					"background": {}, "save_to": {"type": "string"},
					"max_depth": {"type": "integer"},
					"only_changed": {"type": "boolean"},
					"include_signals": {"type": "boolean"},
					"include_groups": {"type": "boolean"},
					"include_script": {"type": "boolean"},
					"property_filter": {"type": "array", "items": {"type": "string"}}
				},
				"required": ["action"]
			}
		},
		{
			"name": "run",
			"description": """SCENE EXECUTION: Run scenes for testing.

ACTIONS:
- play_main: Run the main scene (F5)
- play_current: Run the current scene (F6)
- play_custom: Run a specific scene
- restart: Restart the running scene, or play the current scene if stopped
- stop: Stop the running scene

EXAMPLES:
- Play main scene: {"action": "play_main"}
- Play current scene: {"action": "play_current"}
- Play specific scene: {"action": "play_custom", "path": "res://scenes/test.tscn"}
- Stop: {"action": "stop"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["play_main", "play_current", "play_custom", "stop", "restart"],
						"description": "Run action"
					},
					"path": {
						"type": "string",
						"description": "Scene path for play_custom"
					}
				},
				"required": ["action"]
			}
		}
	]


func execute(tool_name: String, args: Dictionary) -> Dictionary:
	match tool_name:
		"management":
			return _execute_management(args)
		"hierarchy":
			return _execute_hierarchy(args)
		"capture":
			return _execute_capture(args)
		"run":
			return _execute_run(args)
		_:
			return _error("Unknown tool: %s" % tool_name)


func _execute_management(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"get_current":
			return _get_current_scene()
		"open":
			return _open_scene(args.get("path", ""))
		"save":
			return _save_scene()
		"save_as":
			return _save_scene_as(args.get("path", ""))
		"create":
			return _create_scene(args.get("root_type", "Node"), args.get("name", "NewScene"), args.get("path", ""))
		"close":
			return _close_scene()
		"reload":
			return _reload_scene()
		_:
			return _error("Unknown action: %s" % action)


func _execute_hierarchy(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"get_tree":
			return _get_scene_tree(args.get("depth", -1), args.get("include_internal", false))
		"get_selected":
			return _get_selected_nodes()
		"select":
			return _select_nodes(args.get("paths", []))
		_:
			return _error("Unknown action: %s" % action)


func _execute_run(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	match action:
		"play_main":
			EditorInterface.play_main_scene()
			return _success(null, "Playing main scene")
		"restart":
			if not EditorInterface.is_playing_scene():
				EditorInterface.play_current_scene()
				return _success(null, "Playing current scene")
			var playing := str(EditorInterface.get_playing_scene())
			EditorInterface.stop_playing_scene()
			# Let the editor finish tearing down the old game first.
			if playing.is_empty():
				EditorInterface.play_current_scene.call_deferred()
			else:
				EditorInterface.play_custom_scene.call_deferred(playing)
			return _success({"restarted": true, "scene": playing}, "Restarting scene")
		"play_current":
			EditorInterface.play_current_scene()
			return _success(null, "Playing current scene")
		"play_custom":
			var path = args.get("path", "")
			if path.is_empty():
				return _error("Path required for play_custom")
			EditorInterface.play_custom_scene(path)
			return _success(null, "Playing scene: %s" % path)
		"stop":
			EditorInterface.stop_playing_scene()
			return _success(null, "Stopped playing scene")
		_:
			return _error("Unknown action: %s" % action)


func _get_current_scene() -> Dictionary:
	var root = _get_edited_scene_root()
	if not root:
		return _success({
			"open": false,
			"message": "No scene currently open"
		})

	var scene_path = str(root.scene_file_path)

	return _success({
		"open": true,
		"path": scene_path,
		"name": str(root.name),
		"root_type": str(root.get_class()),
		"node_count": _count_nodes(root)
	})


func _count_nodes(node: Node) -> int:
	var count = 1
	for child in node.get_children():
		count += _count_nodes(child)
	return count


func _open_scene(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	if not path.begins_with("res://"):
		path = "res://" + path

	if not FileAccess.file_exists(path):
		return _error("Scene file not found: %s" % path)

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	if _MCPAutoSave.singleton: _MCPAutoSave.singleton.flush()
	EditorInterface.open_scene_from_path(path)
	return _success({"path": path}, "Scene opened: %s" % path)


func _save_scene() -> Dictionary:
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	var root = _get_edited_scene_root()
	if not root:
		return _error("No scene to save")

	var error = _MCPAutoSave.save_scene(root)
	if error != OK:
		return _error("Failed to save scene: %s" % error_string(error))

	# Cancel any pending debounced auto-save — this explicit save covers it.
	if _MCPAutoSave.singleton:
		_MCPAutoSave.singleton.mark_saved()
	return _success({"path": root.scene_file_path}, "Scene saved")


func _save_scene_as(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	if not path.begins_with("res://"):
		path = "res://" + path

	if not path.ends_with(".tscn"):
		path += ".tscn"

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	var root = _get_edited_scene_root()
	if not root:
		return _error("No scene to save")

	# Suspend auto-save so a debounced save_scene() on the OLD path can't
	# fire mid-pack and pollute the original file.
	if _MCPAutoSave.singleton:
		_MCPAutoSave.singleton.suspend()

	var packed_scene = PackedScene.new()
	packed_scene.pack(root)
	var error = ResourceSaver.save(packed_scene, path)

	if _MCPAutoSave.singleton:
		_MCPAutoSave.singleton.mark_saved()
		_MCPAutoSave.singleton.resume()

	if error != OK:
		return _error("Failed to save scene: %s" % error_string(error))

	# Notify editor's filesystem and update the scene's stored path so
	# future save() writes to the new location, not the old one.
	if EditorInterface.get_resource_filesystem():
		EditorInterface.get_resource_filesystem().update_file(path)
	root.scene_file_path = path

	return _success({"path": path}, "Scene saved as: %s" % path)


func _create_scene(root_type: String, scene_name: String, path: String) -> Dictionary:
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	if root_type.is_empty(): root_type = "Node"
	if not ClassDB.can_instantiate(root_type) or not ClassDB.is_parent_class(root_type, "Node"):
		return _error("Invalid scene root type: %s" % root_type)
	var root: Node = ClassDB.instantiate(root_type)
	root.name = scene_name

	# Create a packed scene and save it. We deliberately DO NOT auto-open the
	# new scene here — open_scene_from_path is asynchronous and the next MCP
	# tool call could fire before the editor has switched, causing mutator
	# tools to operate on the wrong scene_root (and saving children with
	# the wrong owner so PackedScene.pack later excludes them).
	# Caller should call scene_management.open with the returned path in a
	# separate request before mutating the new scene.
	var packed_scene = PackedScene.new()
	packed_scene.pack(root)

	var temp_path = path if path != "" else "res://%s.tscn" % scene_name.validate_filename().to_lower().replace(" ", "_")
	if not temp_path.begins_with("res://"):
		temp_path = "res://" + temp_path
	if not temp_path.ends_with(".tscn"): temp_path += ".tscn"
	DirAccess.make_dir_recursive_absolute(temp_path.get_base_dir())

	var error = ResourceSaver.save(packed_scene, temp_path)
	if error != OK:
		root.queue_free()
		return _error("Failed to create scene: %s" % error_string(error))

	root.queue_free()

	# Notify editor's filesystem so the new file appears in the docks.
	if EditorInterface.get_resource_filesystem():
		EditorInterface.get_resource_filesystem().update_file(temp_path)

	return _success({
		"path": temp_path,
		"root_type": root_type,
		"name": scene_name,
		"opened": false
	}, "Scene file created at %s. Call scene_management.open to switch the editor to it before mutating." % temp_path)


func _close_scene() -> Dictionary:
	var root := _get_edited_scene_root()
	if not root or root.scene_file_path.is_empty(): return _error("Save the scene to a file before closing")
	var path := root.scene_file_path
	var saved := _save_scene()
	if not saved.success: return saved
	var error := EditorInterface.close_scene()
	if error != OK: return _error(error_string(error))
	return _success({"path": path}, "Scene saved and closed")


func _reload_scene() -> Dictionary:
	var root = _get_edited_scene_root()
	if not root:
		return _error("No scene to reload")

	var path = root.scene_file_path
	if path.is_empty():
		return _error("Scene has not been saved yet")

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	EditorInterface.reload_scene_from_path(path)
	return _success({"path": path}, "Scene reloaded: %s" % path)


func _get_scene_tree(max_depth: int, include_internal: bool) -> Dictionary:
	var root = _get_edited_scene_root()
	if not root:
		return _error("No scene open")

	var tree = _build_tree_recursive(root, 0, max_depth, include_internal)
	return _success({
		"root": tree,
		"scene_path": root.scene_file_path
	})


func _build_tree_recursive(node: Node, current_depth: int, max_depth: int, include_internal: bool) -> Dictionary:
	var result = _node_to_dict(node, false)

	# Check depth limit
	if max_depth >= 0 and current_depth >= max_depth:
		result["children_truncated"] = node.get_child_count() > 0
		return result

	var children: Array[Dictionary] = []
	for i in node.get_child_count(include_internal):
		var child = node.get_child(i, include_internal)
		children.append(_build_tree_recursive(child, current_depth + 1, max_depth, include_internal))

	if not children.is_empty():
		result["children"] = children

	return result


func _get_selected_nodes() -> Dictionary:
	var selection = _get_selection()
	if not selection:
		return _error("Selection not available")

	var selected = selection.get_selected_nodes()
	var nodes: Array[Dictionary] = []

	for node in selected:
		nodes.append(_node_to_dict(node, false))

	return _success({
		"count": nodes.size(),
		"nodes": nodes
	})


func _select_nodes(paths: Array) -> Dictionary:
	var selection = _get_selection()
	if not selection:
		return _error("Selection not available")

	selection.clear()

	var selected_count = 0
	var errors: Array[String] = []

	for path in paths:
		var node = _find_node_by_path(path)
		if node:
			selection.add_node(node)
			selected_count += 1
		else:
			errors.append("Node not found: %s" % path)

	var result = {
		"selected": selected_count,
		"requested": paths.size()
	}

	if not errors.is_empty():
		result["errors"] = errors

	return _success(result, "Selected %d nodes" % selected_count)


# ============================================================================
# scene_capture — dump tree as round-trippable JSON
# ============================================================================

# Properties that are tree-context-dependent and always included even when
# only_changed=true (their "default" comes from parent layout, etc.).
const _CAPTURE_FORCE_INCLUDE := [
	"position", "global_position", "size", "rotation", "scale",
	"transform", "global_transform"
]

# A small per-call cache so we instantiate one transient per class to read defaults.
var _default_node_cache: Dictionary = {}


func _execute_capture(args: Dictionary) -> Dictionary:
	var root: Node
	var root_path: String = str(args.get("root_path", ""))
	if root_path == "" or root_path == "/" or root_path == "/root":
		root = _get_edited_scene_root()
	else:
		root = _find_node_by_path(root_path)
	if root == null:
		return _error("Capture root not found: %s" % root_path)

	var max_depth: int = int(args.get("max_depth", -1))
	var only_changed: bool = bool(args.get("only_changed", true))
	var include_signals: bool = bool(args.get("include_signals", true))
	var include_groups: bool = bool(args.get("include_groups", true))
	var include_script: bool = bool(args.get("include_script", true))
	var property_filter = args.get("property_filter", null)

	_default_node_cache.clear()
	var node_count := [0]   # box int for closure-style mutation
	var tree := _capture_node(root, 0, max_depth, {
		"only_changed": only_changed,
		"include_signals": include_signals,
		"include_groups": include_groups,
		"include_script": include_script,
		"property_filter": property_filter
	}, node_count)
	# Free transient default instances
	for class_name_key in _default_node_cache:
		var inst = _default_node_cache[class_name_key]
		if is_instance_valid(inst):
			inst.free()
	_default_node_cache.clear()

	return _success({
		"root_path": _get_scene_path(root),
		"node_count": node_count[0],
		"tree": tree
	}, "Captured %d nodes" % node_count[0])


func _capture_node(node: Node, depth: int, max_depth: int, opts: Dictionary, count_box: Array) -> Dictionary:
	count_box[0] += 1
	var cls: String = node.get_class()
	var entry := {
		"name": str(node.name),
		"type": cls,
		"path": _get_scene_path(node)
	}

	# Attached script
	if opts.include_script:
		var script := node.get_script()
		if script != null and script.resource_path != "":
			entry["script"] = {"path": str(script.resource_path)}

	# Groups (skip internal __ groups)
	if opts.include_groups:
		var groups: Array = []
		for g in node.get_groups():
			var s = str(g)
			if not s.begins_with("__"):
				groups.append(s)
		if not groups.is_empty():
			entry["groups"] = groups

	# Properties — only "changed from default" by default
	var props := _capture_properties(node, opts.only_changed, opts.property_filter)
	if not props.is_empty():
		entry["properties"] = props

	# Signal connections (only those connecting to nodes/scripts in this scene)
	if opts.include_signals:
		var sigs := _capture_signal_connections(node)
		if not sigs.is_empty():
			entry["signal_connections"] = sigs

	# Children — include all owned nodes; skip Godot-internal "@" prefix
	# nodes that have no owner (those are editor/engine internals like
	# @CanvasItemEditor, @SubViewport, etc.).
	var children: Array = []
	if max_depth < 0 or depth < max_depth:
		var scene_root := _get_edited_scene_root()
		for child in node.get_children():
			if str(child.name).begins_with("@") and child.owner == null:
				continue
			children.append(_capture_node(child, depth + 1, max_depth, opts, count_box))

	entry["child_count"] = node.get_child_count()
	if not children.is_empty():
		entry["children"] = children
	return entry


func _capture_properties(node: Node, only_changed: bool, property_filter) -> Dictionary:
	var out := {}
	var filter_set := {}
	if property_filter is Array and not property_filter.is_empty():
		for f in property_filter:
			filter_set[str(f)] = true

	for prop in node.get_property_list():
		var name: String = str(prop.name)
		var usage: int = int(prop.usage)
		# Editor-visible only, skip groups/categories/internal
		if not (usage & PROPERTY_USAGE_EDITOR):
			continue
		if usage & PROPERTY_USAGE_GROUP or usage & PROPERTY_USAGE_CATEGORY \
		   or usage & PROPERTY_USAGE_SUBGROUP:
			continue
		if usage & PROPERTY_USAGE_INTERNAL:
			continue

		if not filter_set.is_empty() and not filter_set.has(name):
			continue

		var value = node.get(name)
		if only_changed and not _CAPTURE_FORCE_INCLUDE.has(name):
			if _is_default_value(node, name, value):
				continue

		out[name] = _serialize_value(value)
	return out


## Determine whether a node's property currently equals its default.
## First try property_get_revert (Godot 4 native); fall back to comparing with
## a transient instance of the same class.
func _is_default_value(node: Node, prop_name: String, current) -> bool:
	# property_get_revert returns the editor's "revert to default" value
	if node.property_can_revert(prop_name):
		var revert_val = node.property_get_revert(prop_name)
		return _values_equal(current, revert_val)

	# Fallback: compare against a fresh instance
	var cls := node.get_class()
	if not _default_node_cache.has(cls):
		if not ClassDB.can_instantiate(cls):
			return false
		_default_node_cache[cls] = ClassDB.instantiate(cls)
	var transient: Object = _default_node_cache[cls]
	if transient == null:
		return false
	return _values_equal(current, transient.get(prop_name))


func _values_equal(a, b) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is float and b is float:
		return is_equal_approx(a, b)
	if a is Vector2 and b is Vector2:
		return a.is_equal_approx(b)
	if a is Vector3 and b is Vector3:
		return a.is_equal_approx(b)
	if a is Color and b is Color:
		return a.is_equal_approx(b)
	if a is Rect2 and b is Rect2:
		return a.position.is_equal_approx(b.position) and a.size.is_equal_approx(b.size)
	return a == b


func _capture_signal_connections(node: Node) -> Array:
	var out: Array = []
	for sig in node.get_signal_list():
		var sig_name = str(sig.name)
		var conns: Array = node.get_signal_connection_list(sig_name)
		for c in conns:
			# Only persistent, scene-internal connections
			var flags: int = int(c.get("flags", 0))
			if not (flags & CONNECT_PERSIST):
				continue
			var callable: Callable = c.get("callable", Callable())
			var target = callable.get_object()
			if target == null or not (target is Node):
				continue
			out.append({
				"signal": sig_name,
				"target": _get_scene_path(target),
				"method": str(callable.get_method())
			})
	return out


## A separate renderer keeps game scripts and temporary viewports out of the editor.
func execute_async(_key: String, args: Dictionary) -> Dictionary:
	var path := str(args.get("scenePath", ""))
	if path == "" and _get_edited_scene_root(): path = _get_edited_scene_root().scene_file_path
	if not path.begins_with("res://"): path = "res://" + path
	if args.mode == "image" and not FileAccess.file_exists(path): return _error("Save the scene first or specify scenePath")
	var w := clampi(args.get("width", ProjectSettings.get_setting("display/window/size/viewport_width", 1152)), 1, 8192)
	var h := clampi(args.get("height", ProjectSettings.get_setting("display/window/size/viewport_height", 648)), 1, 8192)
	var out := ProjectSettings.globalize_path("user://mcp_render_%d.png" % Time.get_ticks_usec())
	var cli := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--script",
		"res://addons/godot_mcp/runtime/cli_screenshot.gd", "--", path, out, str(w), str(h)])
	var bg = args.get("background", [])
	var transparent := true
	if bg is Array and bg.size() >= 3:
		var alpha := float(bg[3]) if bg.size() >= 4 else 1.0
		transparent = alpha <= 0
		cli.append_array([str(bg[0]), str(bg[1]), str(bg[2]), str(alpha)])
	if args.mode == "image_inproc":
		return await _capture_viewport(args, w, h, transparent)
	var pid := OS.create_process(OS.get_executable_path(), cli)
	if pid <= 0: return _error("Failed to start the renderer")
	var deadline := Time.get_ticks_msec() + 30000
	while OS.is_process_running(pid) and Time.get_ticks_msec() < deadline:
		await Engine.get_main_loop().process_frame
	if OS.is_process_running(pid): OS.kill(pid)
	if not FileAccess.file_exists(out): return _error("Rendering failed. A graphical display is required.")
	var png := FileAccess.get_file_as_bytes(out)
	DirAccess.remove_absolute(out)
	var image := Image.new()
	if image.load_png_from_buffer(png) != OK or image.get_used_rect().has_area() == false:
		return _error("Renderer returned an empty frame")
	return _png_result(image, png, path, transparent, args)


func _capture_viewport(args: Dictionary, w: int, h: int, transparent: bool) -> Dictionary:
	if DisplayServer.get_name() == "headless": return _error("An editor renderer is required")
	var path := str(args.get("scenePath", ""))
	var scene: Node
	if path.is_empty():
		var edited := _get_edited_scene_root()
		if not edited: return _error("No open scene")
		scene = edited.duplicate()
		path = edited.scene_file_path
	else:
		if not path.begins_with("res://"): path = "res://" + path
		var packed := load(path) as PackedScene
		if not packed: return _error("Cannot open scene")
		scene = packed.instantiate()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(w, h)
	viewport.transparent_bg = transparent
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	EditorInterface.get_base_control().add_child(viewport)
	if not transparent:
		var bg := ColorRect.new()
		var rgba: Array = args.background
		bg.color = Color(rgba[0], rgba[1], rgba[2], rgba[3] if rgba.size() > 3 else 1.0)
		bg.size = Vector2(w, h)
		viewport.add_child(bg)
	viewport.add_child(scene)
	# A hidden editor may stop emitting frame_post_draw. Advance layout on
	# process frames and explicitly render the offscreen target when needed.
	for i in 3:
		var frame := Engine.get_frames_drawn()
		await Engine.get_main_loop().process_frame
		if Engine.get_frames_drawn() == frame:
			RenderingServer.force_draw(false)
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if not image or image.is_empty(): return _error("No frame returned")
	return _png_result(image, image.save_png_to_buffer(), path, transparent, args)


func _png_result(image: Image, png: PackedByteArray, path: String, transparent: bool, args: Dictionary) -> Dictionary:
	var encoded := Marshalls.raw_to_base64(png)
	var data := {"success": true, "width": image.get_width(), "height": image.get_height(), "path": path,
		"pngBase64": encoded, "png_size": png.size(), "via": "inproc" if args.mode == "image_inproc" else "subprocess",
		"transparent": transparent, "looks_blank": not image.get_used_rect().has_area()}
	if args.mode == "image_inproc": data.frames_drawn = 3
	var save_to := str(args.get("save_to", ""))
	if save_to != "":
		if not save_to.is_absolute_path(): save_to = "res://" + save_to
		if not save_to.begins_with("res://") or save_to.get_extension().to_lower() != "png": return _error("Expected a .png destination")
		DirAccess.make_dir_recursive_absolute(save_to.get_base_dir())
		if image.save_png(save_to) != OK: return _error("Cannot write PNG")
		data.saved_to = save_to
	return _success(data)
