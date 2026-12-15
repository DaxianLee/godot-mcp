@tool
extends RefCounted
class_name MCPFuzzy

## Lightweight string matching helpers for NodeResolver.
## Levenshtein distance + token containment.


static func levenshtein(a: String, b: String) -> int:
	if a == b:
		return 0
	var la := a.length()
	var lb := b.length()
	if la == 0: return lb
	if lb == 0: return la

	# Use two rolling rows to keep memory linear in min(la, lb)
	var prev: PackedInt32Array = PackedInt32Array()
	var curr: PackedInt32Array = PackedInt32Array()
	prev.resize(lb + 1)
	curr.resize(lb + 1)
	for j in range(lb + 1):
		prev[j] = j

	for i in range(1, la + 1):
		curr[0] = i
		for j in range(1, lb + 1):
			var cost := 0 if a[i - 1] == b[j - 1] else 1
			var del := prev[j] + 1
			var ins := curr[j - 1] + 1
			var sub := prev[j - 1] + cost
			curr[j] = min(min(del, ins), sub)
		var tmp := prev
		prev = curr
		curr = tmp

	return prev[lb]


## Returns 0..1 similarity ratio.
static func ratio(a: String, b: String) -> float:
	var max_len := max(a.length(), b.length())
	if max_len == 0:
		return 1.0
	return 1.0 - (float(levenshtein(a, b)) / float(max_len))


## Returns true if every token (split on _ or space or camelCase boundary)
## from query is present (substring) in candidate.
static func tokens_contained(query: String, candidate: String) -> bool:
	var tokens := _tokenize(query.to_lower())
	var cand := candidate.to_lower()
	for t in tokens:
		if t == "":
			continue
		if not cand.contains(t):
			return false
	return true


static func _tokenize(s: String) -> Array:
	# Split on _, -, space; also split camelCase boundaries.
	var out: Array = []
	var current := ""
	for i in range(s.length()):
		var ch := s[i]
		if ch == "_" or ch == "-" or ch == " ":
			if current != "":
				out.append(current)
				current = ""
			continue
		if i > 0 and ch.to_upper() == ch and ch.to_lower() != ch and \
		   s[i - 1].to_lower() == s[i - 1] and s[i - 1] != "_":
			# camelCase boundary
			if current != "":
				out.append(current)
				current = ""
		current += ch
	if current != "":
		out.append(current)
	return out
