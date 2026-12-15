@tool
extends RefCounted
class_name MCPInlineScriptWriter

## Writes inline GDScript content to a deterministic path under
## res://_mcp_generated/scripts/inline_<id>.gd.
##
## If save_as is provided it overrides the default path.
## Returns the resolved absolute res:// path.
##
## Used by builder_tree when a node spec contains:
##   "script": {"inline": "extends Button\nfunc _on_pressed(): print('hi')"}

const DEFAULT_DIR := "res://_mcp_generated/scripts/"


static func write(content: String, save_as: String = "") -> String:
	var path: String
	if save_as != "" and (not save_as.ends_with(".gd") or ".." in save_as.replace("\\", "/").split("/")):
		return ""
	if save_as != "" and save_as.begins_with("res://"):
		path = save_as
	else:
		var stem := DEFAULT_DIR + "inline_%08x" % content.hash()
		path = stem + ".gd"
		var suffix := 1
		while FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) != content:
			path = "%s_%d.gd" % [stem, suffix]
			suffix += 1

	var dir := path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir)

	# Skip rewrite if identical (avoids triggering needless reimport)
	if FileAccess.file_exists(path):
		var existing := FileAccess.get_file_as_string(path)
		if existing == content:
			return path

	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("[MCPInlineScriptWriter] Failed to open %s for writing" % path)
		return ""
	f.store_string(content)
	f.close()

	# Tell editor filesystem to pick it up
	if Engine.has_meta("GodotMCPPlugin"):
		var plugin = Engine.get_meta("GodotMCPPlugin")
		if plugin and plugin.has_method("get_editor_interface"):
			var ei = plugin.get_editor_interface()
			if ei and ei.get_resource_filesystem():
				ei.get_resource_filesystem().update_file(path)

	return path


## Convenience: load and return the GDScript resource.
static func write_and_load(content: String, save_as: String = "") -> GDScript:
	var path := write(content, save_as)
	if path == "":
		return null
	return load(path)
