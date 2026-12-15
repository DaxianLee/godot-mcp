@tool
extends Node
class_name MCPServer

## MCP Server for Godot Engine
## Implements HTTP server with JSON-RPC 2.0 protocol for MCP communication

# Tool imports - Core
const SceneTools = preload("res://addons/godot_mcp/tools/scene_tools.gd")
const NodeTools = preload("res://addons/godot_mcp/tools/node_tools.gd")
const ResourceTools = preload("res://addons/godot_mcp/tools/resource_tools.gd")
const ProjectTools = preload("res://addons/godot_mcp/tools/project_tools.gd")
const ScriptTools = preload("res://addons/godot_mcp/tools/script_tools.gd")
const EditorTools = preload("res://addons/godot_mcp/tools/editor_tools.gd")
const DebugTools = preload("res://addons/godot_mcp/tools/debug_tools.gd")
const FileSystemTools = preload("res://addons/godot_mcp/tools/filesystem_tools.gd")
const AnimationTools = preload("res://addons/godot_mcp/tools/animation_tools.gd")

# Tool imports - Visual
const MaterialTools = preload("res://addons/godot_mcp/tools/material_tools.gd")
const ShaderTools = preload("res://addons/godot_mcp/tools/shader_tools.gd")
const LightingTools = preload("res://addons/godot_mcp/tools/lighting_tools.gd")

# Tool imports - 2D
const TilemapTools = preload("res://addons/godot_mcp/tools/tilemap_tools.gd")
const GeometryTools = preload("res://addons/godot_mcp/tools/geometry_tools.gd")

# Tool imports - Gameplay
const PhysicsTools = preload("res://addons/godot_mcp/tools/physics_tools.gd")
const NavigationTools = preload("res://addons/godot_mcp/tools/navigation_tools.gd")
const AudioTools = preload("res://addons/godot_mcp/tools/audio_tools.gd")

# Tool imports - Utilities
const UITools = preload("res://addons/godot_mcp/tools/ui_tools.gd")

const AutoSave = preload("res://addons/godot_mcp/core/auto_save.gd")
const Transport = preload("res://addons/godot_mcp/core/http_transport.gd")
const Meta = preload("res://addons/godot_mcp/core/initialize_meta.gd")
const Context = preload("res://addons/godot_mcp/core/request_context.gd")
const Binding = preload("res://addons/godot_mcp/core/project_binding.gd")
const Response = preload("res://addons/godot_mcp/core/response_builder.gd")
const BuilderTools = preload("res://addons/godot_mcp/tools/builder_tools.gd")
const CompositeTools = preload("res://addons/godot_mcp/tools/composite_tools.gd")
const ValidateTools = preload("res://addons/godot_mcp/tools/validate_tools.gd")
const KnowledgeTools = preload("res://addons/godot_mcp/tools/knowledge_tools.gd")
const ParticlesTools = preload("res://addons/godot_mcp/tools/particles_tools.gd")
const RefactorTools = preload("res://addons/godot_mcp/tools/refactor_tools.gd")
const QaTools = preload("res://addons/godot_mcp/tools/qa_tools.gd")
const GameTools = preload("res://addons/godot_mcp/tools/game_tools.gd")
const RuntimeTools = preload("res://addons/godot_mcp/tools/runtime_tools.gd")
const HelpTools = preload("res://addons/godot_mcp/tools/help_tools.gd")
const SERVER_NAME := "godot-mcp-server"
const MCP_VERSION := "2025-06-18"
const PROTOCOL_VERSIONS := [MCP_VERSION, "2025-03-26", "2024-11-05"]
const SCENE_MUTATIONS := {
	"node_lifecycle": ["create", "delete", "duplicate", "instantiate", "replace"],
	"node_transform": ["set_position", "set_rotation", "set_rotation_degrees", "set_scale", "set_transform", "move", "rotate", "look_at", "reset"],
	"node_property": ["set", "reset"], "node_hierarchy": ["reparent", "reorder", "move_up", "move_down", "move_to_front", "move_to_back"],
	"node_signal": ["connect", "disconnect", "disconnect_all"], "node_group": ["add", "remove"],
	"resource_texture": ["assign_to_node"], "script_attach": ["attach", "detach", "create_and_attach"],
	"audio_player": ["create", "set_stream", "configure"], "shader_apply": ["apply", "set_param", "apply_preset"],
	"particles_manage": ["create", "set_preset", "configure"], "tilemap_tileset": ["create_atlas", "add_tile"],
	"tilemap_cells": ["set_cell", "set_cells", "erase", "clear", "fill_rect"],
	"navigation_manage": ["create_region", "create_agent", "set_rect_polygon", "configure", "bake"],
	"refactor_batch": ["set_property"]
}
const RESOURCES := {
	"godot://scene/current": ["Current scene tree", "scene_hierarchy", "get_tree"],
	"godot://project/info": ["Project info", "project_info", "get_info"],
	"godot://editor/selection": ["Editor selection", "scene_hierarchy", "get_selected"],
	"godot://scripts/open": ["Open scripts", "script_open", "get_open_scripts"],
	"godot://game/output": ["Game output", "game_run", "get_output"]
}
const PROMPTS := {
	"debug_runtime": ["Debug the running game", "Launch game_run play with bridge:true. Inspect game_run get_errors and the live tree via runtime_inspect. Read and fix affected scripts, check runtime_capture screenshot, then game_run stop."],
	"build_ui_screen": ["Build a UI screen", "Check knowledge_get for layout and theme rules. Use composite_ui for standard components or builder_tree for a custom screen in one undo step. Run validate_scene before saving."],
	"validate_before_run": ["Check the project before playing", "Use script_manage validate on modified scripts. Run validate_scene for missing scripts, paths, signals and layout issues. After fixing the findings, run game_run play and inspect get_errors."]
}
const OUTPUT := {"type": "object", "required": ["success"], "properties": {
	"success": {"type": "boolean"}, "data": {}, "message": {"type": "string"}, "error": {"type": "string"},
	"hints": {"type": "array", "items": {"type": "string"}},
	"suggestions": {"type": "array", "items": {"type": "string"}}, "context": {"type": "object"}}}

