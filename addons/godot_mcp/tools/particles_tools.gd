@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"


func get_tools() -> Array[Dictionary]:
	return [
		_definition("manage", "Create GPU/CPU emitters, inspect, restart or configure them with props. GPU presets include fire, smoke, explosion, sparkle, rain and magic.",
			["create", "set_preset", "configure", "list_presets", "get_info", "restart", "set_draw_order", "convert_to_cpu"],
			{"parent_path": "string", "node_path": "string", "name": "string", "dim": "string", "preset": "string",
			"props": "object", "cpu": "boolean", "draw_order": "string"}),
		_definition("material", "Create or edit a ParticleProcessMaterial for a GPU emitter. Use min/max for ranges.",
			["create", "get_info", "set_direction", "set_spread", "set_gravity", "set_velocity", "set_angular_velocity",
			"set_orbit_velocity", "set_linear_accel", "set_radial_accel", "set_tangential_accel", "set_damping", "set_scale",
			"set_color", "set_color_ramp", "set_emission_shape", "set_emission_sphere", "set_emission_box"],
			{"node_path": "string", "direction": "object", "spread": "number", "gravity": "object", "min": "number",
			"max": "number", "color": "object", "colors": {"type": "array", "items": {"type": "object"}, "minItems": 2}, "shape": "string", "radius": "number", "extents": "object"})
	]


func execute(key: String, args: Dictionary) -> Dictionary:
	if key == "material": return _execute_particle_material(args)
	var path := str(args.get("node_path", ""))
	match args.get("action"):
		"get_info": return _get_particles_info(path)
		"restart": return _restart_particles(path)
		"set_draw_order": return _set_draw_order(path, args.get("draw_order", "index"))
		"convert_to_cpu": return _convert_to_cpu(path)
	var action = args.get("action")
	if action == "list_presets": return _success({"presets": PRESETS.keys(), "count": PRESETS.size()})
	if action == "create":
		var emitter := "CPUParticles" if args.get("cpu", false) else "GPUParticles"
		return _create_child(emitter + ("3D" if args.get("dim") == "3d" else "2D"), args)
	var node := _find_node_by_path(args.get("node_path", ""))
	if node is CPUParticles2D or node is CPUParticles3D:
		if action != "configure" or not args.get("props") is Dictionary: return _error("CPU emitters require configure with props")
		return _success({"node": path, "applied": _configure(node, args.props).size()})
	if not (node is GPUParticles2D or node is GPUParticles3D): return _error("Expected a particle emitter")
	if action == "set_preset":
		var preset = PRESETS.get(args.get("preset"))
		if not preset: return _error("Unknown preset")
		var mat := ParticleProcessMaterial.new()
		_configure(mat, preset.material)
		node.process_material = mat
		_configure(node, preset.node)
		return _success({"node": args.node_path, "preset": args.preset})
	if action != "configure" or not args.get("props") is Dictionary: return _error("Expected props")
	var props: Dictionary = args.props.duplicate()
	if props.get("process_material") is String:
		var resource := str(props.process_material)
		if not ResourceLoader.exists(resource): return _error("Process material not found")
		props.process_material = load(resource)
		if not props.process_material is Material: return _error("Expected a material")
	var applied := _configure(node, props)
	for field in applied: props.erase(field)
	if not props.is_empty():
		if not node.process_material: node.process_material = ParticleProcessMaterial.new()
		applied.append_array(_configure(node.process_material, props))
	return _success({"node": args.node_path, "applied": applied.size()})


