extends Node2D
## This script is only attached to the disposable game's root.
var key_down := false
var key_up := false
var motions := {}
var clicked := false
var typed := ""
var signal_count := 0

func _ready() -> void:
	$Title.renamed.connect(func(): signal_count += 1)
	var file := FileAccess.open("res://.launch", FileAccess.WRITE)
	file.store_string(str(OS.get_process_id()))

func accepted() -> bool:
	return Input.is_action_pressed("ui_accept")

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.unicode != 0 and event.pressed:
			typed += String.chr(event.unicode)
		if event.keycode == KEY_A:
			if event.pressed: key_down = true
			else: key_up = true
	elif event is InputEventMouseMotion and event.position.y == 15:
		motions[str(int(event.position.x))] = true
	elif event is InputEventMouseButton and event.position == Vector2(12, 15) and event.pressed:
		clicked = true
