@tool
extends "res://addons/godot_mcp/tools/base_tools.gd"

const MAX_LOG := 2 * 1024 * 1024
const LAUNCHER := "res://addons/godot_mcp/runtime/launch.gd"
var _pid := -1
var _started := 0
var _scene := ""
var _log := ""
var _listener := TCPServer.new()
var _peer: StreamPeerTCP
var _buffer := PackedByteArray()
var _sequence := 0
var _waiting := false
var _generation := 0


func get_tools() -> Array[Dictionary]:
	return [_definition("run", "Launch the game, inspect its console and errors, or stop it. Set bridge:true for live runtime_* tools.",
		["play", "stop", "get_output", "get_errors", "status"],
		{"scene": "string", "extra_args": {"type": "array", "items": {"type": "string"}},
		"bridge": "boolean", "full": "boolean", "max_lines": "integer"})]


func execute_async(_key: String, args: Dictionary) -> Dictionary:
	match args.get("action"):
		"play": return await _play(args)
		"stop": return stop_game()
		"status": return _success(_status())
		"get_output", "get_errors": return _read_log(args)
	return _error("Unknown game_run action")


func _running() -> bool:
	return _pid > 0 and OS.is_process_running(_pid)


func _status() -> Dictionary:
	var running := _running()
	var data := {"running": running, "started": _started > 0, "log_path": _log,
		"scene": _scene, "bridge_connected": _connected()}
	if _started > 0:
		data.elapsed_ms = Time.get_ticks_msec() - _started
		if not running: data.exit_code = OS.get_process_exit_code(_pid) if _pid > 0 else -1
	return data


func stop_game() -> Dictionary:
	_generation += 1
	_listener.stop()
	if _peer: _peer.disconnect_from_host()
	_peer = null
	_buffer.clear()
	_waiting = false
	var running := _running()
	if running and OS.kill(_pid) != OK: return _error("Unable to stop game process")
	if running: _pid = -1
	return _success({"was_running": running, "stopped": true})


func _play(args: Dictionary) -> Dictionary:
	var scene := str(args.get("scene", ""))
	if scene.is_empty(): scene = ProjectSettings.get_setting("application/run/main_scene", "")
	if scene.begins_with("uid://"): scene = ResourceUID.get_id_path(ResourceUID.text_to_id(scene))
	if not scene.begins_with("res://"): scene = "res://" + scene
	if scene.get_extension() not in ["tscn", "scn"] or not FileAccess.file_exists(scene):
		return _error("Specify a saved scene or configure the project's main scene")
	var extra = args.get("extra_args", [])
	if not extra is Array: return _error("extra_args must be an array")
	for arg in extra:
		if not arg is String or arg.begins_with("-"): return _error("Engine flags are not allowed in extra_args")
	var stopped := stop_game()
	if not stopped.success: return stopped
	var generation := _generation
	_scene = scene
	_log = ProjectSettings.globalize_path("user://vber_mcp_game.log")
	var cli := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--verbose", "--log-file", _log])
	if DisplayServer.get_name() == "headless": cli.append("--headless")
	var port := 0
	if args.get("bridge", false):
		if _listener.listen(0, "127.0.0.1") != OK: return _error("Could not start runtime bridge")
		port = _listener.get_local_port()
		cli.append_array(["--script", LAUNCHER, "--", "--mcp-bridge-port=%d" % port, scene])
	else:
		cli.append_array([scene, "--"])
	cli.append_array(extra)
	_pid = OS.create_process(OS.get_executable_path(), cli)
	if _pid <= 0:
		_listener.stop()
		return _error("Godot failed to start")
	_started = Time.get_ticks_msec()
	while port and generation == _generation and not _connected() and _running() and Time.get_ticks_msec() - _started < 5000:
		await Engine.get_main_loop().process_frame
	if generation != _generation: return _error("Launch cancelled")
	var data := _status()
	data.merge({"bridge": port != 0, "bridge_port": port, "executable": OS.get_executable_path()})
	if not data.running: return _error("Game exited during launch. Check get_errors.", data)
	return _success(data, "Game launched")