const PRESETS := {
	"fire": {
		"node": {
			"amount": 32,
			"lifetime": 0.8,
			"one_shot": false,
			"explosiveness": 0.0,
			"emitting": true
		},
		"material": {
			"gravity": Vector3(0, -120, 0),
			"direction": Vector3(0, -1, 0),
			"spread": 25.0,
			"initial_velocity_min": 20.0,
			"initial_velocity_max": 50.0,
			"scale_min": 2.0,
			"scale_max": 4.0,
			"color": Color(1.0, 0.55, 0.15, 1.0)
		},
	},
	"smoke": {
		"node": {
			"amount": 24,
			"lifetime": 2.5,
			"one_shot": false,
			"explosiveness": 0.0,
			"emitting": true
		},
		"material": {
			"gravity": Vector3(0, -30, 0),
			"direction": Vector3(0, -1, 0),
			"spread": 20.0,
			"initial_velocity_min": 10.0,
			"initial_velocity_max": 25.0,
			"scale_min": 3.0,
			"scale_max": 6.0,
			"damping_min": 5.0,
			"damping_max": 10.0,
			"color": Color(0.5, 0.5, 0.5, 0.6)
		},
	},
	"explosion": {
		"node": {
			"amount": 64,
			"lifetime": 0.6,
			"one_shot": true,
			"explosiveness": 0.95,
			"emitting": true
		},
		"material": {
			"gravity": Vector3(0, 0, 0),
			"spread": 180.0,
			"initial_velocity_min": 120.0,
			"initial_velocity_max": 260.0,
			"scale_min": 2.0,
			"scale_max": 5.0,
			"damping_min": 40.0,
			"damping_max": 80.0,
			"color": Color(1.0, 0.8, 0.2, 1.0)
		},
	},
	"sparkle": {
		"node": {
			"amount": 40,
			"lifetime": 1.2,
			"one_shot": false,
			"explosiveness": 0.1,
			"emitting": true
		},
		"material": {
			"gravity": Vector3(0, 20, 0),
			"spread": 180.0,
			"initial_velocity_min": 10.0,
			"initial_velocity_max": 40.0,
			"scale_min": 0.5,
			"scale_max": 1.5,
			"color": Color(1.0, 1.0, 0.7, 1.0),
			"hue_variation_min": -0.2,
			"hue_variation_max": 0.2
		},
	},
	"rain": {
		"node": {
			"amount": 100,
			"lifetime": 1.0,
			"one_shot": false,
			"explosiveness": 0.0,
			"emitting": true
		},
		"material": {
			"gravity": Vector3(0, 600, 0),
			"direction": Vector3(0, 1, 0),
			"spread": 3.0,
			"initial_velocity_min": 200.0,
			"initial_velocity_max": 300.0,
			"scale_min": 0.5,
			"scale_max": 1.0,
			"color": Color(0.6, 0.7, 1.0, 0.7)
		},
	},
	"magic": {
		"node": {
			"amount": 48,
			"lifetime": 1.5,
			"one_shot": false,
			"explosiveness": 0.0,
			"emitting": true
		},
		"material": {
			"gravity": Vector3(0, -40, 0),
			"spread": 180.0,
			"initial_velocity_min": 15.0,
			"initial_velocity_max": 45.0,
			"scale_min": 1.0,
			"scale_max": 2.5,
			"color": Color(0.6, 0.4, 1.0, 1.0),
			"hue_variation_min": -0.3,
			"hue_variation_max": 0.3
		},
	},
}