signal server_started
signal server_stopped
signal client_connected
signal client_disconnected
signal request_received(method: String, params: Dictionary)

var _http := Transport.new()
var _pumping := false
var _port := 2000
var _active_port := 0
var _debug_mode := false
var _version: String
var _tools := {}
var _catalog := {}
var _categories := {}
var _disabled_tools: Array = []


func _init() -> void:
	var config := ConfigFile.new()
	config.load("res://addons/godot_mcp/plugin.cfg")
	_version = config.get_value("plugin", "version")
	add_child(_http)
	_http.request_ready.connect(_route)
	_http.client_connected.connect(client_connected.emit)
	_http.client_disconnected.connect(client_disconnected.emit)
	_register_tools()


func initialize(port: int, _host: String, debug: bool) -> void:
	set_port(port)
	set_debug_mode(debug)


func set_port(port: int) -> void:
	_port = clampi(port, 1024, 65535)


func get_port() -> int:
	return _port


func get_active_port() -> int:
	return _active_port if is_running() else _port


func get_port_fallback() -> Dictionary:
	return {} if get_active_port() == _port else {"requested": _port, "actual": _active_port}


func set_debug_mode(debug: bool) -> void:
	_debug_mode = debug


func start() -> bool:
	if is_running(): return true
	_active_port = _http.listen(_port)
	if not _active_port: return false
	Binding.bind()
	print("[vberAI · Godot MCP] http://127.0.0.1:%d/mcp" % _active_port)
	server_started.emit()
	return true


func is_running() -> bool:
	return _http.listener.is_listening()


func stop() -> void:
	_tools.game.stop_game()
	if not is_running(): return
	_http.stop()
	Binding.unbind()
	server_stopped.emit()


func _exit_tree() -> void:
	stop()


func _process(_delta: float) -> void:
	if _pumping or AutoSave.saving or not is_running(): return
	_pumping = true
	_http.pump()
	_pumping = false


func pump() -> void:
	_process(0.0)


func get_connection_count() -> int:
	return _http.clients.size()


func get_tool_count() -> int:
	return _catalog.size()


func set_disabled_tools(disabled: Array) -> void:
	# Catalog reload passes the existing list back to this method.
	_disabled_tools = []
	for key in disabled:
		if key is String and key in _catalog and key not in _disabled_tools: _disabled_tools.append(key)
	_tools.help.catalog = get_enabled_tools()
	_http.notify("notifications/tools/list_changed")


func get_disabled_tools() -> Array:
	return _disabled_tools.duplicate()


func is_tool_enabled(key: String) -> bool:
	return _catalog.has(key) and key not in _disabled_tools


func get_enabled_tools() -> Array:
	return _catalog.values().filter(func(entry): return is_tool_enabled(entry.name))


func get_tools_by_category() -> Dictionary:
	return _categories.duplicate(true)


