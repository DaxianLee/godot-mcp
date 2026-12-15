@tool
extends RefCounted
class_name MCPRequestContext

## Per-request state for one MCP tools/call invocation.
## Created by mcp_server.gd, passed to executor.execute(tool, args, ctx).
## Holds:
##   - request_id  : random hex for correlation
##   - timing      : started_at_ms, deadline_ms (start + DEADLINE_MS)
##   - call_history: sliding window of (tool, action, ts) for batch detection
##   - mutated     : whether the tool modified the scene (triggers auto-save)

const DEADLINE_MS := 30000
const HISTORY_WINDOW := 10
const BATCH_THRESHOLD := 3

var request_id: String
var started_at_ms: int
var deadline_ms: int

var call_history: Array = []             # last HISTORY_WINDOW entries
var mutated: bool = false


func _init() -> void:
	request_id = _generate_id()
	started_at_ms = Time.get_ticks_msec()
	deadline_ms = started_at_ms + DEADLINE_MS


func _generate_id() -> String:
	# 8 hex chars from random + time
	var t := Time.get_ticks_usec()
	var r := randi()
	return "%08x" % (t ^ r)


func is_expired() -> bool:
	return Time.get_ticks_msec() >= deadline_ms


func record_call(tool_category: String, action: String) -> void:
	call_history.append({
		"tool": tool_category,
		"action": action,
		"ts": Time.get_ticks_msec()
	})
	if call_history.size() > HISTORY_WINDOW:
		call_history = call_history.slice(call_history.size() - HISTORY_WINDOW)


## If the last BATCH_THRESHOLD entries have the same (tool, action), suggest a batch.
## Returns "" if no batch detected.
func batch_suggestion() -> String:
	if call_history.size() < BATCH_THRESHOLD:
		return ""
	var tail = call_history.slice(call_history.size() - BATCH_THRESHOLD)
	var first = tail[0]
	for entry in tail:
		if entry.tool != first.tool or entry.action != first.action:
			return ""
	return "Detected %d consecutive '%s.%s' calls — consider builder_tree for atomic multi-node operations" % [
		BATCH_THRESHOLD, first.tool, first.action
	]


## Used by MCPResponse to populate the response context block.
func to_context_dict() -> Dictionary:
	var elapsed := Time.get_ticks_msec() - started_at_ms
	var dict := {
		"request_id": request_id,
		"elapsed_ms": elapsed,
		"mutated": mutated
	}
	var batch := batch_suggestion()
	if batch != "":
		dict["batch_warning"] = batch
	return dict
