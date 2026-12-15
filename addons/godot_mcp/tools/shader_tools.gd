@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## Shader tools for Godot MCP
## Provides shader creation, editing, and visual shader operations


func get_tools() -> Array[Dictionary]:
	return [
		_definition("manage", "Create, read, write, inspect or check shader files. Pass code or a shader type to create.",
			["create", "read", "write", "validate", "get_info", "get_uniforms", "set_default"],
			{"path": "string", "code": "string", "uniform": "string", "value": {},
			"type": {"type": "string", "enum": ["spatial", "canvas_item", "particles", "sky", "fog"]}}),
		_definition("apply", "Apply a shader or preset to node_path. Create ShaderMaterial resources at save_path, edit via path, or bind material_path to a node or surface.",
			["apply", "set_param", "get_param", "list_presets", "apply_preset", "create", "get_info", "set_shader", "list_params", "assign_to_node"],
			{"node_path": "string", "shader_path": "string", "preset": "string", "param": "string",
			"value": {}, "save_to": "string", "path": "string", "material_path": "string", "surface": "integer", "save_path": "string"})
	]


func execute(tool_name: String, args: Dictionary) -> Dictionary:
	if tool_name == "manage": return _manage_file(args)
	if args.get("action") in ["create", "get_info", "set_shader", "list_params", "assign_to_node"] or (
		args.get("action") in ["get_param", "set_param"] and args.has("path") and not args.has("node_path")):
		return _execute_shader_material(args)
	return _apply_shader(args)


func _load_shader(path: String) -> Shader:
	if path.is_empty():
		return null

	if not path.begins_with("res://"):
		path = "res://" + path

	if ResourceLoader.exists(path):
		return load(path) as Shader

	return null


func _template(type: String) -> String:
	# Generate basic shader template
	var code: String
	match type:
		"spatial":
			code = """shader_type spatial;

// Uniforms
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	ALBEDO = albedo_color.rgb;
	METALLIC = metallic;
	ROUGHNESS = roughness;
}
"""
		"canvas_item":
			code = """shader_type canvas_item;

// Uniforms
uniform vec4 modulate_color : source_color = vec4(1.0);

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	COLOR = tex_color * modulate_color;
}
"""
		"particles":
			code = """shader_type particles;

uniform float spread : hint_range(0.0, 180.0) = 45.0;
uniform float initial_speed : hint_range(0.0, 100.0) = 10.0;

void start() {
	float angle = (randf() - 0.5) * spread * PI / 180.0;
	VELOCITY = vec3(sin(angle), cos(angle), 0.0) * initial_speed;
}

void process() {
	// Process particles here
}
"""
		"sky":
			code = """shader_type sky;

uniform vec3 sky_color : source_color = vec3(0.4, 0.6, 1.0);
uniform vec3 horizon_color : source_color = vec3(0.8, 0.9, 1.0);
uniform vec3 ground_color : source_color = vec3(0.3, 0.25, 0.2);

void sky() {
	float y = EYEDIR.y;
	if (y > 0.0) {
		COLOR = mix(horizon_color, sky_color, y);
	} else {
		COLOR = mix(horizon_color, ground_color, -y);
	}
}
"""
		"fog":
			code = """shader_type fog;

uniform vec4 fog_color : source_color = vec4(0.5, 0.6, 0.7, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.1;

void fog() {
	DENSITY = density;
	ALBEDO = fog_color.rgb;
}
"""
		_:
			return ""
	return code


