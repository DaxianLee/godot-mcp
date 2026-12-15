@tool
extends Node

## One HTTP request per connection, except for long-lived event streams.
## Frame the body as bytes so split UTF-8 characters survive TCP and chunk boundaries.
signal client_connected
signal client_disconnected
signal request_ready(peer: StreamPeerTCP, method: String, target: String, body: String, headers: Dictionary)

const MAX_BODY := 16 * 1024 * 1024
const MAX_HEADER := 32768
const MAX_CLIENTS := 64
const STATUS := {200: "OK", 202: "Accepted", 204: "No Content", 400: "Bad Request",
	403: "Forbidden", 404: "Not Found", 413: "Payload Too Large"}
var listener := TCPServer.new()
var clients := {}
var streams := {}
var _last_heartbeat := 0
var _last_activity := 0
var _boosted := false
var _saved_low_power := false


func listen(port: int) -> int:
	for candidate in range(port, mini(65536, port + 11)):
		if listener.listen(candidate, "127.0.0.1") == OK:
			return listener.get_local_port()
	return 0


func stop() -> void:
	listener.stop()
	for peer in clients.keys():
		_close(peer)
	_set_fast_mode(false)


func _set_fast_mode(active: bool) -> void:
	if active == _boosted: return
	if active:
		_saved_low_power = OS.low_processor_usage_mode
		OS.low_processor_usage_mode = false
	else:
		OS.low_processor_usage_mode = _saved_low_power
	_boosted = active


func _close(peer: StreamPeerTCP) -> void:
	streams.erase(peer)
	if clients.erase(peer):
		peer.disconnect_from_host()
		client_disconnected.emit()


func pump() -> void:
	var now := Time.get_ticks_msec()
	while listener.is_connection_available() and clients.size() < MAX_CLIENTS:
		var peer := listener.take_connection()
		if not peer: break
		clients[peer] = {"buffer": PackedByteArray(), "since": now, "origin": "", "busy": false}
		client_connected.emit()
	for peer in clients.keys():
		if not clients.has(peer): continue
		peer.poll()
		var state: Dictionary = clients[peer]
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_close(peer)
			continue
		if state.has("output"):
			_flush(peer, state)
		elif not streams.has(peer) and not state.busy:
			if now - state.since > 15000:
				_close(peer)
				continue
			var n := mini(peer.get_available_bytes(), 262144)
			if n <= 0: continue
			_last_activity = now
			var chunk: Array = peer.get_data(n)
			if chunk[0] != OK:
				_close(peer)
				continue
			state.buffer.append_array(chunk[1])
			_parse(peer, state)
	_set_fast_mode(_last_activity > 0 and now - _last_activity < 1500)
	if now - _last_heartbeat > 15000:
		_last_heartbeat = now
		_broadcast(": keepalive\n\n")


func _find_break(bytes: PackedByteArray, start: int, double: bool = false) -> int:
	var i := bytes.find(13, start)
	while i >= 0 and i + 1 < bytes.size():
		if bytes[i+1] == 10 and (not double or (i+3 < bytes.size() and bytes[i+2] == 13 and bytes[i+3] == 10)):
			return i
		i = bytes.find(13, i+1)
	return -1


