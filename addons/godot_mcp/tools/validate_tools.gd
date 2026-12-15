@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

## Scene structural and layout linter.
## Walks the scene tree and emits categorized findings.

const ALL_CHECKS := [
	"missing_scripts",
	"broken_node_paths",
	"dangling_signals",
	"off_viewport",
	"container_anchor_misuse",
	"anti_patterns"
]

const ACTION_SPECS := {
	"validate": {
		"required": [],
		"optional": ["root_path", "checks", "severity_min"],
		"enum": {
			"severity_min": ["info", "warning", "error"]
		}
	}
}


func get_tools() -> Array[Dictionary]:
	return [{
		"name": "scene",
		"description": """VALIDATE_SCENE: Lint the current scene for structural and layout issues.

Six check categories (run all by default):
- missing_scripts        Node has script reference but file doesn't exist
- broken_node_paths      Property of type NodePath points to nonexistent node
- dangling_signals       Persistent signal connections to freed/missing targets
- off_viewport           Control nodes whose rect lies fully outside viewport
- container_anchor_misuse Container child has non-default anchors (will be ignored)
- anti_patterns          Common Godot 4 mistakes:
                           - Node2D children of Control (or vice versa)
                           - RigidBody{2D,3D} with no CollisionShape child
                           - AnimationPlayer with no animations

Filter via:
- root_path:    Subtree to check (default: scene root)
- checks:       Array of category names (default: all)
- severity_min: Suppress findings below "info"|"warning"|"error" (default info)

Returns:
{
  "summary": {"errors": N, "warnings": N, "info": N},
  "findings": [
    {"severity":"error", "category":"missing_scripts",
     "node":"/root/Main/Player", "message":"...",
     "fix_hint":"..."}
  ]
}""",
		"inputSchema": {
			"type": "object",
			"properties": {
				"action": {"type": "string", "enum": ["validate"]},
				"root_path": {"type": "string"},
				"checks": {"type": "array", "items": {"type": "string"}},
				"severity_min": {"type": "string", "enum": ["info","warning","error"]}
			},
			"required": ["action"]
		}
	}]


func _run(tool_name: String, args: Dictionary, ctx) -> Dictionary:
	if tool_name != "scene":
		return _error("Unknown tool: %s" % tool_name)
	return _execute_validate(args, ctx)


func _execute_validate(args: Dictionary, ctx) -> Dictionary:
	var scene_root := _get_edited_scene_root()
	if scene_root == null:
		return _error("No scene currently open")

	var root: Node = scene_root
	var root_path := str(args.get("root_path", ""))
	if root_path != "" and root_path != "/" and root_path != "/root":
		root = _find_node_by_path(root_path)
		if root == null:
			return _error("Validation root not found: %s" % root_path)

	var checks: Array = args.get("checks", ALL_CHECKS)
	if not (checks is Array) or checks.is_empty():
		checks = ALL_CHECKS
	var severity_min := str(args.get("severity_min", "info"))
	var sev_threshold: int = _severity_rank(severity_min)

	var findings: Array = []
	_walk(root, scene_root, checks, findings)

	# Filter by severity
	var filtered: Array = []
	for f in findings:
		if _severity_rank(str(f.severity)) >= sev_threshold:
			filtered.append(f)

	var summary := {"errors": 0, "warnings": 0, "info": 0}
	for f in filtered:
		match str(f.severity):
			"error":   summary.errors += 1
			"warning": summary.warnings += 1
			"info":    summary.info += 1

	return _success({
		"summary": summary,
		"findings": filtered,
		"checks_run": checks,
		"root": _get_scene_path(root) if root.is_inside_tree() else ""
	}, "%d findings (%d errors, %d warnings, %d info)" % [
		filtered.size(), summary.errors, summary.warnings, summary.info
	])


func _walk(node: Node, scene_root: Node, checks: Array, findings: Array) -> void:
	if "missing_scripts" in checks:
		_check_missing_scripts(node, findings)
	if "broken_node_paths" in checks:
		_check_broken_node_paths(node, scene_root, findings)
	if "dangling_signals" in checks:
		_check_dangling_signals(node, findings)
	if "off_viewport" in checks:
		_check_off_viewport(node, findings)
	if "container_anchor_misuse" in checks:
		_check_container_anchor_misuse(node, findings)
	if "anti_patterns" in checks:
		_check_anti_patterns(node, findings)

	for child in node.get_children():
		_walk(child, scene_root, checks, findings)


# ----------------------------------------------------------------------------
# Individual checks
# ----------------------------------------------------------------------------

func _check_missing_scripts(node: Node, findings: Array) -> void:
	var script := node.get_script()
	if script == null:
		return
	var path = script.resource_path
	if path == "" or ResourceLoader.exists(path):
		return
	findings.append(_finding("error", "missing_scripts", node,
		"Script reference '%s' does not exist" % path,
		"Re-attach the script or remove the reference"))