func _read_shader(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	if not path.begins_with("res://"):
		path = "res://" + path

	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return _error("Failed to read shader: %s" % path)

	var code = file.get_as_text()
	file.close()

	return _success({
		"path": path,
		"code": code,
		"lines": code.split("\n").size(), "length": code.length()
	})


func _get_shader_info(path: String) -> Dictionary:
	var shader = _load_shader(path)
	if not shader:
		return _error("Shader not found: %s" % path)

	var code = shader.code
	var info = {
		"path": path,
		"mode": shader.get_mode()
	}

	# Parse shader type from code
	var type_match = RegEx.new()
	type_match.compile("shader_type\\s+(\\w+)")
	var result = type_match.search(code)
	if result:
		info["type"] = result.get_string(1)

	# Parse render modes
	var modes_match = RegEx.new()
	modes_match.compile("render_mode\\s+([^;]+)")
	result = modes_match.search(code)
	if result:
		info["render_modes"] = result.get_string(1).split(",")

	# Count uniforms
	var uniform_pattern = RegEx.new()
	uniform_pattern.compile("uniform\\s+")
	var matches = uniform_pattern.search_all(code)
	info["uniform_count"] = matches.size()

	# Count functions
	var func_pattern = RegEx.new()
	func_pattern.compile("void\\s+(\\w+)\\s*\\(")
	matches = func_pattern.search_all(code)
	var functions: Array[String] = []
	for m in matches:
		functions.append(m.get_string(1))
	info["functions"] = functions

	return _success(info)


func _get_shader_uniforms(path: String) -> Dictionary:
	var shader = _load_shader(path)
	if not shader:
		return _error("Shader not found: %s" % path)

	var code = shader.code
	var uniforms: Array[Dictionary] = []

	# Parse uniforms with regex
	var uniform_pattern = RegEx.new()
	uniform_pattern.compile("uniform\\s+(\\w+)\\s+(\\w+)\\s*(?::\\s*([^=;]+))?\\s*(?:=\\s*([^;]+))?")

	var matches = uniform_pattern.search_all(code)
	for m in matches:
		var uniform = {
			"type": m.get_string(1),
			"name": m.get_string(2)
		}
		if m.get_string(3):
			uniform["hint"] = m.get_string(3).strip_edges()
		if m.get_string(4):
			uniform["default"] = m.get_string(4).strip_edges()
		uniforms.append(uniform)

	return _success({
		"path": path,
		"count": uniforms.size(),
		"uniforms": uniforms
	})


func _set_uniform_default(path: String, uniform_name: String, value) -> Dictionary:
	if uniform_name.is_empty():
		return _error("Uniform name is required")

	if not path.begins_with("res://"):
		path = "res://" + path

	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return _error("Failed to read shader: %s" % path)

	var code = file.get_as_text()
	file.close()

	# Find and update the uniform
	var pattern = RegEx.new()
	pattern.compile("(uniform\\s+\\w+\\s+" + uniform_name + "\\s*(?::[^=;]+)?\\s*=\\s*)([^;]+)")

	var result = pattern.search(code)
	if not result:
		# Try without default value
		pattern.compile("(uniform\\s+\\w+\\s+" + uniform_name + "\\s*(?::[^;]+)?)(;)")
		result = pattern.search(code)
		if result:
			# Add default value
			var new_code = code.substr(0, result.get_start(2)) + " = " + str(value) + code.substr(result.get_start(2))
			code = new_code
		else:
			return _error("Uniform not found: %s" % uniform_name)
	else:
		# Replace existing default value
		code = code.substr(0, result.get_start(2)) + str(value) + code.substr(result.get_end(2))

	# Write back
	file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return _error("Failed to write shader: %s" % path)

	file.store_string(code)
	file.close()

	return _success({
		"uniform": uniform_name,
		"value": value
	}, "Uniform default updated")


# ==================== SHADER MATERIAL ====================

func _execute_shader_material(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"create":
			return _create_shader_material(args)
		"get_info":
			return _get_shader_material_info(args.get("path", ""))
		"set_shader":
			return _set_material_shader(args.get("path", ""), args.get("shader_path", ""))
		"get_param":
			return _get_shader_param(args.get("path", ""), args.get("param", ""))
		"set_param":
			return _set_shader_param(args.get("path", ""), args.get("param", ""), args.get("value"))
		"list_params":
			return _list_shader_params(args.get("path", ""))
		"assign_to_node":
			var source := str(args.get("material_path", ""))
			var material := _load_shader_material(source)
			if not material: return _error("ShaderMaterial not found: " + source)
			return _assign_node_material(args.get("node_path", ""), material, source, args.get("surface", -1))
		_:
			return _error("Unknown action: %s" % action)


func _load_shader_material(path: String) -> ShaderMaterial:
	if path.is_empty():
		return null

	if not path.begins_with("res://"):
		var node := _find_node_by_path(path)
		if node: return _node_material(node) as ShaderMaterial


	# Load from resource
	if not path.begins_with("res://"):
		path = "res://" + path

	if ResourceLoader.exists(path):
		return load(path) as ShaderMaterial

	return null


func _create_shader_material(args: Dictionary) -> Dictionary:
	var shader_path = args.get("shader_path", "")
	var save_path = args.get("save_path", "")

	var material = ShaderMaterial.new()

	# Set shader if provided
	if not shader_path.is_empty():
		var shader = _load_shader(shader_path)
		if not shader:
			return _error("Shader not found: %s" % shader_path)
		material.shader = shader

	return _store_resource(material, save_path, {"shader": shader_path if not shader_path.is_empty() else null},
		"ShaderMaterial created and saved")


func _get_shader_material_info(path: String) -> Dictionary:
	var material = _load_shader_material(path)
	if not material:
		return _error("ShaderMaterial not found: %s" % path)

	var info = {
		"path": str(material.resource_path) if material.resource_path else null,
		"shader": str(material.shader.resource_path) if material.shader and material.shader.resource_path else null
	}

	# List shader parameters
	if material.shader:
		var params = {}
		for prop in material.get_property_list():
			var prop_name = str(prop.name)
			if prop_name.begins_with("shader_parameter/"):
				var param_name = prop_name.substr(17)
				params[param_name] = _serialize_value(material.get(prop_name))
		info["parameters"] = params

	return _success(info)


func _set_material_shader(path: String, shader_path: String) -> Dictionary:
	var material = _load_shader_material(path)
	if not material:
		return _error("ShaderMaterial not found: %s" % path)

	if shader_path.is_empty():
		material.shader = null
		if _save_edited_resource(material) != OK: return _error("Could not save shader material")
		return _success({"shader": null}, "Shader removed")

	var shader = _load_shader(shader_path)
	if not shader:
		return _error("Shader not found: %s" % shader_path)

	material.shader = shader
	if _save_edited_resource(material) != OK: return _error("Could not save shader material")

	return _success({
		"shader": shader_path
	}, "Shader set")


func _get_shader_param(path: String, param: String) -> Dictionary:
	if param.is_empty():
		return _error("Parameter name is required")

	var material = _load_shader_material(path)
	if not material:
		return _error("ShaderMaterial not found: %s" % path)

	var value = material.get_shader_parameter(param)

	return _success({
		"param": param,
		"value": _serialize_value(value)
	})


func _set_shader_param(path: String, param: String, value) -> Dictionary:
	if param.is_empty():
		return _error("Parameter name is required")

	var material = _load_shader_material(path)
	if not material:
		return _error("ShaderMaterial not found: %s" % path)

	# Handle special types
	if value is Dictionary:
		if value.has("r") and value.has("g") and value.has("b"):
			value = Color(value.get("r", 1), value.get("g", 1), value.get("b", 1), value.get("a", 1))
		elif value.has("x") and value.has("y"):
			if value.has("z"):
				if value.has("w"):
					value = Vector4(value.x, value.y, value.z, value.w)
				else:
					value = Vector3(value.x, value.y, value.z)
			else:
				value = Vector2(value.x, value.y)

	# Handle texture paths
	if value is String and value.begins_with("res://"):
		var texture = load(value)
		if texture:
			value = texture

	material.set_shader_parameter(param, value)
	if _save_edited_resource(material) != OK: return _error("Could not save shader material")

	return _success({
		"param": param,
		"value": _serialize_value(material.get_shader_parameter(param))
	}, "Parameter set")


func _list_shader_params(path: String) -> Dictionary:
	var material = _load_shader_material(path)
	if not material:
		return _error("ShaderMaterial not found: %s" % path)

	if not material.shader:
		return _success({
			"count": 0,
			"parameters": [],
			"note": "No shader assigned"
		})

	var params: Array[Dictionary] = []
	for prop in material.get_property_list():
		var prop_name = str(prop.name)
		if prop_name.begins_with("shader_parameter/"):
			var param_name = prop_name.substr(17)
			params.append({
				"name": param_name,
				"type": _type_to_string(prop.type),
				"value": _serialize_value(material.get(prop_name))
			})

	return _success({
		"count": params.size(),
		"parameters": params
	})


const SHADER_PRESETS := {
	"grayscale": """shader_type canvas_item;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(g), c.a);
}
""",
	"outline": """shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(1.0);
uniform float outline_width : hint_range(0.0, 10.0) = 1.0;

void fragment() {
	vec2 ps = TEXTURE_PIXEL_SIZE * outline_width;
	vec4 c = texture(TEXTURE, UV);
	float o = 0.0;
	o += texture(TEXTURE, UV + vec2(ps.x, 0.0)).a;
	o += texture(TEXTURE, UV - vec2(ps.x, 0.0)).a;
	o += texture(TEXTURE, UV + vec2(0.0, ps.y)).a;
	o += texture(TEXTURE, UV - vec2(0.0, ps.y)).a;
	o = clamp(o, 0.0, 1.0);
	COLOR = mix(vec4(outline_color.rgb, o * outline_color.a), c, c.a);
}
""",
	"flash": """shader_type canvas_item;

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(c.rgb, flash_color.rgb, flash_amount * c.a), c.a);
}
""",
	"dissolve": """shader_type canvas_item;

uniform sampler2D noise;
uniform float threshold : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.5, 0.0, 1.0);
uniform float edge_width : hint_range(0.0, 0.2) = 0.05;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = texture(noise, UV).r;
	if (n < threshold) discard;
	if (n < threshold + edge_width) c.rgb = edge_color.rgb;
	COLOR = c;
}
""",
	"pixelate": """shader_type canvas_item;

uniform float pixel_size : hint_range(1.0, 64.0) = 8.0;

void fragment() {
	vec2 ts = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 grid = ts / pixel_size;
	vec2 uv = floor(UV * grid) / grid;
	COLOR = texture(TEXTURE, uv);
}
""",
	"tint": """shader_type canvas_item;

uniform vec4 tint_color : source_color = vec4(1.0);

void fragment() {
	COLOR = texture(TEXTURE, UV) * tint_color;
}
""",
}


func _manage_file(args: Dictionary) -> Dictionary:
	var action := str(args.get("action", ""))
	var path := str(args.get("path", ""))
	var code := str(args.get("code", ""))
	if not path.begins_with("res://"): path = "res://" + path
	if action == "read": return _read_shader(path)
	if action == "get_info": return _get_shader_info(path)
	if action == "get_uniforms": return _get_shader_uniforms(path)
	if action == "set_default": return _set_uniform_default(path, args.get("uniform", ""), args.get("value"))
	if action == "validate":
		if code == "" and FileAccess.file_exists(path): code = FileAccess.get_file_as_string(path)
		return _check_shader(code)
	if action not in ["create", "write"] or path == "res://": return _error("Expected a shader path")
	if action == "create":
		if not path.ends_with(".gdshader"): path += ".gdshader"
		if FileAccess.file_exists(path): return _error("Shader already exists")
		if code == "" and args.has("type"):
			code = _template(args.type)
			if code == "": return _error("Invalid shader type")
		if code == "": code = "shader_type canvas_item;\nvoid fragment() {\n\tCOLOR = texture(TEXTURE, UV);\n}\n"
	if path.get_extension() not in ["gdshader", "gdshaderinc"] or code.is_empty(): return _error("Invalid shader path or code")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file: return _error("Cannot write shader")
	file.store_string(code)
	file.close()
	if _get_filesystem(): _get_filesystem().update_file(path)
	return _success({"path": path, "lines": code.split("\n").size(), "length": code.length(), "type": args.get("type", "canvas_item"), "validation": _check_shader(code).data})


func _check_shader(code: String) -> Dictionary:
	var depth := 0
	for c in code:
		if c == "{": depth += 1
		if c == "}": depth -= 1
		if depth < 0: break
	var data := {"valid": depth == 0 and "shader_type" in code, "has_shader_type": "shader_type" in code,
		"braces_balanced": depth == 0, "note": "Text check only. Check compilation in the running game."}
	return _success(data) if data.valid else _error("Invalid shader type or braces", data)


func _apply_shader(args: Dictionary) -> Dictionary:
	var action := str(args.get("action", ""))
	if action == "list_presets": return _success({"presets": SHADER_PRESETS.keys(), "count": SHADER_PRESETS.size()})
	var path := str(args.get("node_path", ""))
	var node := _find_node_by_path(path)
	if not (node is CanvasItem or node is GeometryInstance3D): return _error("Expected CanvasItem or GeometryInstance3D")
	var prop := "material" if node is CanvasItem else "material_override"
	var data := {"node": path, "slot": "CanvasItem.material" if node is CanvasItem else "GeometryInstance3D.material_override"}
	if action in ["get_param", "set_param"]:
		var material := node.get(prop) as ShaderMaterial
		var param := str(args.get("param", ""))
		if not material or param.is_empty(): return _error("Expected a ShaderMaterial and param")
		var value = material.get_shader_parameter(param)
		if action == "set_param":
			if not args.has("value"): return _error("Missing value")
			value = _deserialize_value(args.value, value)
			material.set_shader_parameter(param, value)
			if _save_edited_resource(material) != OK: return _error("Could not save shader material")
		data.merge({"param": param, "value": _serialize_value(value)})
		return _success(data)
	var shader: Shader
	if action == "apply_preset":
		if not SHADER_PRESETS.has(args.get("preset")): return _error("Unknown shader preset")
		shader = Shader.new()
		shader.code = SHADER_PRESETS[args.preset]
		data.preset = args.preset
		var save_to := str(args.get("save_to", ""))
		if save_to != "":
			if not save_to.begins_with("res://"): save_to = "res://" + save_to
			if save_to.get_extension() not in ["gdshader", "gdshaderinc"]: return _error("Expected .gdshader or .gdshaderinc")
			DirAccess.make_dir_recursive_absolute(save_to.get_base_dir())
			var file := FileAccess.open(save_to, FileAccess.WRITE)
			if not file: return _error("Failed to save preset")
			file.store_string(shader.code)
			file.close()
			shader.take_over_path(save_to)
			if _get_filesystem(): _get_filesystem().update_file(save_to)
			data.saved_to = save_to
	elif action == "apply":
		data.shader = str(args.get("shader_path", ""))
		if not data.shader.begins_with("res://"): data.shader = "res://" + data.shader
		if ResourceLoader.exists(data.shader): shader = load(data.shader) as Shader
	if not shader: return _error("Shader not found")
	var material := ShaderMaterial.new()
	material.shader = shader
	node.set(prop, material)
	return _success(data)
