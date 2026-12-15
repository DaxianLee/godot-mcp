@tool
extends RefCounted
class_name MCPNodeResolver

const MCPRequestContext = preload("res://addons/godot_mcp/core/request_context.gd")

## Three-tier node resolution:
##   1. Exact NodePath via scene_root.get_node_or_null(path)
##   2. instance_id (int) via instance_from_id() + tree validation
##   3. Fuzzy name match across the scene tree (Levenshtein + token containment)
##
## Returns:
##   {
##     node: Node|null,
##     source: "path"|"instance_id"|"fuzzy"|null,
##     hints: Array[String],
##     candidates: Array[Dictionary]   # only set when fuzzy fails
##   }

const FUZZY_HIT_SCORE := 90
const FUZZY_GAP_REQUIRED := 30
const MAX_CANDIDATES := 5

const Fuzzy = preload("res://addons/godot_mcp/utils/fuzzy.gd")


## Resolve a target node from args. Recognized fields:
##   args.path | args.node_path | args.target
##   args.instance_id
##   args.name
static func resolve(args: Dictionary, ctx: MCPRequestContext) -> Dictionary:
	var scene_root := _get_scene_root()
	if scene_root == null:
		return {
			"node": null,
			"source": null,
			"hints": ["No scene currently open in editor"],
			"candidates": []
		}

	# Strategy 1: explicit path
	var path_value = _first_present(args, ["path", "node_path", "target"])
	if path_value is String and path_value != "":
		var by_path := scene_root.get_node_or_null(NodePath(path_value))
		if by_path == null and not path_value.begins_with("/"):
			# Try as relative from scene_root
			by_path = scene_root.get_node_or_null(NodePath(path_value))
		if by_path != null:
			return {"node": by_path, "source": "path", "hints": [], "candidates": []}
		# Path provided but not found — fall through to fuzzy with the path's last segment
		var leaf := str(path_value).get_file()
		if leaf == "":
			leaf = str(path_value).split("/")[-1]
		return _fuzzy_with_fallback(leaf, scene_root, ctx, "Path '%s' not found" % path_value)

	# Strategy 2: instance_id
	if args.has("instance_id"):
		var id_val = args["instance_id"]
		if id_val is int or id_val is float:
			var obj := instance_from_id(int(id_val))
			if obj is Node and obj.is_inside_tree():
				return {"node": obj, "source": "instance_id", "hints": [], "candidates": []}
			return {
				"node": null,
				"source": null,
				"hints": ["instance_id %d does not refer to a live tree node" % int(id_val)],
				"candidates": []
			}

	# Strategy 3: fuzzy name
	var name_value = _first_present(args, ["name", "node_name"])
	if name_value is String and name_value != "":
		return _fuzzy_with_fallback(name_value, scene_root, ctx, "")

	return {
		"node": null,
		"source": null,
		"hints": ["Provide one of: path, instance_id, name"],
		"candidates": []
	}


## Resolve parent node — same as resolve but uses parent_path/parent_name fields.
## Defaults to scene root if no parent specified.
static func resolve_parent(args: Dictionary, ctx: MCPRequestContext) -> Dictionary:
	var scene_root := _get_scene_root()
	if scene_root == null:
		return {
			"node": null,
			"source": null,
			"hints": ["No scene currently open"],
			"candidates": []
		}

	var path_value = _first_present(args, ["parent_path", "parent"])
	if path_value is String and path_value != "":
		var by_path := scene_root.get_node_or_null(NodePath(path_value))
		if by_path != null:
			return {"node": by_path, "source": "path", "hints": [], "candidates": []}
		return _fuzzy_with_fallback(str(path_value).get_file(), scene_root, ctx,
			"Parent path '%s' not found" % path_value)

	var name_value = _first_present(args, ["parent_name"])
	if name_value is String and name_value != "":
		return _fuzzy_with_fallback(name_value, scene_root, ctx, "")

	# Default: scene root itself
	return {"node": scene_root, "source": "default_root", "hints": [], "candidates": []}


static func _fuzzy_with_fallback(query: String, scene_root: Node, ctx: MCPRequestContext, prefix_hint: String) -> Dictionary:
	var snapshot := ctx.get_tree_snapshot(scene_root) if ctx else _build_snapshot(scene_root)
	var scored: Array = []
	for entry in snapshot:
		var score := _score_match(query, entry.name)
		if score > 0:
			scored.append({"score": score, "entry": entry})

	scored.sort_custom(func(a, b): return a.score > b.score)

	var hints: Array = []
	if prefix_hint != "":
		hints.append(prefix_hint)

	if scored.is_empty():
		hints.append("No nodes match '%s'" % query)
		return {"node": null, "source": null, "hints": hints, "candidates": []}

	var top: Dictionary = scored[0]
	var second_score: int = scored[1].score if scored.size() > 1 else 0

	if top.score >= FUZZY_HIT_SCORE and (top.score - second_score) >= FUZZY_GAP_REQUIRED:
		var node := instance_from_id(top.entry.id)
		if node is Node and node.is_inside_tree():
			return {"node": node, "source": "fuzzy", "hints": hints, "candidates": []}

	# Ambiguous — return top candidates
	var candidates: Array = []
	for i in range(min(MAX_CANDIDATES, scored.size())):
		var s = scored[i]
		candidates.append({
			"path": s.entry.path,
			"name": s.entry.name,
			"class": s.entry.class,
			"score": s.score
		})
	hints.append("Ambiguous match for '%s'. Top candidates:" % query)
	for c in candidates:
		hints.append("  - %s (%s, score=%d)" % [c.path, c.class, c.score])
	return {"node": null, "source": null, "hints": hints, "candidates": candidates}


static func _score_match(query: String, name: String) -> int:
	var q := query.to_lower()
	var n := name.to_lower()
	if n == q:
		return 100
	if n.begins_with(q):
		return 95
	var score := 0
	if n.contains(q):
		score = 80
	elif q.contains(n):
		score = 70
	# Levenshtein bonus for near-misses
	var lev := Fuzzy.levenshtein(q, n)
	var max_len := max(q.length(), n.length())
	if max_len > 0:
		var lev_score := int(round(60.0 * (1.0 - float(lev) / float(max_len))))
		score = max(score, lev_score)
	return score


static func _build_snapshot(scene_root: Node) -> Array:
	var out: Array = []
	_walk(scene_root, out)
	return out


static func _walk(node: Node, out: Array) -> void:
	if not node: return
	out.append({
		"path": str(node.get_path()) if node.is_inside_tree() else "",
		"name": str(node.name),
		"id": node.get_instance_id(),
		"class": node.get_class()
	})
	for child in node.get_children():
		_walk(child, out)


static func _first_present(args: Dictionary, keys: Array):
	for k in keys:
		if args.has(k) and args[k] != null:
			return args[k]
	return null


static func _get_scene_root() -> Node:
	if Engine.has_singleton("EditorInterface"):
		var ei = Engine.get_singleton("EditorInterface")
		if ei:
			return ei.get_edited_scene_root()
	# Engine.get_meta path for EditorPlugin-mediated access
	if Engine.has_meta("GodotMCPPlugin"):
		var plugin = Engine.get_meta("GodotMCPPlugin")
		if plugin and plugin.has_method("get_editor_interface"):
			return plugin.get_editor_interface().get_edited_scene_root()
	return null