func _check_broken_node_paths(node: Node, scene_root: Node, findings: Array) -> void:
	for prop in node.get_property_list():
		if int(prop.type) != TYPE_NODE_PATH:
			continue
		# Skip read-only / internal
		var usage := int(prop.usage)
		if not (usage & PROPERTY_USAGE_EDITOR):
			continue
		var np: NodePath = node.get(prop.name)
		if np.is_empty():
			continue
		var resolved = node.get_node_or_null(np)
		if resolved == null:
			resolved = scene_root.get_node_or_null(np)
		if resolved == null:
			findings.append(_finding("warning", "broken_node_paths", node,
				"Property '%s' = NodePath('%s') resolves to null" % [prop.name, str(np)],
				"Update the path or clear the property"))


func _check_dangling_signals(node: Node, findings: Array) -> void:
	for sig in node.get_signal_list():
		var conns: Array = node.get_signal_connection_list(sig.name)
		for c in conns:
			var callable: Callable = c.get("callable", Callable())
			var target = callable.get_object()
			if target == null or not is_instance_valid(target):
				findings.append(_finding("warning", "dangling_signals", node,
					"Signal '%s' connects to a freed object" % sig.name,
					"Disconnect the signal or recreate the target"))


func _check_off_viewport(node: Node, findings: Array) -> void:
	if not (node is Control):
		return
	if not node.is_inside_tree() or not node.is_visible_in_tree():
		return
	var ei = _get_editor_interface()
	if ei == null:
		return
	var rect: Rect2 = node.get_global_rect()
	var vp_rect: Rect2 = node.get_viewport_rect()
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	if not vp_rect.intersects(rect):
		findings.append(_finding("info", "off_viewport", node,
			"Control rect %s is outside viewport %s" % [rect, vp_rect],
			"Check anchors_preset or container layout"))


func _check_container_anchor_misuse(node: Node, findings: Array) -> void:
	if not (node is Control):
		return
	var parent := node.get_parent()
	if parent == null or not (parent is Container):
		return
	# TabContainer assigns full-rect anchors to its active page during layout.
	if (parent is TabContainer and node.anchor_left == 0.0 and node.anchor_top == 0.0
			and node.anchor_right == 1.0 and node.anchor_bottom == 1.0):
		return
	# Container manages layout — non-default anchors silently ignored.
	# Defaults: anchor_left=0, anchor_top=0, anchor_right=0, anchor_bottom=0
	var off_default: bool = node.anchor_left != 0.0 or node.anchor_top != 0.0 \
		or node.anchor_right != 0.0 or node.anchor_bottom != 0.0
	if off_default:
		findings.append(_finding("warning", "container_anchor_misuse", node,
			"Anchors set on child of %s — Container manages layout, anchors are ignored" % parent.get_class(),
			"Remove anchors or use size_flags_horizontal / size_flags_vertical instead"))


func _check_anti_patterns(node: Node, findings: Array) -> void:
	# Node2D <-> Control mixing
	var parent := node.get_parent()
	if parent != null:
		if (node is Node2D) and (parent is Control):
			findings.append(_finding("warning", "anti_patterns", node,
				"Node2D child of Control — coordinate spaces don't mix",
				"Wrap Node2D in a SubViewportContainer or move to a Node2D parent"))
		elif (node is Control) and (parent is Node2D):
			findings.append(_finding("warning", "anti_patterns", node,
				"Control child of Node2D — Control won't anchor to a 2D parent",
				"Move under a CanvasLayer or Control parent"))

	# RigidBody* without CollisionShape
	if node is RigidBody2D or node is StaticBody2D or node is CharacterBody2D \
	   or node is Area2D:
		var has_shape := false
		for child in node.get_children():
			if child is CollisionShape2D or child is CollisionPolygon2D:
				has_shape = true
				break
		if not has_shape:
			findings.append(_finding("warning", "anti_patterns", node,
				"%s has no CollisionShape2D / CollisionPolygon2D child" % node.get_class(),
				"Add a CollisionShape2D child with a Shape2D resource"))

	if node is RigidBody3D or node is StaticBody3D or node is CharacterBody3D \
	   or node is Area3D:
		var has_shape3 := false
		for child in node.get_children():
			if child is CollisionShape3D or child is CollisionPolygon3D:
				has_shape3 = true
				break
		if not has_shape3:
			findings.append(_finding("warning", "anti_patterns", node,
				"%s has no CollisionShape3D child" % node.get_class(),
				"Add a CollisionShape3D child with a Shape3D resource"))

	# AnimationPlayer with no animations
	if node is AnimationPlayer:
		if node.get_animation_list().size() == 0:
			findings.append(_finding("info", "anti_patterns", node,
				"AnimationPlayer has no animations",
				"Add at least one animation via animation_* tools"))


# ----------------------------------------------------------------------------
# Helpers
# ----------------------------------------------------------------------------

func _finding(severity: String, category: String, node: Node, message: String, fix_hint: String) -> Dictionary:
	return {
		"severity": severity,
		"category": category,
		"node": _get_scene_path(node) if node.is_inside_tree() else str(node.name),
		"node_class": node.get_class(),
		"message": message,
		"fix_hint": fix_hint
	}


func _severity_rank(s: String) -> int:
	match s:
		"info": return 0
		"warning": return 1
		"error": return 2
		_: return 0
