@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## Editor control tools for Godot MCP
## Provides editor UI, theme, and preferences management


func get_tools() -> Array[Dictionary]:
	return [
		{
			"name": "screenshot",
			"description": """EDITOR SCREENSHOT: Capture a PNG of the editor viewport (the rendered scene view) or the whole editor window.

ACTIONS:
- capture: Take a screenshot; by default it is saved to disk AND returned inline as an image

VIEWS:
- auto (default): picks 2d or 3d based on the edited scene root type
- 2d: the 2D editor viewport (scene content as rendered in the 2D view)
- 3d: a 3D editor viewport (viewport_index 0-3 selects a split view)
- window: the entire editor window including docks and panels

NOTES:
- The target view should be visible (switch first via editor_status {"action":"set_main_screen","screen":"2D"}) — a hidden viewport may return a stale frame.
- Saved under res://_mcp_generated/screenshots/ by default (excluded from import using .gdignore).

EXAMPLES:
- Screenshot current view: {"action": "capture"}
- 3D viewport at native resolution: {"action": "capture", "view": "3d", "max_width": 0}
- Whole editor window to a custom path: {"action": "capture", "view": "window", "save_path": "res://_mcp_generated/shots/ui.png"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["capture"],
						"description": "Screenshot action"
					},
					"view": {
						"type": "string",
						"enum": ["auto", "2d", "3d", "window"],
						"description": "What to capture (default auto)"
					},
					"viewport_index": {
						"type": "integer",
						"description": "3D viewport index 0-3 for split views (default 0)"
					},
					"max_width": {
						"type": "integer",
						"description": "Downscale to this width to limit payload size, default 1600. 0 keeps native resolution."
					},
					"save_path": {
						"type": "string",
						"description": "Output PNG path (res:// or absolute). Default res://_mcp_generated/screenshots/screenshot-<timestamp>.png"
					},
					"inline_image": {
						"type": "boolean",
						"description": "Also return the PNG inline as an MCP image block (default true)"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "status",
			"description": """EDITOR STATUS: Get information about the current editor state.

ACTIONS:
- get_info: Get editor version and status info
- get_main_screen: Get currently active main screen (2D, 3D, Script, AssetLib)
- set_main_screen: Switch to a different main screen
- get_distraction_free: Get distraction-free mode status
- set_distraction_free: Toggle distraction-free mode

EXAMPLES:
- Get editor info: {"action": "get_info"}
- Get main screen: {"action": "get_main_screen"}
- Switch to 3D: {"action": "set_main_screen", "screen": "3D"}
- Toggle distraction-free: {"action": "set_distraction_free", "enabled": true}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["get_info", "get_main_screen", "set_main_screen", "get_distraction_free", "set_distraction_free"],
						"description": "Status action"
					},
					"screen": {
						"type": "string",
						"enum": ["2D", "3D", "Script", "AssetLib"],
						"description": "Main screen to switch to"
					},
					"enabled": {
						"type": "boolean",
						"description": "Enable/disable distraction-free mode"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "settings",
			"description": """EDITOR SETTINGS: Access and modify editor preferences.

ACTIONS:
- get: Get an editor setting
- set: Set an editor setting
- list_category: List settings in a category
- reset: Reset setting to default

COMMON SETTINGS:
- interface/theme/color_preset: Editor theme
- interface/editor/fonts/main_font_size: Font size
- text_editor/theme/highlighting/background_color: Script editor background
- filesystem/file_dialog/show_hidden_files: Show hidden files

EXAMPLES:
- Get font size: {"action": "get", "setting": "interface/editor/fonts/main_font_size"}
- Set font size: {"action": "set", "setting": "interface/editor/fonts/main_font_size", "value": 16}
- List interface settings: {"action": "list_category", "category": "interface"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["get", "set", "list_category", "reset"],
						"description": "Settings action"
					},
					"setting": {
						"type": "string",
						"description": "Setting path"
					},
					"value": {
						"description": "New value for setting"
					},
					"category": {
						"type": "string",
						"description": "Category to list"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "undo_redo",
			"description": """UNDO/REDO: Access the editor's undo/redo system with action tracking.

ACTIONS:
- get_history: Get current undo/redo state
- clear: Clear the current scene history
- undo: Perform undo
- redo: Perform redo
- create_action: Start a new tracked action
- commit_action: Commit current action
- add_do_property: Add property change for do
- add_undo_property: Add property change for undo
- add_do_method: Add method call for do
- add_undo_method: Add method call for undo
- merge_mode: Get/set merge mode for actions

CONTEXTS:
- local: Scene-specific history (default)
- global: Editor-wide history

EXAMPLES:
- Get history: {"action": "get_history"}
- Create action: {"action": "create_action", "name": "Move Node", "context": "local"}
- Add do property: {"action": "add_do_property", "path": "/root/Player", "property": "position", "value": {"x": 100, "y": 200}}
- Commit: {"action": "commit_action"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["get_history", "undo", "redo", "create_action", "commit_action", "add_do_property", "add_undo_property", "add_do_method", "add_undo_method", "merge_mode", "clear"],
						"description": "Undo/redo action"
					},
					"name": {
						"type": "string",
						"description": "Action name for create_action"
					},
					"context": {
						"type": "string",
						"enum": ["local", "global"],
						"description": "Undo/redo context"
					},
					"path": {
						"type": "string",
						"description": "Node path for property/method"
					},
					"property": {
						"type": "string",
						"description": "Property name"
					},
					"value": {
						"description": "Property value"
					},
					"method": {
						"type": "string",
						"description": "Method name"
					},
					"args": {
						"type": "array",
						"items": {},
						"description": "Method arguments"
					},
					"merge_mode": {
						"type": "string",
						"enum": ["disable", "ends", "all"],
						"description": "Merge mode for actions"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "notification",
			"description": """NOTIFICATIONS: Show notifications in the editor.

ACTIONS:
- toast: Show a toast notification
- popup: Show a popup dialog
- confirm: Show a confirmation dialog (non-blocking, returns immediately)

SEVERITY:
- info: Informational (blue)
- warning: Warning (yellow)
- error: Error (red)

EXAMPLES:
- Show toast: {"action": "toast", "message": "Build complete!", "severity": "info"}
- Show popup: {"action": "popup", "title": "Alert", "message": "Something happened"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["toast", "popup", "confirm"],
						"description": "Notification action"
					},
					"message": {
						"type": "string",
						"description": "Notification message"
					},
					"title": {
						"type": "string",
						"description": "Dialog title"
					},
					"severity": {
						"type": "string",
						"enum": ["info", "warning", "error"],
						"description": "Notification severity"
					}
				},
				"required": ["action", "message"]
			}
		},
		{
			"name": "inspector",
			"description": """INSPECTOR CONTROL: Control the editor inspector panel.

ACTIONS:
- edit_object: Edit a specific node/resource in inspector
- get_edited: Get currently edited object info
- refresh: Refresh the inspector
- get_selected_property: Get the currently selected property path
- inspect_resource: Inspect a resource file

EXAMPLES:
- Edit node: {"action": "edit_object", "path": "/root/Player"}
- Get edited: {"action": "get_edited"}
- Refresh: {"action": "refresh"}
- Inspect resource: {"action": "inspect_resource", "resource_path": "res://materials/metal.tres"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["edit_object", "get_edited", "refresh", "get_selected_property", "inspect_resource"],
						"description": "Inspector action"
					},
					"path": {
						"type": "string",
						"description": "Node path to edit"
					},
					"resource_path": {
						"type": "string",
						"description": "Resource path to inspect"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "filesystem",
			"description": """FILESYSTEM DOCK: Control the FileSystem dock.

ACTIONS:
- select_file: Select a file in the FileSystem dock
- get_selected: Get currently selected paths
- get_current_path: Get current directory path
- scan: Trigger filesystem scan
- reimport: Reimport specific files

EXAMPLES:
- Select file: {"action": "select_file", "path": "res://scenes/main.tscn"}
- Get selected: {"action": "get_selected"}
- Scan filesystem: {"action": "scan"}
- Reimport: {"action": "reimport", "paths": ["res://sprites/player.png"]}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["select_file", "get_selected", "get_current_path", "scan", "reimport"],
						"description": "Filesystem action"
					},
					"path": {
						"type": "string",
						"description": "File path to select"
					},
					"paths": {
						"type": "array",
						"items": {"type": "string"},
						"description": "File paths to reimport"
					}
				},
				"required": ["action"]
			}
		},
		{
			"name": "plugin",
			"description": """PLUGIN MANAGEMENT: Enable/disable editor plugins.

ACTIONS:
- list: List all available plugins
- is_enabled: Check if a plugin is enabled
- enable: Enable a plugin
- disable: Disable a plugin

EXAMPLES:
- List plugins: {"action": "list"}
- Check status: {"action": "is_enabled", "plugin": "my_plugin"}
- Enable plugin: {"action": "enable", "plugin": "my_plugin"}
- Disable plugin: {"action": "disable", "plugin": "my_plugin"}""",
			"inputSchema": {
				"type": "object",
				"properties": {
					"action": {
						"type": "string",
						"enum": ["list", "is_enabled", "enable", "disable"],
						"description": "Plugin action"
					},
					"plugin": {
						"type": "string",
						"description": "Plugin name (folder name in addons/)"
					}
				},
				"required": ["action"]
			}
		}
	]


func execute(tool_name: String, args: Dictionary) -> Dictionary:
	match tool_name:
		"screenshot": return _execute_screenshot(args)
		"status":
			return _execute_status(args)
		"settings":
			return _execute_settings(args)
		"undo_redo":
			return _execute_undo_redo(args)
		"notification":
			return _execute_notification(args)
		"inspector":
			return _execute_inspector(args)
		"filesystem":
			return _execute_filesystem(args)
		"plugin":
			return _execute_plugin(args)
		_:
			return _error("Unknown tool: %s" % tool_name)


# ==================== STATUS ====================

func _execute_status(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"get_info":
			return _get_editor_info()
		"get_main_screen":
			return _get_main_screen()
		"set_main_screen":
			return _set_main_screen(args.get("screen", ""))
		"get_distraction_free":
			return _get_distraction_free()
		"set_distraction_free":
			return _set_distraction_free(args.get("enabled", false))
		_:
			return _error("Unknown action: %s" % action)


func _get_editor_info() -> Dictionary:
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	var version_info = Engine.get_version_info()

	return _success({
		"godot_version": "%d.%d.%d" % [int(version_info.get("major", 0)), int(version_info.get("minor", 0)), int(version_info.get("patch", 0))],
		"version_string": str(version_info.get("string", "")),
		"is_debug": OS.is_debug_build(),
		"os": str(OS.get_name()),
		"editor_scale": float(EditorInterface.get_editor_scale())
	})


func _get_main_screen() -> Dictionary:
	var available := ["2D", "3D", "Script", "AssetLib"]
	if EditorInterface.has_method("get_dock_by_name"):
		# In 4.8 the legacy container no longer holds the built-in screens.
		# Find the main tabs via a docked screen, ignoring floating windows.
		for title: String in ["2D", "3D", "Script", "Game", "Asset Store"]:
			var dock := EditorInterface.call("get_dock_by_name", title) as Control
			if not dock: continue
			var tabs := dock.get_parent() as TabContainer
			if not tabs or not tabs.is_class("EditorMainScreen"): continue
			var active := tabs.get_current_tab_control()
			if not active: break
			var current := str(active.get("title")) if "title" in active else ""
			if current.is_empty(): current = str(active.name)
			if current == "Asset Store": current = "AssetLib"
			return _success({"screen": current, "available": available})
		return _error("No visible editor screen")

	var main := EditorInterface.get_editor_main_screen()
	for panel in main.get_children():
		if not panel is Control or not panel.visible: continue
		var screen := str(panel.name)
		match panel.get_class():
			"CanvasItemEditor": screen = "2D"
			"Node3DEditor": screen = "3D"
			"EditorAssetLibrary": screen = "AssetLib"
			"WindowWrapper":
				if panel.is_ancestor_of(EditorInterface.get_script_editor()): screen = "Script"
				elif panel.find_children("*", "GameView", true, false).size(): screen = "Game"
		return _success({"screen": screen, "available": available})
	return _error("No visible editor screen")


func _set_main_screen(screen: String) -> Dictionary:
	if screen.is_empty():
		return _error("Screen is required")

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	# The AssetLib tab was renamed in 4.7, before the dock API arrived in 4.8.
	var target := screen
	if screen == "AssetLib" and Engine.get_version_info().hex >= 0x040700:
		target = "Asset Store"
	EditorInterface.set_main_screen_editor(target)

	return _success({"screen": screen}, "Switched to %s editor" % screen)


func _get_distraction_free() -> Dictionary:
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	return _success({
		"enabled": EditorInterface.is_distraction_free_mode_enabled()
	})


func _set_distraction_free(enabled: bool) -> Dictionary:
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	EditorInterface.set_distraction_free_mode(enabled)

	return _success({"enabled": enabled}, "Distraction-free mode %s" % ("enabled" if enabled else "disabled"))


# ==================== SETTINGS ====================

# 4.7 moved settings into subcategories. Writing to a missing key silently
# creates an unused preference. Also accept the font_size key from older MCP examples.
const EDITOR_SETTING_PATHS := [
	["interface/editor/fonts/main_font_size", "interface/editor/main_font_size", "interface/editor/font_size"],
	["interface/editor/fonts/code_font_size", "interface/editor/code_font_size"],
	["interface/editor/localization/editor_language", "interface/editor/editor_language"],
	["interface/theme/color_preset", "interface/theme/preset"],
]


func _editor_setting_path(settings: EditorSettings, key: String) -> String:
	for paths in EDITOR_SETTING_PATHS:
		if key not in paths: continue
		for path in paths:
			if settings.has_setting(path):
				return path
	return key


func _execute_settings(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"get":
			return _get_editor_setting(args.get("setting", ""))
		"set":
			return _set_editor_setting(args.get("setting", ""), args.get("value"))
		"list_category":
			return _list_editor_category(args.get("category", ""))
		"reset":
			return _reset_editor_setting(args.get("setting", ""))
		_:
			return _error("Unknown action: %s" % action)


func _get_editor_setting(setting: String) -> Dictionary:
	if setting.is_empty():
		return _error("Setting path is required")

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	var editor_settings = EditorInterface.get_editor_settings()
	if not editor_settings:
		return _error("Editor settings not available")

	setting = _editor_setting_path(editor_settings, setting)
	if not editor_settings.has_setting(setting):
		return _error("Setting not found: %s" % setting)

	return _success({
		"setting": setting,
		"value": editor_settings.get_setting(setting)
	})


func _set_editor_setting(setting: String, value) -> Dictionary:
	if setting.is_empty():
		return _error("Setting path is required")

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	var editor_settings = EditorInterface.get_editor_settings()
	if not editor_settings:
		return _error("Editor settings not available")

	setting = _editor_setting_path(editor_settings, setting)
	value = _write_setting(editor_settings, setting, value)

	return _success({
		"setting": setting,
		"value": value
	}, "Editor setting updated")


func _list_editor_category(category: String) -> Dictionary:
	if category.is_empty():
		return _error("Category is required")

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	var editor_settings = EditorInterface.get_editor_settings()
	if not editor_settings:
		return _error("Editor settings not available")

	var settings: Dictionary = {}
	var property_list = editor_settings.get_property_list()

	for prop in property_list:
		var prop_name = str(prop.name)
		if prop_name.begins_with(category + "/"):
			settings[prop_name] = editor_settings.get_setting(prop_name)

	return _success({
		"category": category,
		"count": settings.size(),
		"settings": settings
	})


func _reset_editor_setting(setting: String) -> Dictionary:
	if setting.is_empty():
		return _error("Setting path is required")

	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	var editor_settings = EditorInterface.get_editor_settings()
	if not editor_settings:
		return _error("Editor settings not available")

	setting = _editor_setting_path(editor_settings, setting)
	if not editor_settings.has_setting(setting):
		return _error("Setting not found: %s" % setting)

	_write_setting(editor_settings, setting, null)

	return _success({"setting": setting}, "Editor setting reset")


# ==================== UNDO/REDO ====================

# Track current action state for multi-step operations
var _current_action_name: String = ""
var _merge_mode := "disable"
var _undo_redo_manager: EditorUndoRedoManager = null

func _execute_undo_redo(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"get_history":
			return _get_undo_info()
		"undo", "redo":
			return _step_history(action)
		"clear":
			var history := _history()
			if not history: return _error("No edited scene")
			history.clear_history()
			return _success({"cleared": true})
		"create_action":
			return _create_undo_action(args)
		"commit_action":
			return _commit_undo_action()
		"add_do_property":
			return _add_do_property(args)
		"add_undo_property":
			return _add_undo_property(args)
		"add_do_method":
			return _add_do_method(args)
		"add_undo_method":
			return _add_undo_method(args)
		"merge_mode":
			return _handle_merge_mode(args)
		_:
			return _error("Unknown action: %s" % action)


func _get_undo_redo() -> EditorUndoRedoManager:
	var plugin = Engine.get_meta("GodotMCPPlugin", null)
	return plugin.get_undo_redo() if plugin else null


func _history() -> UndoRedo:
	var manager := _get_undo_redo()
	var root := _get_edited_scene_root()
	if not manager or not root:
		return null
	return manager.get_history_undo_redo(manager.get_object_history_id(root))


func _get_undo_info() -> Dictionary:
	var history := _history()
	if not history:
		return _error("No edited scene")
	return _success({"available": true, "has_undo": history.has_undo(), "has_redo": history.has_redo(),
		"current_action": history.get_current_action_name(), "is_committing": _get_undo_redo().is_committing_action(),
		"history_count": history.get_history_count(), "current_action_index": history.get_current_action()})


func _step_history(action: String) -> Dictionary:
	var history := _history()
	if not history or not history.call(action):
		return _error("Nothing to " + action)
	if _MCPAutoSave.singleton: _MCPAutoSave.singleton.mark_mutated()
	return _success({"action": action})


func _create_undo_action(args: Dictionary) -> Dictionary:
	var action_name = args.get("name", "MCP Action")
	var context = args.get("context", "local")

	var urm = _get_undo_redo()
	if not urm:
		return _error("EditorUndoRedoManager not available")

	# Get the appropriate history context
	var merge_mode = UndoRedo.MERGE_DISABLE
	var merge_str = args.get("merge_mode", _merge_mode)
	match merge_str:
		"ends":
			merge_mode = UndoRedo.MERGE_ENDS
		"all":
			merge_mode = UndoRedo.MERGE_ALL

	# Determine context object
	var context_obj = null
	if context == "local":
		var tree = Engine.get_main_loop() as SceneTree
		if tree:
			context_obj = tree.get_edited_scene_root()

	if context_obj:
		urm.create_action(action_name, merge_mode, context_obj)
	else:
		urm.create_action(action_name, merge_mode)

	_current_action_name = action_name

	return _success({
		"name": action_name,
		"context": context,
		"merge_mode": merge_str
	}, "Undo action created - add do/undo operations then commit")


func _commit_undo_action() -> Dictionary:
	var urm = _get_undo_redo()
	if not urm:
		return _error("EditorUndoRedoManager not available")

	if _current_action_name.is_empty():
		return _error("No action to commit. Create an action first.")

	urm.commit_action()
	var committed_name = _current_action_name
	_current_action_name = ""

	return _success({
		"name": committed_name
	}, "Undo action committed")


func _add_do_property(args: Dictionary) -> Dictionary:
	var path = args.get("path", "")
	var property = args.get("property", "")
	var value = args.get("value")

	if path.is_empty():
		return _error("Path is required")
	if property.is_empty():
		return _error("Property is required")

	var urm = _get_undo_redo()
	if not urm:
		return _error("EditorUndoRedoManager not available")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	# Convert value if needed
	var converted_value = _convert_value(value)

	urm.add_do_property(node, property, converted_value)

	return _success({
		"path": path,
		"property": property,
		"value": value
	}, "Do property added")


func _add_undo_property(args: Dictionary) -> Dictionary:
	var path = args.get("path", "")
	var property = args.get("property", "")
	var value = args.get("value")

	if path.is_empty():
		return _error("Path is required")
	if property.is_empty():
		return _error("Property is required")

	var urm = _get_undo_redo()
	if not urm:
		return _error("EditorUndoRedoManager not available")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	# If value not provided, use current value
	var undo_value = value
	if undo_value == null:
		undo_value = node.get(property)
	else:
		undo_value = _convert_value(undo_value)

	urm.add_undo_property(node, property, undo_value)

	return _success({
		"path": path,
		"property": property,
		"value": undo_value
	}, "Undo property added")


func _add_do_method(args: Dictionary) -> Dictionary:
	var path = args.get("path", "")
	var method = args.get("method", "")
	var method_args = args.get("args", [])

	if path.is_empty():
		return _error("Path is required")
	if method.is_empty():
		return _error("Method is required")

	var urm = _get_undo_redo()
	if not urm:
		return _error("EditorUndoRedoManager not available")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	# Build callable with args and add to undo/redo
	var callable = Callable(node, method)
	if method_args.size() > 0:
		callable = callable.bindv(method_args)

	# EditorUndoRedoManager requires object and method separately
	if method_args.size() == 0:
		urm.add_do_method(node, method)
	elif method_args.size() == 1:
		urm.add_do_method(node, method, method_args[0])
	elif method_args.size() == 2:
		urm.add_do_method(node, method, method_args[0], method_args[1])
	elif method_args.size() == 3:
		urm.add_do_method(node, method, method_args[0], method_args[1], method_args[2])
	else:
		urm.add_do_method(node, method, method_args[0], method_args[1], method_args[2], method_args[3])

	return _success({
		"path": path,
		"method": method,
		"args": method_args
	}, "Do method added")


func _add_undo_method(args: Dictionary) -> Dictionary:
	var path = args.get("path", "")
	var method = args.get("method", "")
	var method_args = args.get("args", [])

	if path.is_empty():
		return _error("Path is required")
	if method.is_empty():
		return _error("Method is required")

	var urm = _get_undo_redo()
	if not urm:
		return _error("EditorUndoRedoManager not available")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	# EditorUndoRedoManager requires object and method separately
	if method_args.size() == 0:
		urm.add_undo_method(node, method)
	elif method_args.size() == 1:
		urm.add_undo_method(node, method, method_args[0])
	elif method_args.size() == 2:
		urm.add_undo_method(node, method, method_args[0], method_args[1])
	elif method_args.size() == 3:
		urm.add_undo_method(node, method, method_args[0], method_args[1], method_args[2])
	else:
		urm.add_undo_method(node, method, method_args[0], method_args[1], method_args[2], method_args[3])

	return _success({
		"path": path,
		"method": method,
		"args": method_args
	}, "Undo method added")


func _handle_merge_mode(args: Dictionary) -> Dictionary:
	var mode := str(args.get("merge_mode", _merge_mode))
	if mode not in ["disable", "ends", "all"]: return _error("Invalid merge mode")
	_merge_mode = mode
	return _success({"merge_mode": mode, "available_modes": ["disable", "ends", "all"]})


func _convert_value(value):
	"""Convert dictionary values to Godot types"""
	if value is Dictionary:
		if value.has("x") and value.has("y"):
			if value.has("z"):
				if value.has("w"):
					return Vector4(value.x, value.y, value.z, value.w)
				return Vector3(value.x, value.y, value.z)
			return Vector2(value.x, value.y)
		elif value.has("r") and value.has("g") and value.has("b"):
			return Color(value.r, value.g, value.b, value.get("a", 1.0))
	return value


# ==================== NOTIFICATION ====================

func _execute_notification(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")
	var message = args.get("message", "")

	if message.is_empty():
		return _error("Message is required")

	match action:
		"toast":
			return _show_toast(message, args.get("severity", "info"))
		"popup":
			return _show_dialog(args.get("title", ""), message, false)
		"confirm":
			return _show_dialog(args.get("title", ""), message, true)
		_:
			return _error("Unknown action: %s" % action)


func _show_toast(message: String, severity: String) -> Dictionary:
	var base := EditorInterface.get_base_control()
	if not base or DisplayServer.get_name() == "headless": return _error("A graphical editor is required")
	var previous := base.get_node_or_null("MCPNotice")
	if previous: previous.queue_free()
	var panel := PanelContainer.new()
	panel.name = "MCPNotice"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = message
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = minf(base.size.x * 0.6, 320 * EditorInterface.get_editor_scale())
	label.max_lines_visible = 4
	var color_name := "error_color" if severity == "error" else ("warning_color" if severity == "warning" else "accent_color")
	label.add_theme_color_override("font_color", base.get_theme_color(color_name, "Editor"))
	panel.add_child(label)
	base.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 32)
	base.get_tree().create_timer(3.0).timeout.connect(panel.queue_free)
	return _success({"message": message, "severity": severity}, "Notification shown")


func _show_dialog(title: String, message: String, confirm: bool) -> Dictionary:
	if DisplayServer.get_name() == "headless": return _error("A graphical editor is required")
	var dialog: AcceptDialog = ConfirmationDialog.new() if confirm else AcceptDialog.new()
	dialog.title = title if not title.is_empty() else "vberAI · Godot MCP"
	dialog.dialog_text = message
	dialog.dialog_autowrap = true
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	EditorInterface.popup_dialog_centered(dialog, Vector2i(Vector2(380, 158) * EditorInterface.get_editor_scale()))
	if not dialog.visible:
		dialog.queue_free()
		return _error("Could not open dialog")
	return _success({"title": dialog.title, "message": message, "shown": true,
		"requires_confirmation": confirm}, "Dialog opened. The user responds in the editor.")


# ==================== INSPECTOR ====================

func _execute_inspector(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	match action:
		"edit_object":
			return _edit_object(args.get("path", ""))
		"get_edited":
			return _get_edited_object()
		"refresh":
			return _refresh_inspector()
		"get_selected_property":
			return _get_selected_property()
		"inspect_resource":
			return _inspect_resource(args.get("resource_path", ""))
		_:
			return _error("Unknown action: %s" % action)


func _edit_object(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	EditorInterface.edit_node(node)

	return _success({
		"path": path,
		"type": str(node.get_class())
	}, "Now editing: %s" % path)


func _get_edited_object() -> Dictionary:
	var inspector = EditorInterface.get_inspector()
	if not inspector:
		return _error("Inspector not available")

	var edited = inspector.get_edited_object()
	if not edited:
		return _success({"editing": null}, "No object being edited")

	var info = {
		"editing": true,
		"class": str(edited.get_class())
	}

	if edited is Node:
		info["path"] = _get_scene_path(edited)
		info["name"] = str(edited.name)
	elif edited is Resource:
		info["resource_path"] = str(edited.resource_path)

	return _success(info)


func _refresh_inspector() -> Dictionary:
	var inspector = EditorInterface.get_inspector()
	if not inspector:
		return _error("Inspector not available")

	# Trigger refresh by re-editing the current object
	var edited = inspector.get_edited_object()
	if edited:
		EditorInterface.inspect_object(edited)

	return _success(null, "Inspector refreshed")


func _get_selected_property() -> Dictionary:
	var inspector = EditorInterface.get_inspector()
	if not inspector:
		return _error("Inspector not available")

	var selected_path = inspector.get_selected_path()

	return _success({
		"selected_path": str(selected_path)
	})


func _inspect_resource(resource_path: String) -> Dictionary:
	if resource_path.is_empty():
		return _error("Resource path is required")

	if not resource_path.begins_with("res://"):
		resource_path = "res://" + resource_path

	if not ResourceLoader.exists(resource_path):
		return _error("Resource not found: %s" % resource_path)

	var resource = load(resource_path)
	if not resource:
		return _error("Failed to load resource: %s" % resource_path)

	EditorInterface.edit_resource(resource)

	return _success({
		"resource_path": resource_path,
		"type": str(resource.get_class())
	}, "Now inspecting resource")


# ==================== FILESYSTEM ====================

func _execute_filesystem(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	match action:
		"select_file":
			return _select_file(args.get("path", ""))
		"get_selected":
			return _get_selected_files()
		"get_current_path":
			return _get_current_filesystem_path()
		"scan":
			return _scan_filesystem()
		"reimport":
			return _reimport_files(args.get("paths", []))
		_:
			return _error("Unknown action: %s" % action)


func _select_file(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	if not path.begins_with("res://"):
		path = "res://" + path

	EditorInterface.select_file(path)

	return _success({"path": path}, "File selected in FileSystem dock")


func _get_selected_files() -> Dictionary:
	var paths = EditorInterface.get_selected_paths()

	return _success({
		"count": paths.size(),
		"paths": Array(paths)
	})


func _get_current_filesystem_path() -> Dictionary:
	var current_path = EditorInterface.get_current_path()
	var current_dir = EditorInterface.get_current_directory()

	return _success({
		"current_path": str(current_path),
		"current_directory": str(current_dir)
	})


func _scan_filesystem() -> Dictionary:
	var fs = EditorInterface.get_resource_filesystem()
	if not fs:
		return _error("Filesystem not available")

	fs.scan()

	return _success(null, "Filesystem scan triggered")


func _reimport_files(paths: Array) -> Dictionary:
	if paths.is_empty():
		return _error("Paths are required")

	var fs = EditorInterface.get_resource_filesystem()
	if not fs:
		return _error("Filesystem not available")

	# Convert to PackedStringArray
	var packed_paths = PackedStringArray()
	for p in paths:
		if not p.begins_with("res://"):
			p = "res://" + p
		packed_paths.append(p)

	fs.reimport_files(packed_paths)

	return _success({
		"count": packed_paths.size(),
		"paths": Array(packed_paths)
	}, "Reimport triggered")


# ==================== PLUGIN ====================

func _execute_plugin(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")
	if not Engine.is_editor_hint():
		return _error("Editor interface not available")

	match action:
		"list":
			return _list_plugins()
		"is_enabled":
			return _is_plugin_enabled(args.get("plugin", ""))
		"enable":
			return _enable_plugin(args.get("plugin", ""))
		"disable":
			return _disable_plugin(args.get("plugin", ""))
		_:
			return _error("Unknown action: %s" % action)


func _list_plugins() -> Dictionary:
	# Scan addons directory for plugins
	var plugins: Array[Dictionary] = []
	var dir = DirAccess.open("res://addons")

	if dir:
		dir.list_dir_begin()
		var folder = dir.get_next()

		while not folder.is_empty():
			if dir.current_is_dir() and not folder.begins_with("."):
				var plugin_cfg = "res://addons/%s/plugin.cfg" % folder
				if FileAccess.file_exists(plugin_cfg):
					var cfg = ConfigFile.new()
					if cfg.load(plugin_cfg) == OK:
						plugins.append({
							"name": folder,
							"script": str(cfg.get_value("plugin", "script", "")),
							"description": str(cfg.get_value("plugin", "description", "")),
							"author": str(cfg.get_value("plugin", "author", "")),
							"version": str(cfg.get_value("plugin", "version", ""))
						})
			folder = dir.get_next()
		dir.list_dir_end()

	return _success({
		"count": plugins.size(),
		"plugins": plugins
	})


func _is_plugin_enabled(plugin_name: String) -> Dictionary:
	if plugin_name.is_empty():
		return _error("Plugin name is required")

	var enabled = EditorInterface.is_plugin_enabled(plugin_name)

	return _success({
		"plugin": plugin_name,
		"enabled": enabled
	})


func _enable_plugin(plugin_name: String) -> Dictionary:
	if plugin_name.is_empty():
		return _error("Plugin name is required")

	# Check if plugin exists
	var plugin_cfg = "res://addons/%s/plugin.cfg" % plugin_name
	if not FileAccess.file_exists(plugin_cfg):
		return _error("Plugin not found: %s" % plugin_name)

	EditorInterface.set_plugin_enabled(plugin_name, true)

	return _success({
		"plugin": plugin_name,
		"enabled": true
	}, "Plugin enabled")


func _disable_plugin(plugin_name: String) -> Dictionary:
	if plugin_name.is_empty():
		return _error("Plugin name is required")

	EditorInterface.set_plugin_enabled(plugin_name, false)

	return _success({
		"plugin": plugin_name,
		"enabled": false
	}, "Plugin disabled")


func _execute_screenshot(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"capture":
			return _capture_screenshot(args)
		_:
			return _error("Unknown screenshot action: %s" % action)


func _capture_screenshot(args: Dictionary) -> Dictionary:
	if DisplayServer.get_name() == "headless": return _error("A graphical editor is required")
	if not Engine.is_editor_hint():
		return _error("EditorInterface unavailable")

	# Resolve which view to capture
	var view = str(args.get("view", "auto"))
	var viewport: Viewport = null
	match view:
		"2d":
			viewport = EditorInterface.get_editor_viewport_2d()
		"3d":
			var idx = clampi(int(args.get("viewport_index", 0)), 0, 3)
			viewport = EditorInterface.get_editor_viewport_3d(idx)
		"window":
			viewport = EditorInterface.get_base_control().get_viewport()
		"auto":
			# Pick whichever main-screen viewport is actually on screen so we
			# don't grab a stale frame when the user is parked on the Script /
			# AssetLib tab. The 2D and 3D tabs are mutually exclusive, so at
			# most one is visible. Fall back to the edited-scene type (the
			# off-screen viewport is force-rendered below), then to the window.
			var vp2d := EditorInterface.get_editor_viewport_2d()
			var vp3d := EditorInterface.get_editor_viewport_3d(0)
			if _editor_viewport_visible(vp3d):
				viewport = vp3d
				view = "3d"
			elif _editor_viewport_visible(vp2d):
				viewport = vp2d
				view = "2d"
			elif EditorInterface.get_edited_scene_root() is Node3D:
				viewport = vp3d
				view = "3d"
			else:
				viewport = vp2d
				view = "2d"
		_:
			return _error("Unknown view: %s (use auto/2d/3d/window)" % view)

	if not viewport:
		return _error("Could not access the %s editor viewport" % view)

	var img: Image = _grab_viewport_image(viewport)
	if img == null or img.is_empty():
		return _error("Captured image is empty — make sure the %s view is visible (switch via editor_status set_main_screen)" % view)

	var native_width = img.get_width()
	var native_height = img.get_height()

	# Downscale to keep the payload reasonable (default 1600px wide, 0 = native)
	var max_width = int(args.get("max_width", 1600))
	if max_width > 0 and img.get_width() > max_width:
		var h = int(round(img.get_height() * float(max_width) / float(img.get_width())))
		img.resize(max_width, maxi(h, 1), Image.INTERPOLATE_LANCZOS)

	var png: PackedByteArray = img.save_png_to_buffer()
	if png.is_empty():
		return _error("PNG encoding failed")

	# Resolve the output path
	var save_path = str(args.get("save_path", ""))
	if save_path == "":
		var ts = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
		save_path = "res://_mcp_generated/screenshots/screenshot-%s.png" % ts

	if not save_path.begins_with("res://") or save_path.get_extension().to_lower() != "png":
		return _error("Expected a .png path inside res://")
	var dir = save_path.get_base_dir()
	var mk_err = DirAccess.make_dir_recursive_absolute(dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return _error("Cannot create directory %s: %s" % [dir, error_string(mk_err)])

	# Keep generated screenshots out of the import pipeline
	if dir == "res://_mcp_generated/screenshots":
		var gdignore_path = dir.path_join(".gdignore")
		if not FileAccess.file_exists(gdignore_path):
			var gi = FileAccess.open(gdignore_path, FileAccess.WRITE)
			if gi:
				gi.store_string("")
				gi.close()

	var f = FileAccess.open(save_path, FileAccess.WRITE)
	if not f:
		return _error("Cannot write %s: %s" % [save_path, error_string(FileAccess.get_open_error())])
	f.store_buffer(png)
	f.close()

	var result = _success({
		"path": save_path,
		"absolute_path": ProjectSettings.globalize_path(save_path),
		"view": view,
		"width": img.get_width(),
		"height": img.get_height(),
		"native_width": native_width,
		"native_height": native_height,
		"bytes": png.size()
	}, "Screenshot saved: %s (%dx%d, %dKB, %s view)" % [save_path, img.get_width(), img.get_height(), png.size() / 1024, view])

	# Inline image — extracted by mcp_server.gd into an MCP image content block
	if bool(args.get("inline_image", true)):
		result["_image"] = {
			"data": Marshalls.raw_to_base64(png),
			"mimeType": "image/png"
		}

	return result


## True when an editor SubViewport is actually rendered on screen.
## Its parent is a SubViewportContainer (CanvasItem); the inactive 2D/3D tab
## sits in a hidden container and therefore holds a stale/empty texture.
func _editor_viewport_visible(vp: Viewport) -> bool:
	if vp == null:
		return false
	var container := vp.get_parent() as CanvasItem
	return container != null and container.is_visible_in_tree()


## Read a viewport's framebuffer as an Image. A hidden editor SubViewport
## (the 2D/3D tab the user isn't currently looking at) won't have refreshed
## its texture, so force one off-screen render before reading it back.
func _grab_viewport_image(vp: Viewport) -> Image:
	if vp == null:
		return null
	if vp is SubViewport and not _editor_viewport_visible(vp):
		var sub := vp as SubViewport
		var prev_mode := sub.render_target_update_mode
		sub.render_target_update_mode = SubViewport.UPDATE_ONCE
		RenderingServer.force_draw(false)
		var forced := sub.get_texture().get_image()
		sub.render_target_update_mode = prev_mode
		return forced
	var tex := vp.get_texture()
	return tex.get_image() if tex != null else null
