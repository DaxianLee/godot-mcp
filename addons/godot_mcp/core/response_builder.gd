@tool
extends RefCounted
class_name MCPResponse

## Canonical MCP tool response shape:
## { success: bool, data: Variant?, error: String?,
##   hints: Array[String], suggestions: Array[String], context: Dictionary }
##
## All tools route through ok() / fail() / wrap() so the AI client sees a
## consistent response regardless of which tool returned it.


static func ok(data = null, ctx = null, hints: Array = [], suggestions: Array = []) -> Dictionary:
	var result := {
		"success": true,
		"hints": hints.duplicate(),
		"suggestions": suggestions.duplicate(),
		"context": _build_context(ctx)
	}
	if data != null:
		result["data"] = data
	return result


static func fail(error: String, ctx = null, hints: Array = [], suggestions: Array = []) -> Dictionary:
	return {
		"success": false,
		"error": error,
		"hints": hints.duplicate(),
		"suggestions": suggestions.duplicate(),
		"context": _build_context(ctx)
	}


## Wrap a raw return value from a tool body into the canonical shape.
## If the tool already returned a canonical-shaped dict, merge any extras
## (binding warnings, batch suggestions) without overwriting tool data.
static func wrap(raw, ctx = null, extra_hints: Array = [], extra_suggestions: Array = []) -> Dictionary:
	var base: Dictionary
	# A failed typed GDScript call may return its default empty dictionary.
	# Treat it as an execution failure, never a successful empty payload.
	if raw == null or (raw is Dictionary and raw.is_empty()):
		return fail("Action returned no result", ctx)
	if raw is Dictionary and raw.has("success"):
		base = raw.duplicate(true)
		# Ensure required keys exist
		if not base.has("hints"):
			base["hints"] = []
		if not base.has("suggestions"):
			base["suggestions"] = []
		if not base.has("context"):
			base["context"] = {}
	elif raw is Dictionary:
		# Plain dict — treat as data payload of an ok response
		base = ok(raw, ctx)
	else:
		base = ok(raw, ctx)

	# Merge extras
	for h in extra_hints:
		if h != "" and not base["hints"].has(h):
			base["hints"].append(h)
	for s in extra_suggestions:
		if s != "" and not base["suggestions"].has(s):
			base["suggestions"].append(s)

	# Merge fresh context
	var ctx_dict := _build_context(ctx)
	for k in ctx_dict:
		base["context"][k] = ctx_dict[k]

	return base


static func _build_context(ctx) -> Dictionary:
	var c := {}
	if ctx == null:
		return c
	# ctx is expected to be MCPRequestContext but we check duck-typed
	if ctx.has_method("to_context_dict"):
		return ctx.to_context_dict()
	return c
