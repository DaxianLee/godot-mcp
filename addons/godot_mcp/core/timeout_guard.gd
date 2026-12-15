@tool
extends RefCounted
class_name MCPTimeout

const MCPRequestContext = preload("res://addons/godot_mcp/core/request_context.gd")
const MCPResponse = preload("res://addons/godot_mcp/core/response_builder.gd")

## Cooperative timeout helper.
##
## GDScript tool execution is synchronous on the editor main thread, so a real
## preemptive timer cannot abort a runaway loop without corrupting editor
## state. Instead, long-running tools (notably builder_tree) call check(ctx)
## at boundaries (after each child build, between passes) so an overdue
## context can return a fail-fast error.

const FAIL_MESSAGE := "Operation exceeded 30s deadline"


## Check if the context's deadline has passed.
## Returns the canonical fail response if expired, or null if still valid.
static func check(ctx: MCPRequestContext):
	if ctx == null:
		return null
	if ctx.is_expired():
		return MCPResponse.fail(FAIL_MESSAGE, ctx, [
			"Tool ran for >%dms" % MCPRequestContext.DEADLINE_MS,
			"Consider splitting large operations into smaller batches"
		])
	return null


## Convenience: throw a hint if remaining time is below threshold_ms.
static func warn_if_low(ctx: MCPRequestContext, threshold_ms: int = 5000) -> String:
	if ctx == null:
		return ""
	var rem := ctx.remaining_ms()
	if rem < threshold_ms:
		return "Approaching deadline: %dms remaining" % rem
	return ""