func _register_tools() -> void:
	var game = _tools.get("game")
	if not game: game = GameTools.new()
	_tools = {
		"scene": SceneTools.new(), "node": NodeTools.new(), "resource": ResourceTools.new(),
		"project": ProjectTools.new(), "script": ScriptTools.new(), "editor": EditorTools.new(),
		"debug": DebugTools.new(), "filesystem": FileSystemTools.new(), "animation": AnimationTools.new(),
		"material": MaterialTools.new(), "shader": ShaderTools.new(), "lighting": LightingTools.new(),
		"tilemap": TilemapTools.new(), "geometry": GeometryTools.new(),
		"physics": PhysicsTools.new(), "navigation": NavigationTools.new(), "audio": AudioTools.new(),
		"ui": UITools.new(),
		"builder": BuilderTools.new(), "composite": CompositeTools.new(), "validate": ValidateTools.new(),
		"knowledge": KnowledgeTools.new(), "particles": ParticlesTools.new(), "refactor": RefactorTools.new(),
		"qa": QaTools.new(), "game": game, "runtime": RuntimeTools.new(game), "help": HelpTools.new()
	}
	_catalog.clear()
	_categories.clear()
	for category in _tools:
		_categories[category] = _tools[category].get_tools()
		for definition in _categories[category]:
			var tool: Dictionary = definition.duplicate(true)
			var key: String = category + "_" + tool.name
			assert(not _catalog.has(key), "Duplicate tool: " + key)
			tool.annotations = {"title": category + ": " + tool.name, "openWorldHint": false}
			if category in ["help", "knowledge", "validate", "qa"] or key in ["refactor_deps", "runtime_inspect"]:
				tool.annotations.readOnlyHint = true
			tool.name = key
			tool.outputSchema = OUTPUT
			_catalog[key] = tool
	set_disabled_tools(_disabled_tools)


func _route(peer: StreamPeerTCP, method: String, target: String, body: String, _headers: Dictionary) -> void:
	var path := target.get_slice("?", 0)
	match method + " " + path:
		"GET /health":
			_http.respond(peer, {"status": "ok", "server": SERVER_NAME, "version": _version,
				"running": is_running(), "host": "127.0.0.1", "port": get_active_port(),
				"connections": get_connection_count(), "tools_count": get_enabled_tools().size()})
		"GET /api/tools":
			_http.respond(peer, {"tools": get_enabled_tools()})
		"POST /reload":
			_register_tools()
			_http.respond(peer, {"status": "ok", "reloaded_at": Time.get_datetime_string_from_system(), "tools_count": get_enabled_tools().size()})
		"POST /mcp":
			var ctx := Context.new()
			var response = await _handle_mcp_request(body, ctx)
			if _debug_mode:
				print("[Godot MCP] %s · %d ms" % [ctx.request_id, Time.get_ticks_msec() - ctx.started_at_ms])
			_http.respond(peer, response, 202 if response == null else 200)
		_:
			_http.respond(peer, {"error": "Not found"}, 404)


func _handle_mcp_request(body: String, ctx):
	var json := JSON.new()
	if json.parse(body) != OK: return _create_json_rpc_error(-32700, "Parse error", null)
	var request = json.data
	if not request is Dictionary or not request.get("method") is String:
		return _create_json_rpc_error(-32600, "Invalid Request", null)
	var method: String = request.method
	var id = request.get("id")
	if not request.get("params", {}) is Dictionary:
		return _create_json_rpc_error(-32602, "Expected object params", id)
	var params: Dictionary = request.get("params", {})
	request_received.emit(method, params)
	if not request.has("id") and method.begins_with("notifications/"): return null
	var result := {}
	match method:
		"initialize":
			var requested = params.get("protocolVersion")
			result = {"protocolVersion": requested if requested in PROTOCOL_VERSIONS else MCP_VERSION,
				"capabilities": {"tools": {"listChanged": true}, "resources": {"listChanged": false}, "prompts": {"listChanged": false}, "logging": {}},
				"serverInfo": {"name": SERVER_NAME, "version": _version}, "meta": Meta.build(get_active_port(), _version)}
		"ping", "initialized", "notifications/initialized", "logging/setLevel":
			pass
		"tools/list":
			result.tools = get_enabled_tools()
		"tools/call":
			var key := str(params.get("name", ""))
			var output: Dictionary = await _call_tool(key, params.get("arguments", {}), ctx)
			var img = output.get("_image")
			output.erase("_image")
			var clean = _sanitize_for_json(output)
			result = {"isError": not clean.get("success", false), "structuredContent": clean,
				"content": [{"type": "text", "text": JSON.stringify(clean)}]}
			if img is Dictionary:
				img.type = "image"
				result.content.append(img)
			notify_log("error" if result.isError else "info", key.left(128))
		"resources/list":
			result.resources = []
			for uri in RESOURCES:
				var info = RESOURCES[uri]
				if is_tool_enabled(info[1]):
					result.resources.append({"name": info[0], "uri": uri, "description": info[0], "mimeType": "application/json"})
		"resources/read":
			var uri = params.get("uri", "")
			if not RESOURCES.has(uri) or not is_tool_enabled(RESOURCES[uri][1]):
				return _create_json_rpc_error(-32602, "Unknown or disabled resource", id)
			var info = RESOURCES[uri]
			var data = await _call_tool(info[1], {"action": info[2]}, ctx)
			result.contents = [{"uri": uri, "mimeType": "application/json", "text": JSON.stringify(_sanitize_for_json(data))}]
		"prompts/list":
			result.prompts = []
			for key in PROMPTS:
				result.prompts.append({"name": key, "description": PROMPTS[key][0], "arguments": []})
		"prompts/get":
			var prompt = PROMPTS.get(params.get("name"))
			if not prompt: return _create_json_rpc_error(-32602, "Unknown prompt", id)
			result.messages = [{"role": "user", "content": {"type": "text", "text": prompt[1]}}]
		_:
			return _create_json_rpc_error(-32601, "Method not found: " + method, id)
	return _create_json_rpc_response(result, id)


