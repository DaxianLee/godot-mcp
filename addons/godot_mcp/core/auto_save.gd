@tool
extends Node
class_name MCPAutoSave

## Debounced auto-save of the currently edited scene.
##
## Every mutating tool calls mark_mutated() at the end of its work; this node
## records the timestamp and ticks every frame. When the elapsed time since
## the last mutate exceeds DEBOUNCE_MS and no suspension is active, it calls
## EditorInterface.save_scene().
##
## Skipped when:
##   - scene_file_path == "" (modal dialog would pop)
##   - editor is currently running the scene
##   - suspension count > 0 (builder operations bracket save with suspend/resume)

const DEBOUNCE_MS := 1000

var _last_mutate_ms: int = -1
var _suspended_depth: int = 0
var _pending_root := 0

static var saving := false
static var singleton: MCPAutoSave = null


func _init() -> void:
	singleton = self


func _ready() -> void:
	# Only process when we have something to consider saving
	set_process(false)


func mark_mutated() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if not root: return
	_pending_root = root.get_instance_id()
	_last_mutate_ms = Time.get_ticks_msec()
	set_process(true)


## Cancel any pending debounced save. Call this when an explicit
## save / save_as has just run, or when the scene is about to be switched
## (so the queued save doesn't fire on the wrong path).
func mark_saved() -> void:
	_last_mutate_ms = -1
	set_process(false)


func suspend() -> void:
	_suspended_depth += 1


func resume() -> void:
	_suspended_depth = max(0, _suspended_depth - 1)


func _process(_delta: float) -> void:
	if _last_mutate_ms < 0:
		set_process(false)
		return
	if saving or _suspended_depth > 0:
		return
	var now := Time.get_ticks_msec()
	if (now - _last_mutate_ms) < DEBOUNCE_MS:
		return

	_last_mutate_ms = -1
	set_process(false)
	_save_now()


func _save_now() -> void:
	if not Engine.has_meta("GodotMCPPlugin"):
		return
	var plugin = Engine.get_meta("GodotMCPPlugin")
	if plugin == null or not plugin.has_method("get_editor_interface"):
		return
	var ei = plugin.get_editor_interface()
	if ei == null:
		return
	var root = ei.get_edited_scene_root()
	if root == null or root.get_instance_id() != _pending_root:
		return
	if root.scene_file_path == "":
		return  # unsaved scene; would open modal
	if ei.is_playing_scene():
		return
	save_scene(ei, root)


func flush() -> void:
	if _last_mutate_ms >= 0 and not _suspended_depth:
		mark_saved()
		_save_now()


static func save_scene(editor: EditorInterface, root: Node) -> Error:
	# Saving a thumbnail can run a nested editor frame. Block nested saves
	# and acknowledge pending work before entering EditorInterface.
	if saving: return ERR_BUSY
	saving = true
	if singleton: singleton.mark_saved()
	var result := _save_once(editor, root)
	saving = false
	if result != OK and singleton: singleton.mark_mutated()
	return result


static func _save_once(editor: EditorInterface, root: Node) -> Error:
	# The headless renderer cannot generate an editor scene thumbnail.
	if DisplayServer.get_name() != "headless": return editor.save_scene()
	if root.scene_file_path == "": return ERR_FILE_BAD_PATH
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK: return err
	return ResourceSaver.save(packed, root.scene_file_path)


func _exit_tree() -> void:
	if singleton == self:
		singleton = null
