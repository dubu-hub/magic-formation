extends RefCounted
class_name GamePersistence

const SAVE_KEY := "magic_formation_save_v1"
const NATIVE_SAVE_PATH := "user://magic_formation_save_v1.json"

static func load_save(cards: Array) -> Dictionary:
	var raw: Variant = null
	if OS.has_feature("web"):
		var encoded: Variant = JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % SAVE_KEY)
		if typeof(encoded) == TYPE_STRING and not str(encoded).is_empty():
			var bytes := Marshalls.base64_to_raw(str(encoded))
			var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
			raw = parsed
	else:
		if FileAccess.file_exists(NATIVE_SAVE_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NATIVE_SAVE_PATH))
			raw = parsed
	return GameEconomy.normalize_save(raw, cards)

static func save(save_data: Dictionary) -> void:
	var json := JSON.stringify(save_data)
	if OS.has_feature("web"):
		var encoded := Marshalls.raw_to_base64(json.to_utf8_buffer())
		JavaScriptBridge.eval("localStorage.setItem('%s','%s')" % [SAVE_KEY, encoded])
	else:
		var file := FileAccess.open(NATIVE_SAVE_PATH, FileAccess.WRITE)
		if file != null:
			file.store_string(json)
			file.close()
