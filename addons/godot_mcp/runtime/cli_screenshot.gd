# CLI fallback: render a scene's real engine output to a PNG.
#
# Run with a *real* (non-headless) rendering context so the SubViewport
# readback returns actual pixels — Godot's --headless uses a dummy renderer
# that gives back a blank image.
#
# Single scene:
#   /Applications/Godot.app/Contents/MacOS/Godot \
#       --path <project_dir> \
#       --script res://addons/godot_mcp/runtime/cli_screenshot.gd \
#       -- <res://scene.tscn> <out_abs.png> [width height] [r g b a]
#
# Batch (one process, many scenes — default resolution + transparent bg):
#   ... -- --batch <res://s1.tscn> <out1.png> <res://s2.tscn> <out2.png> ...
#
# Everything after the bare `--` is forwarded as user args. width/height
# default to the project design resolution; r g b a default to a transparent
# background.
extends SceneTree


func _initialize() -> void:
	# The offscreen SubViewport still needs a graphics context.
	_hide_main_window()

	var args := _user_args()
	if args.size() >= 1 and args[0] == "--batch":
		await _run_batch(args.slice(1))
		return

	if args.size() < 2:
		push_error("usage: cli_screenshot.gd -- <scene.tscn> <out.png> [w h] [r g b a]")
		push_error("   or: cli_screenshot.gd -- --batch <s1.tscn> <o1.png> <s2.tscn> <o2.png> ...")
		quit(1)
		return

	var w := int(ProjectSettings.get_setting("display/window/size/viewport_width", 1152))
	var h := int(ProjectSettings.get_setting("display/window/size/viewport_height", 648))
	if args.size() >= 4:
		w = int(args[2])
		h = int(args[3])

	var transparent := true
	var bg := Color(0, 0, 0, 0)
	if args.size() >= 8:
		bg = Color(float(args[4]), float(args[5]), float(args[6]), float(args[7]))
		transparent = bg.a <= 0.0

	var ok := await _render_one(args[0], args[1], w, h, transparent, bg)
	quit(0 if ok else 2)


# Batch: pairs of <scene> <out>, all at design resolution with a transparent bg.
func _run_batch(pairs: PackedStringArray) -> void:
	if pairs.size() < 2 or pairs.size() % 2 != 0:
		push_error("--batch needs an even number of <scene> <out> args")
		quit(1)
		return
	var w := int(ProjectSettings.get_setting("display/window/size/viewport_width", 1152))
	var h := int(ProjectSettings.get_setting("display/window/size/viewport_height", 648))
	var fail := 0
	var i := 0
	while i < pairs.size():
		var ok := await _render_one(pairs[i], pairs[i + 1], w, h, true, Color(0, 0, 0, 0))
		if not ok:
			fail += 1
		i += 2
	print("BATCH done: %d rendered, %d failed" % [pairs.size() / 2 - fail, fail])
	quit(0 if fail == 0 else 2)


# Render a single scene to a PNG. Returns true on success.
func _render_one(scene_path: String, out_path: String, w: int, h: int,
		transparent: bool, bg: Color) -> bool:
	var packed: PackedScene = load(scene_path)
	if packed == null:
		push_error("failed to load scene: " + scene_path)
		return false
	var instance: Node = packed.instantiate()
	if instance == null:
		push_error("failed to instantiate: " + scene_path)
		return false

	var viewport := SubViewport.new()
	viewport.size = Vector2i(w, h)
	viewport.transparent_bg = transparent
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	# Opaque background: the SubViewport's own clear color is the engine default
	# grey, not our requested color, so paint it with a full-rect ColorRect
	# behind the scene. Transparent mode skips this and relies on transparent_bg.
	if not transparent:
		var bg_rect := ColorRect.new()
		bg_rect.color = bg
		bg_rect.size = Vector2(w, h)
		bg_rect.position = Vector2.ZERO
		viewport.add_child(bg_rect)

	viewport.add_child(instance)

	# Offscreen windows may have no automatic draw frames.
	for j in range(3):
		await process_frame
		RenderingServer.force_draw(false)

	var image: Image = viewport.get_texture().get_image()
	var err := image.save_png(out_path)

	# Free this render's nodes so a batch run doesn't accumulate viewports.
	viewport.queue_free()

	if err != OK:
		push_error("save_png failed (%d): %s" % [err, out_path])
		return false

	print("OK %dx%d -> %s (transparent=%s)" % [image.get_width(), image.get_height(), out_path, str(transparent)])
	return true


# Move the renderer out of the way without taking focus from the editor.
func _hide_main_window() -> void:
	if not DisplayServer.has_method("window_set_position"):
		return
	# Park the window far off the visible screen and drop its focus. We avoid
	# MINIMIZED / 1x1 sizing on purpose: a minimized window can stall the main
	# render loop so frame_post_draw never fires and the readback hangs. Moving
	# it off-screen keeps the render loop alive while staying out of sight.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_position(Vector2i(-20000, -20000))


# Args after the bare "--" passed on the command line.
func _user_args() -> PackedStringArray:
	return OS.get_cmdline_user_args()
