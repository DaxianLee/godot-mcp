@tool
extends RefCounted
class_name MCPInitializeMeta

## Builds the `meta` field injected into the MCP `initialize` response.
## The block gives an AI client an immediate quick-reference on first round,
## including safety constraints, common paths, and a pointer to the
## knowledge_get tool for deeper reference.



static func build(port: int, version: String) -> Dictionary:
	return {
		"version": version,
		"port": port,
		"safety": [
			"Never edit .tscn / .scn / .tres / .import / .godot/ files directly. Use MCP tools so changes flow through EditorUndoRedoManager.",
			"All scene mutations must go through MCP tools to preserve undo/redo history.",
			"Inline scripts default to res://_mcp_generated/scripts/. Keep scripts referenced by saved scenes.",
			"Use runtime_* to inspect the active game. Stop playback before saving scene edits."
		],
		"common_paths": {
			"scene_root": "/root",
			"user_scripts": "res://scripts/",
			"generated_scripts": "res://_mcp_generated/scripts/",
			"assets": "res://assets/"
		},
		"quick_reference": {
			"discovery": "Call help_get with action=index for the current catalog, knowledge_get for Godot reference",
			"widgets":   "knowledge_get topic='critical_properties' [class='Button'] for required props",
			"signals":   "knowledge_get topic='common_signals' [class='LineEdit'] for signal lists",
			"layouts":   "knowledge_get topic='anchor_presets' for Control.LayoutPreset values",
			"build":     "Use builder_tree to atomically create multi-level UI in one Ctrl+Z step"
		},
		"response_shape": {
			"success": "bool",
			"data":    "tool-specific payload (only when success=true)",
			"error":   "string (only when success=false)",
			"hints":   "Array[String] — non-fatal observations the AI should consider",
			"suggestions": "Array[String] — recommended next actions",
			"context": "{ request_id, elapsed_ms, mutated, batch_warning? }"
		},
		"tools_overview": [
			"game_run + runtime_* — launch, inspect, drive and capture a running game",
			"refactor_* and qa_check — project dependencies, batch edits and assertions",
			"shader_*, particles_*, tilemap_*, audio_*, navigation_* — author game content",
			"scene_*  — open/save/create/capture scenes",
			"node_*   — query/create/delete/transform/property/signal/group nodes",
			"script_* — create/read/write/attach/edit GDScript files",
			"resource_* — list/search/manage project resources",
			"project_* — settings, input actions, autoloads",
			"editor_* — editor state, undo/redo, notifications",
			"debug_*  — logs, performance, class DB queries",
			"filesystem_* — directories, files, JSON, search",
			"animation_* — AnimationPlayer / clips / tracks / keyframes",
			"builder_tree — atomic multi-node creation with one undo step",
			"composite_ui — preset UI templates (dialog/list_view/nav_bar/form/toolbar/card/menu/tab_container)",
			"validate_scene — structural & layout linting (6 categories)",
			"knowledge_get — read-only reference: classes, properties, signals, themes"
		]
	}