func _get_particles_info(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	var info = {
		"path": path,
		"type": node.get_class()
	}

	if node is GPUParticles2D or node is GPUParticles3D:
		info["emitting"] = node.emitting
		info["amount"] = node.amount
		info["lifetime"] = node.lifetime
		info["one_shot"] = node.one_shot
		info["preprocess"] = node.preprocess
		info["speed_scale"] = node.speed_scale
		info["explosiveness"] = node.explosiveness
		info["randomness"] = node.randomness
		info["fixed_fps"] = node.fixed_fps
		info["interpolate"] = node.interpolate
		info["has_process_material"] = node.process_material != null
		info["has_draw_passes"] = node.draw_passes > 0 if node is GPUParticles3D else (node.texture != null)
	elif node is CPUParticles2D or node is CPUParticles3D:
		info["emitting"] = node.emitting
		info["amount"] = node.amount
		info["lifetime"] = node.lifetime
		info["one_shot"] = node.one_shot
		info["preprocess"] = node.preprocess
		info["speed_scale"] = node.speed_scale
		info["explosiveness"] = node.explosiveness
		info["randomness"] = node.randomness
		info["direction"] = _serialize_value(node.direction)
		info["spread"] = node.spread
		info["gravity"] = _serialize_value(node.gravity)
	else:
		return _error("Node is not a particle emitter")

	return _success(info)


func _restart_particles(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	if node is GPUParticles2D or node is GPUParticles3D or node is CPUParticles2D or node is CPUParticles3D:
		node.restart()
		return _success({"path": path}, "Particles restarted")

	return _error("Node is not a particle emitter")


func _set_draw_order(path: String, order: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	if node is GPUParticles3D:
		match order:
			"index":
				node.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
			"lifetime":
				node.draw_order = GPUParticles3D.DRAW_ORDER_LIFETIME
			"reverse_lifetime":
				node.draw_order = GPUParticles3D.DRAW_ORDER_REVERSE_LIFETIME
			"view_depth":
				node.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	elif node is GPUParticles2D:
		match order:
			"index":
				node.draw_order = GPUParticles2D.DRAW_ORDER_INDEX
			"lifetime":
				node.draw_order = GPUParticles2D.DRAW_ORDER_LIFETIME
			"reverse_lifetime":
				node.draw_order = GPUParticles2D.DRAW_ORDER_REVERSE_LIFETIME
	else:
		return _error("Draw order only available for GPUParticles")

	return _success({
		"path": path,
		"draw_order": order
	}, "Draw order set")


func _convert_to_cpu(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	if node is GPUParticles3D:
		var cpu = CPUParticles3D.new()
		cpu.name = node.name + "_CPU"
		cpu.convert_from_particles(node)
		node.get_parent().add_child(cpu)
		cpu.owner = _get_edited_scene_root()
		cpu.global_transform = node.global_transform
		return _success({
			"original": path,
			"cpu_path": _get_scene_path(cpu)
		}, "Converted to CPUParticles3D")
	elif node is GPUParticles2D:
		var cpu = CPUParticles2D.new()
		cpu.name = node.name + "_CPU"
		cpu.convert_from_particles(node)
		node.get_parent().add_child(cpu)
		cpu.owner = _get_edited_scene_root()
		cpu.global_transform = node.global_transform
		return _success({
			"original": path,
			"cpu_path": _get_scene_path(cpu)
		}, "Converted to CPUParticles2D")

	return _error("Node is not a GPUParticles node")


func _execute_particle_material(args: Dictionary) -> Dictionary:
	var action = args.get("action", "")

	match action:
		"create":
			return _create_particle_material(args.get("node_path", ""))
		"get_info":
			return _get_material_info(args.get("node_path", ""))
		"set_direction":
			return _set_material_direction(args.get("node_path", ""), args.get("direction", {}))
		"set_spread":
			return _set_material_property(args.get("node_path", ""), "spread", args.get("spread", 45.0))
		"set_gravity":
			return _set_material_gravity(args.get("node_path", ""), args.get("gravity", {}))
		"set_velocity":
			return _set_material_velocity(args.get("node_path", ""), args.get("min", 0), args.get("max", 0))
		"set_angular_velocity":
			return _set_material_range(args.get("node_path", ""), "angular_velocity", args.get("min", 0), args.get("max", 0))
		"set_orbit_velocity":
			return _set_material_range(args.get("node_path", ""), "orbit_velocity", args.get("min", 0), args.get("max", 0))
		"set_linear_accel":
			return _set_material_range(args.get("node_path", ""), "linear_accel", args.get("min", 0), args.get("max", 0))
		"set_radial_accel":
			return _set_material_range(args.get("node_path", ""), "radial_accel", args.get("min", 0), args.get("max", 0))
		"set_tangential_accel":
			return _set_material_range(args.get("node_path", ""), "tangential_accel", args.get("min", 0), args.get("max", 0))
		"set_damping":
			return _set_material_range(args.get("node_path", ""), "damping", args.get("min", 0), args.get("max", 0))
		"set_scale":
			return _set_material_range(args.get("node_path", ""), "scale", args.get("min", 1), args.get("max", 1))
		"set_color":
			return _set_material_color(args.get("node_path", ""), args.get("color", {}))
		"set_color_ramp":
			var mat = _get_process_material(args.get("node_path", ""))
			if not mat is ParticleProcessMaterial or not args.get("colors") is Array or args.colors.size() < 2:
				return _error("Expected a ParticleProcessMaterial and at least two colors")
			var gradient := Gradient.new()
			gradient.remove_point(1)
			for i in args.colors.size():
				var color = _deserialize_value(args.colors[i], Color.WHITE)
				if not color is Color: return _error("Expected color values")
				if i == 0: gradient.set_color(0, color)
				else: gradient.add_point(float(i) / (args.colors.size() - 1), color)
			var ramp := GradientTexture1D.new()
			ramp.gradient = gradient
			mat.color_ramp = ramp
			return _success({"colors": args.colors.size()})
		"set_emission_shape":
			return _set_emission_shape(args.get("node_path", ""), args.get("shape", "point"))
		"set_emission_sphere":
			return _set_emission_sphere(args.get("node_path", ""), args.get("radius", 1.0))
		"set_emission_box":
			return _set_emission_box(args.get("node_path", ""), args.get("extents", {}))
		_:
			return _error("Unknown action: %s" % action)


func _get_process_material(path: String):
	var node = _find_node_by_path(path)
	if not node:
		return null

	if node is GPUParticles2D or node is GPUParticles3D:
		return node.process_material
	return null


func _create_particle_material(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	if not (node is GPUParticles2D or node is GPUParticles3D):
		return _error("Node is not a GPUParticles node")

	var material = ParticleProcessMaterial.new()
	node.process_material = material

	return _success({
		"path": path,
		"material_type": "ParticleProcessMaterial"
	}, "Particle material created")


func _get_material_info(path: String) -> Dictionary:
	if path.is_empty():
		return _error("Path is required")

	var material = _get_process_material(path)
	if not material:
		# Check if it's a CPUParticles node
		var node = _find_node_by_path(path)
		if node is CPUParticles2D or node is CPUParticles3D:
			return _success({
				"path": path,
				"type": "CPUParticles (no separate material)",
				"direction": _serialize_value(node.direction),
				"spread": node.spread,
				"gravity": _serialize_value(node.gravity),
				"initial_velocity_min": node.initial_velocity_min,
				"initial_velocity_max": node.initial_velocity_max,
				"scale_amount_min": node.scale_amount_min,
				"scale_amount_max": node.scale_amount_max,
				"color": _serialize_value(node.color)
			})
		return _error("No process material found")

	return _success({
		"path": path,
		"type": "ParticleProcessMaterial",
		"direction": _serialize_value(material.direction),
		"spread": material.spread,
		"flatness": material.flatness,
		"gravity": _serialize_value(material.gravity),
		"initial_velocity_min": material.initial_velocity_min,
		"initial_velocity_max": material.initial_velocity_max,
		"angular_velocity_min": material.angular_velocity_min,
		"angular_velocity_max": material.angular_velocity_max,
		"scale_min": material.scale_min,
		"scale_max": material.scale_max,
		"color": _serialize_value(material.color),
		"emission_shape": material.emission_shape
	})


func _set_material_direction(path: String, direction: Dictionary) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	var dir = Vector3(direction.get("x", 0), direction.get("y", 1), direction.get("z", 0))

	if node is GPUParticles2D or node is GPUParticles3D:
		if node.process_material:
			node.process_material.direction = dir
	elif node is CPUParticles2D or node is CPUParticles3D:
		node.direction = dir
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"direction": _serialize_value(dir)
	}, "Direction set")


func _set_material_property(path: String, property: String, value) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	if node is GPUParticles2D or node is GPUParticles3D:
		if node.process_material and property in node.process_material:
			node.process_material.set(property, value)
		else:
			return _error("Property not found in material: %s" % property)
	elif node is CPUParticles2D or node is CPUParticles3D:
		if property in node:
			node.set(property, value)
		else:
			return _error("Property not found: %s" % property)
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"property": property,
		"value": value
	}, "Property set")


func _set_material_gravity(path: String, gravity: Dictionary) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	var grav = Vector3(gravity.get("x", 0), gravity.get("y", -9.8), gravity.get("z", 0))

	if node is GPUParticles2D or node is GPUParticles3D:
		if node.process_material:
			node.process_material.gravity = grav
	elif node is CPUParticles2D or node is CPUParticles3D:
		node.gravity = grav
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"gravity": _serialize_value(grav)
	}, "Gravity set")


