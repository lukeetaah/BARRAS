class_name SaveSystem
extends RefCounted

## Versioned local save system with atomic temp-file writes, SHA-256 checksums, and .bak recovery.

const SAVE_PATH: String = "user://barras_save.json"
const TMP_PATH: String = "user://barras_save.tmp"
const BAK_PATH: String = "user://barras_save.bak"
const SCHEMA_VERSION: int = 1

static func default_data() -> Dictionary:
	return {
		"settings": {
			"performance_mode": 1,
			"auto_adapt": true,
			"desktop_high_fps": false,
			"camera_zoom": 1.0,
			"audio_muted": false,
			"touch_left_handed": false,
			"touch_scale": 1.0,
			"touch_opacity": 0.78,
			"touch_dead_zone": 0.14,
			"touch_auto_sprint": true,
			"target_assist": true,
			"force_touch_ui": false,
			"key_bindings": {},
		},
		"checkpoint": {
			"zone": "pasaje_anden",
			"has_planilla": false,
			"breaker_cut": false,
			"shutter_decoy_used": false,
			"gate_unlocked": false,
			"wicket_unlocked": false,
			"lookout_spared": false,
			"lookout_interrogated": false,
			"mili_talked": false,
			"player_health": 100,
			"elapsed_seconds": 0.0,
		},
		"player_signature": {},
		"city_memory": {},
		"unlocked_endings": [],
	}

static func save_data(payload: Dictionary) -> bool:
	var canonical_payload: String = JSON.stringify(payload)
	var envelope: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"sha256": canonical_payload.sha256_text(),
		"payload": payload,
	}
	var encoded: String = JSON.stringify(envelope, "\t")
	var tmp_file: FileAccess = FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if tmp_file == null:
		return false
	tmp_file.store_string(encoded)
	tmp_file.flush()
	tmp_file.close()

	var verified: Dictionary = _read_and_verify(TMP_PATH)
	if verified.is_empty():
		return false

	var abs_save: String = ProjectSettings.globalize_path(SAVE_PATH)
	var abs_tmp: String = ProjectSettings.globalize_path(TMP_PATH)
	var abs_bak: String = ProjectSettings.globalize_path(BAK_PATH)

	if FileAccess.file_exists(SAVE_PATH):
		var old_bytes: PackedByteArray = FileAccess.get_file_as_bytes(SAVE_PATH)
		var bak_file: FileAccess = FileAccess.open(BAK_PATH, FileAccess.WRITE)
		if bak_file != null:
			bak_file.store_buffer(old_bytes)
			bak_file.flush()
			bak_file.close()

	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		var direct: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if direct == null:
			return false
		direct.store_string(encoded)
		direct.flush()
		direct.close()
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(abs_bak)

static func load_data() -> Dictionary:
	var primary: Dictionary = _read_and_verify(SAVE_PATH)
	if not primary.is_empty():
		return _merge_defaults(primary)
	var backup: Dictionary = _read_and_verify(BAK_PATH)
	if not backup.is_empty():
		return _merge_defaults(backup)
	return default_data()

static func has_checkpoint() -> bool:
	var data: Dictionary = load_data()
	var cp: Dictionary = data.get("checkpoint", {}) as Dictionary
	return bool(cp.get("has_planilla", false)) or bool(cp.get("breaker_cut", false)) or float(cp.get("elapsed_seconds", 0.0)) > 1.0

static func _read_and_verify(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var envelope: Dictionary = parsed as Dictionary
	if int(envelope.get("schema_version", -1)) != SCHEMA_VERSION:
		return {}
	var payload_var: Variant = envelope.get("payload", null)
	if typeof(payload_var) != TYPE_DICTIONARY:
		return {}
	var payload: Dictionary = payload_var as Dictionary
	var expected_hash: String = String(envelope.get("sha256", ""))
	if expected_hash.is_empty():
		return {}
	if JSON.stringify(payload).sha256_text() != expected_hash:
		return {}
	return payload

static func _merge_defaults(loaded: Dictionary) -> Dictionary:
	var merged: Dictionary = default_data()
	for section: String in ["settings", "checkpoint", "player_signature", "city_memory"]:
		if loaded.has(section) and typeof(loaded[section]) == TYPE_DICTIONARY:
			var target: Dictionary = merged[section] as Dictionary
			var src: Dictionary = loaded[section] as Dictionary
			for k: Variant in src.keys():
				target[k] = src[k]
	if loaded.has("unlocked_endings") and typeof(loaded["unlocked_endings"]) == TYPE_ARRAY:
		merged["unlocked_endings"] = (loaded["unlocked_endings"] as Array).duplicate()
	return merged