func _call_tool(key: String, args, ctx) -> Dictionary:
	if not args is Dictionary: return Response.fail("Expected an arguments object", ctx)
	if not _catalog.has(key): return Response.fail("Unknown tool: " + key, ctx)
	if not is_tool_enabled(key): return Response.fail("Disabled tool: " + key, ctx)
	for field in ["path", "source", "dest", "save_to", "save_path", "scenePath", "scene_path", "script_path", "texture_path", "shape_path", "stream_path", "shader_path", "scene"]:
		if not args.get(field) is String: continue
		var path: String = args[field].replace("\\", "/")
		if ".." in path.split("/"):
			return Response.fail("Path outside the project: " + field, ctx)
	var action = args.get("action", "")
	if not action is String: return Response.fail("Expected a string action", ctx)
	if action.is_empty() and "action" in _catalog[key].inputSchema.get("required", []):
		return Response.fail("Missing action for " + key, ctx)
	if action != "" and action not in _catalog[key].inputSchema.properties.action.get("enum", []):
		return Response.fail("Invalid action for " + key, ctx)
	var parts := key.split("_", true, 1)
	var executor = _tools[parts[0]]
	if parts[0] in ["game", "runtime"] or (key == "scene_capture" and args.get("mode") in ["image", "image_inproc"]):
		var raw = await executor.execute_async(parts[1], args)
		return Response.wrap(raw, ctx) if raw is Dictionary else Response.fail("Tool execution failed", ctx)
	var output = executor.execute_framework(parts[1], args, ctx)
	if output is Dictionary and output.get("success") and action in SCENE_MUTATIONS.get(key, []):
		output.context.mutated = true
		if Engine.has_meta("GodotMCPPlugin"): Engine.get_meta("GodotMCPPlugin").auto_save.mark_mutated()
	return output if output is Dictionary and output.has("success") else Response.fail("Tool execution failed", ctx)


func notify_log(level: String, message: String) -> void:
	_http.notify("notifications/message", {"level": level, "logger": SERVER_NAME, "data": message})


func _create_json_rpc_response(result, id) -> Dictionary:
	return {
		"jsonrpc": "2.0",
		"result": result,
		"id": id
	}


func _create_json_rpc_error(code: int, message: String, id) -> Dictionary:
	return {
		"jsonrpc": "2.0",
		"error": {
			"code": code,
			"message": message
		},
		"id": id
	}


func _sanitize_for_json(value):
	"""Recursively sanitize values to ensure valid JSON serialization"""
	match typeof(value):
		TYPE_DICTIONARY:
			var result = {}
			for key in value:
				# Ensure key is a string
				var str_key = str(key)
				result[str_key] = _sanitize_for_json(value[key])
			return result
		TYPE_ARRAY:
			var result = []
			for item in value:
				result.append(_sanitize_for_json(item))
			return result
		TYPE_FLOAT:
			# Handle NaN and Infinity which are not valid JSON
			if is_nan(value):
				return 0.0
			if is_inf(value):
				return 999999999.0 if value > 0 else -999999999.0
			return value
		TYPE_STRING:
			# Ensure string is valid
			return value
		TYPE_STRING_NAME:
			return str(value)
		TYPE_NODE_PATH:
			return str(value)
		TYPE_OBJECT:
			# Convert objects to string representation
			if value == null:
				return null
			return str(value)
		TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4:
			return str(value)
		TYPE_COLOR:
			return {"r": value.r, "g": value.g, "b": value.b, "a": value.a}
		TYPE_NIL:
			return null
		_:
			return value
