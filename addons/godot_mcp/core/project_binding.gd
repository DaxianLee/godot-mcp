@tool
extends RefCounted
class_name MCPProjectBinding

## Records the project path the MCP server was started against.
## Verifies on each tool call. Soft warning only — does not block execution.

static var bound_root_path: String = ""
static var bound_at_ms: int = -1


static func bind() -> void:
	bound_root_path = ProjectSettings.globalize_path("res://").rstrip("/\\")
	bound_at_ms = Time.get_ticks_msec()


static func is_bound() -> bool:
	return bound_root_path != ""


static func unbind() -> void:
	bound_root_path = ""
	bound_at_ms = -1


## Returns "" if all good, otherwise a hint string to attach to the response.
static func verify() -> String:
	if not is_bound():
		return ""
	var current := ProjectSettings.globalize_path("res://").rstrip("/\\")
	if current == bound_root_path:
		return ""
	return "Project mismatch: server bound to %s but editor now in %s" % [
		bound_root_path, current
	]
