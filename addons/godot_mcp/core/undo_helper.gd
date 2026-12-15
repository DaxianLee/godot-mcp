@tool
extends RefCounted
class_name MCPUndo

## Wrapper around EditorUndoRedoManager.
##
## EditorPlugin.get_undo_redo() is the only way to acquire the manager.
## The plugin instance stores itself in Engine.get_meta("GodotMCPPlugin")
## during _enter_tree, so any RefCounted tool can reach it.
##
## Usage:
##   var u := MCPUndo.new()
##   if u.begin("MCP: create Button"):
##       u.do_method(parent, "add_child", [node])
##       u.undo_method(parent, "remove_child", [node])
##       u.do_property(node, "text", "Hello")
##       u.undo_property(node, "text", "")
##       u.do_reference(node)              # keeps newly created node alive in undo stack
##       u.commit()

var _ur: EditorUndoRedoManager = null
var _open: bool = false


func _init() -> void:
	_ur = _acquire_manager()


func is_available() -> bool:
	return _ur != null


func begin(action_name: String, merge_mode: int = UndoRedo.MERGE_DISABLE) -> bool:
	if _ur == null:
		push_warning("[MCPUndo] EditorUndoRedoManager unavailable; mutation will not be undoable: %s" % action_name)
		return false
	if _open:
		push_warning("[MCPUndo] Action already open; nesting not supported. Committing previous: %s" % action_name)
		commit()
	_ur.create_action(action_name, merge_mode)
	_open = true
	return true


func do_method(obj: Object, method: StringName, args: Array = []) -> void:
	if not _open or _ur == null or obj == null:
		return
	_ur.callv("add_do_method", [obj, method] + args)


func undo_method(obj: Object, method: StringName, args: Array = []) -> void:
	if not _open or _ur == null or obj == null:
		return
	_ur.callv("add_undo_method", [obj, method] + args)


func do_property(obj: Object, prop: StringName, value) -> void:
	if not _open or _ur == null or obj == null:
		return
	_ur.add_do_property(obj, prop, value)


func undo_property(obj: Object, prop: StringName, value) -> void:
	if not _open or _ur == null or obj == null:
		return
	_ur.add_undo_property(obj, prop, value)


func do_reference(obj: Object) -> void:
	## Keeps newly created nodes alive in undo history when removed.
	if not _open or _ur == null or obj == null:
		return
	_ur.add_do_reference(obj)


func undo_reference(obj: Object) -> void:
	## Keeps a deleted node alive in undo history so the undo path can
	## re-attach it. Use when the do_method is a removal.
	if not _open or _ur == null or obj == null:
		return
	_ur.add_undo_reference(obj)


func commit(execute: bool = true) -> void:
	if not _open or _ur == null:
		_open = false
		return
	_ur.commit_action(execute)
	_open = false
	_signal_mutation()


## Register the action without re-executing the queued do_methods.
## Used when the build pass has already mutated state eagerly — Ctrl+Y will
## still fire the queued do_methods, while we avoid double-applying them now.
func commit_no_execute() -> void:
	commit(false)


## Notify auto-save that a mutation happened. Decoupled via Engine.get_meta
## so we don't hard-import autosave (RefCounted load order is fragile).
func _signal_mutation() -> void:
	# The autosave singleton was set as a child of the EditorPlugin in
	# plugin.gd._enter_tree. Reach it via the same plugin meta hook used
	# for the undo manager itself.
	if not Engine.has_meta("GodotMCPPlugin"):
		return
	var plugin = Engine.get_meta("GodotMCPPlugin")
	if plugin == null or not "auto_save" in plugin:
		return
	var ax = plugin.auto_save
	if ax != null and ax.has_method("mark_mutated"):
		ax.mark_mutated()


func cancel() -> void:
	if _open and _ur != null:
		_ur.commit_action(false)
	_open = false


static func _acquire_manager() -> EditorUndoRedoManager:
	if not Engine.has_meta("GodotMCPPlugin"):
		return null
	var plugin = Engine.get_meta("GodotMCPPlugin")
	if plugin == null or not plugin.has_method("get_undo_redo"):
		return null
	return plugin.get_undo_redo()
