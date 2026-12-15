@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

const SCAN_BUDGET := 10000


func get_tools() -> Array[Dictionary]:
	return [
		_definition("batch", "Find nodes by type in a scene or project. Set a property across the edited scene in one undo step or list its classes.",
			["find_by_type", "set_property", "list_types"], {"type": "string", "scope": "string", "property": "string", "value": {}, "name_pattern": "string"}),
		_definition("deps", "Find references, inspect external resources, or scan scenes and resources for broken paths.",
			["references", "dependencies", "broken"], {"path": "string"})
	]


func execute(key: String, args: Dictionary) -> Dictionary:
	var action := str(args.get("action", ""))
	var cls := str(args.get("type", ""))
	if key == "deps": return _scan(action, args)
	if action != "list_types" and cls.is_empty(): return _error("type is required")
	if action == "find_by_type" and args.get("scope") == "project": return _scan(action, args)
	var root := _get_edited_scene_root()
	if not root: return _error("Open a scene first")
	var nodes := [root] + root.find_children("*", "", true, false)
	var counts := {}
	var hits := []
	var touched := []
	var prop := str(args.get("property", ""))
	if action == "set_property" and (not args.has("value") or prop.is_empty()): return _error("property and value are required")
	var undo = _make_undo()
	for node in nodes:
		var kind: String = node.get_class()
		counts[kind] = counts.get(kind, 0) + 1
		if action == "list_types" or not node.is_class(cls) or not str(node.name).match(args.get("name_pattern", "*")): continue
		var path := _get_scene_path(node)
		if action == "find_by_type":
			hits.append({"path": path, "name": node.name, "class": kind})
		elif action == "set_property" and prop in node:
			if touched.is_empty() and not undo.begin("MCP: set %s.%s" % [cls, prop]): return _error("Undo manager unavailable")
			var old = node.get(prop)
			undo.do_property(node, prop, _deserialize_value(args.value, old))
			undo.undo_property(node, prop, old)
			touched.append(path)
	match action:
		"list_types": return _success({"types": counts, "distinct": counts.size()})
		"find_by_type": return _success({"scope": "scene", "type": cls, "count": hits.size(), "matches": hits})
		"set_property":
			if not touched.is_empty(): undo.commit()
			return _success({"type": cls, "property": prop, "changed": touched.size(), "nodes": touched})
	return _error("Unknown batch action")


func _dependencies(text: String) -> Array:
	var paths := []
	for line in text.split("\n"):
		if line.begins_with("[ext_resource") and 'path="' in line:
			paths.append(line.get_slice('path="', 1).get_slice('"', 0))
	return paths


func _scan(action: String, args: Dictionary) -> Dictionary:
	var path := str(args.get("path", ""))
	if action in ["references", "dependencies"]:
		if path.is_empty(): return _error("path is required")
		if not path.begins_with("res://"): path = "res://" + path
	if action == "dependencies":
		if not FileAccess.file_exists(path): return _error("File not found")
		var deps := _dependencies(FileAccess.get_file_as_string(path))
		return _success({"path": path, "dependencies": deps, "count": deps.size(),
			"missing": deps.filter(func(dep): return not FileAccess.file_exists(dep))})
	if action not in ["references", "broken", "find_by_type"]: return _error("Unknown scan action")
	var extensions := ["tscn"] if action == "find_by_type" else ["tscn", "tres"]
	if action == "references": extensions.append("gd")
	var hits := []
	var folders := ["res://"]
	var budget := SCAN_BUDGET
	var scanned := 0
	while not folders.is_empty() and budget > 0:
		var dir := DirAccess.open(folders.pop_back())
		if not dir: continue
		dir.list_dir_begin()
		var name := dir.get_next()
		while name != "" and budget > 0:
			budget -= 1
			var file := dir.get_current_dir().path_join(name)
			if dir.current_is_dir():
				if not name.begins_with(".") and not dir.is_link(name): folders.append(file)
			elif name.get_extension() in extensions:
				scanned += 1
				var text := FileAccess.get_file_as_string(file)
				match action:
					"find_by_type":
						for line in text.split("\n"):
							if line.begins_with("[node ") and ('type="%s"' % args.type) in line:
								hits.append({"file": file, "name": line.get_slice('name="', 1).get_slice('"', 0)})
					"references":
						if path in text and file != path: hits.append(file)
					"broken":
						for dep in _dependencies(text):
							if not FileAccess.file_exists(dep): hits.append({"file": file, "missing": dep})
			name = dir.get_next()
	var data := {"count": hits.size(), "files_scanned": scanned, "truncated": budget <= 0}
	match action:
		"find_by_type": data.merge({"scope": "project", "type": args.type, "matches": hits})
		"references": data.merge({"path": path, "referenced_by": hits})
		"broken": data.broken = hits
	return _success(data)