func _set_material_velocity(path: String, min_val: float, max_val: float) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	if node is GPUParticles2D or node is GPUParticles3D:
		if node.process_material:
			node.process_material.initial_velocity_min = min_val
			node.process_material.initial_velocity_max = max_val
	elif node is CPUParticles2D or node is CPUParticles3D:
		node.initial_velocity_min = min_val
		node.initial_velocity_max = max_val
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"velocity_min": min_val,
		"velocity_max": max_val
	}, "Velocity set")


func _set_material_range(path: String, property: String, min_val: float, max_val: float) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	var min_prop = property + "_min"
	var max_prop = property + "_max"

	# Handle scale special case
	if property == "scale":
		min_prop = "scale_amount_min" if (node is CPUParticles2D or node is CPUParticles3D) else "scale_min"
		max_prop = "scale_amount_max" if (node is CPUParticles2D or node is CPUParticles3D) else "scale_max"

	if node is GPUParticles2D or node is GPUParticles3D:
		if node.process_material:
			if min_prop in node.process_material:
				node.process_material.set(min_prop, min_val)
				node.process_material.set(max_prop, max_val)
			else:
				return _error("Property not found: %s" % property)
	elif node is CPUParticles2D or node is CPUParticles3D:
		if min_prop in node:
			node.set(min_prop, min_val)
			node.set(max_prop, max_val)
		else:
			return _error("Property not found: %s" % property)
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"property": property,
		"min": min_val,
		"max": max_val
	}, "%s range set" % property.capitalize())