func _connected() -> bool:
	if _listener.is_connection_available():
		_peer = _listener.take_connection()
		_listener.stop()
	if not _peer: return false
	_peer.poll()
	return _peer.get_status() == StreamPeerTCP.STATUS_CONNECTED


func request(cmd: String, args: Dictionary, timeout: int) -> Dictionary:
	if not _connected(): return _error("Runtime bridge unavailable", null, ["Launch game_run play with bridge:true"])
	if _waiting: return _error("Another runtime command is in progress")
	_waiting = true
	_sequence += 1
	var generation := _generation
	var line := JSON.stringify({"id": _sequence, "cmd": cmd, "args": args}) + "\n"
	var result := _error("Failed to send command")
	var bytes := line.to_utf8_buffer()
	var sent := _peer.put_partial_data(bytes)
	if sent[0] == OK and sent[1] == bytes.size():
		result = await _receive(_sequence, generation, Time.get_ticks_msec() + timeout)
	else:
		_peer.disconnect_from_host()
	if generation == _generation: _waiting = false
	return result


func _receive(id: int, generation: int, deadline: int) -> Dictionary:
	while generation == _generation and Time.get_ticks_msec() < deadline:
		if not _connected(): return _error("Runtime bridge disconnected")
		var n := _peer.get_available_bytes()
		if n > 0:
			var chunk := _peer.get_data(n)
			if chunk[0] != OK: return _error("Runtime read error")
			_buffer.append_array(chunk[1])
			if _buffer.size() > 32 * 1024 * 1024:
				_peer.disconnect_from_host()
				return _error("Runtime reply too large")
			var nl := _buffer.find(10)
			while nl >= 0:
				var reply = JSON.parse_string(_buffer.slice(0, nl).get_string_from_utf8())
				_buffer = _buffer.slice(nl+1)
				if reply is Dictionary and reply.get("id") == id:
					if reply.get("ok", false): return _success(reply.get("result"))
					return _error(str(reply.get("error", "Runtime command failed")))
				nl = _buffer.find(10)
		await Engine.get_main_loop().process_frame
	return _error("Runtime request timed out or was cancelled")


func _read_log(args: Dictionary) -> Dictionary:
	if _log.is_empty(): return _error("Launch a game first")
	var file := FileAccess.open(_log, FileAccess.READ)
	if not file: return _error("Waiting for game log")
	var length := file.get_length()
	if length > MAX_LOG:
		file.seek(length - MAX_LOG)
		file.get_line()
	var lines := file.get_buffer(length - file.get_position()).get_string_from_utf8().split("\n", false)
	var data := _status()
	if args.action == "get_errors":
		var items := []
		var warnings := 0
		var location := RegEx.create_from_string("(res://[^\\n]+?):(\\d+)")
		for i in lines.size():
			var text := lines[i].strip_edges()
			var heading := text.get_slice(":", 0)
			if heading not in ["ERROR", "SCRIPT ERROR", "USER ERROR", "WARNING", "USER WARNING"]: continue
			var warning := heading.ends_with("WARNING")
			if warning: warnings += 1
			var item := {"severity": "warning" if warning else "error", "message": text.substr(heading.length()+1).strip_edges(), "line_in_log": i+1}
			var found := location.search(text)
			# For push_error / push_warning the native "at:" line is followed
			# by the script backtrace. Use the first project frame only.
			for j in range(i+1, mini(i+16, lines.size())):
				var frame := lines[j].strip_edges()
				if frame.begins_with("at:"):
					item.at = frame
				elif not frame.begins_with("GDScript backtrace") and not frame.begins_with("["):
					break
				if not found: found = location.search(frame)
				if found: break
			if found:
				item.file = found.get_string(1)
				item.source_line = found.get_string(2).to_int()
			items.append(item)
		data.merge({"error_count": items.size()-warnings, "warning_count": warnings, "items": items})
	else:
		var limit := 5000 if args.get("full", false) else clampi(args.get("max_lines", 200), 1, 5000)
		var tail := lines.slice(maxi(0, lines.size() - limit))
		data.merge({"lines": tail, "total_lines": lines.size(), "returned_lines": tail.size(),
			"truncated": length > MAX_LOG or tail.size() < lines.size()})
	return _success(data)