func _parse(peer: StreamPeerTCP, state: Dictionary) -> void:
	var bytes: PackedByteArray = state.buffer
	if bytes.size() > MAX_BODY + MAX_HEADER:
		return _reject(peer, 413)
	if not state.has("headers"):
		var end := _find_break(bytes, 0, true)
		if end > MAX_HEADER or (end < 0 and bytes.size() > MAX_HEADER): return _reject(peer, 413)
		if end < 0: return
		var lines := bytes.slice(0, end).get_string_from_utf8().split("\r\n")
		var first := lines[0].split(" ", false)
		if first.size() != 3: return _reject(peer, 400)
		var headers := {}
		for line in lines.slice(1):
			var parts := line.split(":", true, 1)
			if parts.size() != 2: return _reject(peer, 400)
			var key := parts[0].strip_edges().to_lower()
			if headers.has(key) and key in ["host", "origin", "content-length", "transfer-encoding"]:
				return _reject(peer, 400)
			headers[key] = parts[1].strip_edges()
		if not _loopback(headers.get("host", "")): return _reject(peer, 403)
		if headers.has("origin"):
			var origin: String = headers.origin
			if not (origin.begins_with("http://") or origin.begins_with("https://")) or not _loopback(origin.get_slice("://", 1)):
				return _reject(peer, 403)
			state.origin = origin
		if first[0] == "OPTIONS": return respond(peer, null, 204)
		var length: String = headers.get("content-length", "0")
		if not length.is_valid_int() or length.to_int() < 0: return _reject(peer, 400)
		if length.to_int() > MAX_BODY: return _reject(peer, 413)
		if headers.has("transfer-encoding") and (headers.has("content-length") or headers["transfer-encoding"].to_lower() != "chunked"):
			return _reject(peer, 400)
		state.merge({"headers": headers, "method": first[0], "target": first[1], "start": end+4, "length": length.to_int(), "chunks": PackedByteArray()})
	var body: PackedByteArray
	if state.headers.has("transfer-encoding"):
		while true:
			var end := _find_break(bytes, state.start)
			if end < 0: return
			var size_hex := bytes.slice(state.start, end).get_string_from_ascii().get_slice(";", 0)
			if not size_hex.is_valid_hex_number() or size_hex.length() > 8: return _reject(peer, 400)
			var size := size_hex.hex_to_int()
			if size < 0 or size > MAX_BODY: return _reject(peer, 413)
			var next := end + 2 + size
			if bytes.size() < next+2: return
			if bytes[next] != 13 or bytes[next+1] != 10: return _reject(peer, 400)
			if size == 0: break
			state.chunks.append_array(bytes.slice(end+2, next))
			state.start = next+2
		body = state.chunks
	else:
		if bytes.size() < state.start + state.length: return
		body = bytes.slice(state.start, state.start + state.length)
	state.busy = true
	state.erase("buffer")
	state.erase("chunks")
	if state.method == "GET" and state.target.get_slice("?", 0) == "/mcp" and "text/event-stream" in state.headers.get("accept", ""):
		streams[peer] = true
		_write_event(peer, "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-cache\r\nConnection: keep-alive\r\n" + _cors(state) + "\r\n: connected\n\n")
		return
	request_ready.emit(peer, state.method, state.target, body.get_string_from_utf8(), state.headers)


func _loopback(authority: String) -> bool:
	var host := authority.to_lower().replace("[::1]", "localhost")
	if host.get_slice(":", 0) not in ["127.0.0.1", "localhost"]: return false
	return ":" not in host or (host.count(":") == 1 and host.get_slice(":", 1).is_valid_int())


func _cors(state: Dictionary) -> String:
	if state.origin.is_empty(): return ""
	return "Access-Control-Allow-Origin: %s\r\nVary: Origin\r\nAccess-Control-Allow-Methods: POST, GET, OPTIONS\r\nAccess-Control-Allow-Headers: Content-Type, Mcp-Session-Id, MCP-Protocol-Version, Accept\r\n" % state.origin


func _reject(peer: StreamPeerTCP, status: int) -> void:
	respond(peer, {"error": STATUS[status]}, status)


func respond(peer: StreamPeerTCP, result, status := 200, mime := "application/json") -> void:
	if not clients.has(peer): return
	var state: Dictionary = clients[peer]
	var body := "" if result == null else (JSON.stringify(result) if mime == "application/json" else str(result))
	var data := body.to_utf8_buffer()
	var head := "HTTP/1.1 %d %s\r\nContent-Type: %s; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n" % [status, STATUS[status], mime, data.size()]
	state.output = (head + _cors(state) + "\r\n").to_utf8_buffer()
	state.output.append_array(data)
	state.offset = 0
	state.deadline = Time.get_ticks_msec() + 30000
	_flush(peer, state)


func _flush(peer: StreamPeerTCP, state: Dictionary) -> void:
	var sent := peer.put_partial_data(state.output.slice(state.offset, state.offset + 262144))
	state.offset += sent[1]
	if sent[0] != OK or state.offset >= state.output.size() or Time.get_ticks_msec() > state.deadline:
		_close(peer)


func notify(method: String, params = null) -> void:
	var payload := {"jsonrpc": "2.0", "method": method}
	if params != null: payload.params = params
	_broadcast("event: message\ndata: " + JSON.stringify(payload) + "\n\n")


func _broadcast(frame: String) -> void:
	for peer in streams.keys():
		_write_event(peer, frame)


func _write_event(peer: StreamPeerTCP, frame: String) -> void:
	var bytes := frame.to_utf8_buffer()
	var sent := peer.put_partial_data(bytes)
	if sent[0] != OK or sent[1] != bytes.size(): _close(peer)
