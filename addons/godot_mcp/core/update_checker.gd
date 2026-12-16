@tool
extends HTTPRequest
## One check per instance. No account, project, or device data is sent.

signal checked(result: Dictionary)

const PRODUCT := "https://api.vberai.com/api/v1/products/godot-mcp/"
const WEBSITE := "https://www.vberai.com/"
const DOWNLOAD := WEBSITE + "game-engines/godot"
const MAX_BYTES := 512 * 1024


func _init() -> void:
	timeout = 5.0
	max_redirects = 0
	body_size_limit = MAX_BYTES


static func download_page(url: Variant) -> String:
	# A release can point to the official page in a particular language only.
	if url is String and url.begins_with(WEBSITE):
		var page := RegEx.create_from_string("\\A(?:[a-z]{2,3}(?:-[A-Z]{2})?/)?game-engines/godot/?\\z")
		if page.search(url.trim_prefix(WEBSITE)): return url
	return DOWNLOAD


static func _version(value: Variant) -> String:
	if value is String:
		var text: String = value.strip_edges().trim_prefix("v")
		if RegEx.create_from_string("\\A[0-9]{1,9}\\.[0-9]{1,9}\\.[0-9]{1,9}\\z").search(text):
			return text
	return ""


static func _compare(latest: String, installed: String) -> int:
	var a := latest.split(".")
	var b := installed.split(".")
	for i in 3:
		var diff := int(a[i]) - int(b[i])
		if diff != 0: return signi(diff)
	return 0


static func _localized(value: Variant, locale: String) -> String:
	var choices := [value]
	if value is Dictionary:
		choices = [value.get(locale), value.get("en-US"), value.get("zh-CN")]
	for text in choices:
		if text is String and not text.strip_edges().is_empty():
			return text.strip_edges().left(16000)
	return ""


func _fetch(path: String, receive: Callable) -> void:
	if request(PRODUCT + path, PackedStringArray(["Accept: application/json"])) != OK:
		receive.call({})
		return
	# cancel_request() does not emit request_completed. A one-shot connection
	# lets the editor dispose of a pending request without a suspended coroutine.
	request_completed.connect(func(result, code, _headers, body):
		if not is_queued_for_deletion():
			receive.call(_product_data(body) if result == RESULT_SUCCESS and code == 200 else {}),
		CONNECT_ONE_SHOT)


static func _product_data(body: PackedByteArray) -> Dictionary:
	var json := JSON.new()
	if body.size() > MAX_BYTES or json.parse(body.get_string_from_utf8()) != OK: return {}
	var root = json.data
	if not root is Dictionary or not is_same(root.get("success"), true): return {}
	var data = root.get("data")
	if not data is Dictionary or data.get("productCode") != "godot-mcp": return {}
	return data


func check(installed: String, language: String, manual: bool, skipped: String) -> void:
	_fetch("version?edition=standalone", _on_version.bind(installed, language, manual, skipped))


func _on_version(data: Dictionary, installed: String, language: String, manual: bool, skipped: String) -> void:
	var current := _version(installed)
	var latest := _version(data.get("version"))
	if current.is_empty() or latest.is_empty():
		checked.emit({"status": "error"})
		return
	var order := _compare(latest, current)
	# Never offer a downgrade or display an older release's notes as current.
	if order < 0 or (not manual and (order == 0 or latest == skipped)):
		checked.emit({"status": "current", "version": latest})
		return
	var locale: String = {"zh": "zh-CN", "zh_TW": "zh-TW", "en": "en-US"}.get(language, language)
	if locale not in ["zh-CN", "zh-TW", "en-US"] and not RegEx.create_from_string("\\A[a-z]{2,3}\\z").search(locale):
		locale = "en-US"
	var result := {
		"status": "available" if order > 0 else "current",
		"version": latest, "notes": _localized(data.get("releaseNotes"), locale)
	}
	if order > 0: result.download = download_page(data.get("downloadUrl"))
	_fetch("changelog?edition=standalone&locale=" + locale.uri_encode(), _on_history.bind(result, locale))


func _on_history(history: Dictionary, result: Dictionary, locale: String) -> void:
	var entries = history.get("changelog")
	if entries is Array:
		for entry in entries:
			if not entry is Dictionary or _version(entry.get("version")) != result.version: continue
			var translated := _localized(entry.get("releaseNotes"), locale)
			if not translated.is_empty(): result.notes = translated
			break
	checked.emit(result)