func _set_material_color(path: String, color_dict: Dictionary) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	var color = Color(
		color_dict.get("r", 1.0),
		color_dict.get("g", 1.0),
		color_dict.get("b", 1.0),
		color_dict.get("a", 1.0)
	)

	if node is GPUParticles2D or node is GPUParticles3D:
		if node.process_material:
			node.process_material.color = color
	elif node is CPUParticles2D or node is CPUParticles3D:
		node.color = color
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"color": _serialize_value(color)
	}, "Color set")


func _set_emission_shape(path: String, shape: String) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	var shape_enum: int

	if node is GPUParticles2D or node is GPUParticles3D:
		if not node.process_material:
			return _error("No process material")

		match shape:
			"point":
				shape_enum = ParticleProcessMaterial.EMISSION_SHAPE_POINT
			"sphere":
				shape_enum = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			"sphere_surface":
				shape_enum = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
			"box":
				shape_enum = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			"ring":
				shape_enum = ParticleProcessMaterial.EMISSION_SHAPE_RING
			_:
				return _error("Unknown shape: %s" % shape)

		node.process_material.emission_shape = shape_enum
	elif node is CPUParticles2D or node is CPUParticles3D:
		match shape:
			"point":
				shape_enum = CPUParticles3D.EMISSION_SHAPE_POINT if node is CPUParticles3D else CPUParticles2D.EMISSION_SHAPE_POINT
			"sphere":
				shape_enum = CPUParticles3D.EMISSION_SHAPE_SPHERE if node is CPUParticles3D else CPUParticles2D.EMISSION_SHAPE_SPHERE
			"sphere_surface":
				shape_enum = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE if node is CPUParticles3D else CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
			"box":
				shape_enum = CPUParticles3D.EMISSION_SHAPE_BOX if node is CPUParticles3D else CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			"ring":
				shape_enum = CPUParticles3D.EMISSION_SHAPE_RING if node is CPUParticles3D else CPUParticles2D.EMISSION_SHAPE_POINTS
			_:
				return _error("Unknown shape: %s" % shape)

		node.emission_shape = shape_enum
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"shape": shape
	}, "Emission shape set")


func _set_emission_sphere(path: String, radius: float) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	if node is GPUParticles2D or node is GPUParticles3D:
		if not node.process_material:
			return _error("No process material")
		node.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		node.process_material.emission_sphere_radius = radius
	elif node is CPUParticles2D or node is CPUParticles3D:
		if node is CPUParticles3D:
			node.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		else:
			node.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		node.emission_sphere_radius = radius
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"shape": "sphere",
		"radius": radius
	}, "Sphere emission set")


func _set_emission_box(path: String, extents: Dictionary) -> Dictionary:
	var node = _find_node_by_path(path)
	if not node:
		return _error("Node not found: %s" % path)

	var ext = Vector3(extents.get("x", 1), extents.get("y", 1), extents.get("z", 1))

	if node is GPUParticles2D or node is GPUParticles3D:
		if not node.process_material:
			return _error("No process material")
		node.process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		node.process_material.emission_box_extents = ext
	elif node is CPUParticles3D:
		node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		node.emission_box_extents = ext
	elif node is CPUParticles2D:
		node.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		node.emission_rect_extents = Vector2(ext.x, ext.y)
	else:
		return _error("Node is not a particle emitter")

	return _success({
		"path": path,
		"shape": "box",
		"extents": _serialize_value(ext)
	}, "Box emission set")
