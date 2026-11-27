extends RefCounted

## Serialization helpers and multi-slot file persistence with SHA-256
## checksum verification, atomic writes, and backup corruption recovery.

const DEFAULT_SAVE_DIR: String = "user://saves"
const MAX_SLOTS: int = 3
const MAX_SAVE_BYTES: int = 262144

var data: Dictionary = {}


func set_value(key: String, value: Variant) -> void:
	data[key] = value


func get_value(key: String, default_value: Variant = null) -> Variant:
	if data.has(key):
		return data[key]
	return default_value


func to_dict() -> Dictionary:
	return data.duplicate(true)


func from_dict(d: Dictionary) -> void:
	data = d.duplicate(true)


func has_key(key: String) -> bool:
	return data.has(key)


static func compute_checksum(payload_json: String) -> String:
	return payload_json.sha256_text()


static func is_safe_save_dir(base_dir: String) -> bool:
	var clean := base_dir.strip_edges()
	if not clean.begins_with("user://"):
		return false
	if clean.contains("..") or clean.contains("\\") or clean.contains("\n") or clean.contains("\r"):
		return false
	return clean.length() > "user://".length()


static func _read_bounded_file(abs_path: String) -> String:
	if not FileAccess.file_exists(abs_path):
		return ""
	var fh := FileAccess.open(abs_path, FileAccess.READ)
	if fh == null:
		return ""
	var length := fh.get_length()
	if length <= 0 or length > MAX_SAVE_BYTES:
		fh.close()
		return ""
	var text := fh.get_as_text()
	fh.close()
	return text


static func slot_path(slot: int, base_dir: String = DEFAULT_SAVE_DIR) -> String:
	var clamped := clampi(slot, 0, MAX_SLOTS)
	return base_dir.rstrip("/") + "/slot_%d.json" % clamped


static func backup_path(slot: int, base_dir: String = DEFAULT_SAVE_DIR) -> String:
	return slot_path(slot, base_dir) + ".bak"


static func save_slot(slot: int, payload: Dictionary, base_dir: String = DEFAULT_SAVE_DIR) -> bool:
	if slot < 0 or slot > MAX_SLOTS or not is_safe_save_dir(base_dir):
		return false
	var payload_json := JSON.stringify(payload)
	if payload_json.to_utf8_buffer().size() > MAX_SAVE_BYTES:
		return false
	var abs_dir := ProjectSettings.globalize_path(base_dir)
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return false
	var envelope := {
		"version": 1,
		"checksum": compute_checksum(payload_json),
		"payload_json": payload_json,
	}
	var encoded := JSON.stringify(envelope)
	var primary := ProjectSettings.globalize_path(slot_path(slot, base_dir))
	var backup := ProjectSettings.globalize_path(backup_path(slot, base_dir))
	var tmp := primary + ".tmp"

	# Rotate previous valid primary save to .bak before replacing.
	var prev_text := _read_bounded_file(primary)
	if prev_text != "" and not _parse_envelope(prev_text).is_empty():
		var bak_fh := FileAccess.open(backup, FileAccess.WRITE)
		if bak_fh != null:
			bak_fh.store_string(prev_text)
			bak_fh.close()

	var fh := FileAccess.open(tmp, FileAccess.WRITE)
	if fh == null:
		return false
	fh.store_string(encoded)
	fh.close()

	var dir := DirAccess.open(abs_dir)
	if dir == null:
		return false
	if FileAccess.file_exists(primary):
		dir.remove(primary.get_file())
	var rename_err := dir.rename(tmp.get_file(), primary.get_file())
	return rename_err == OK


static func load_slot(slot: int, base_dir: String = DEFAULT_SAVE_DIR) -> Dictionary:
	if slot < 0 or slot > MAX_SLOTS or not is_safe_save_dir(base_dir):
		return {}
	var primary := ProjectSettings.globalize_path(slot_path(slot, base_dir))
	var primary_text := _read_bounded_file(primary)
	if primary_text != "":
		var parsed := _parse_envelope(primary_text)
		if not parsed.is_empty():
			return parsed
	# Primary missing or corrupt: attempt automatic recovery from backup.
	var backup := ProjectSettings.globalize_path(backup_path(slot, base_dir))
	var backup_text := _read_bounded_file(backup)
	if backup_text != "":
		var recovered := _parse_envelope(backup_text)
		if not recovered.is_empty():
			return recovered
	return {}


static func slot_exists(slot: int, base_dir: String = DEFAULT_SAVE_DIR) -> bool:
	return not load_slot(slot, base_dir).is_empty()


static func delete_slot(slot: int, base_dir: String = DEFAULT_SAVE_DIR) -> bool:
	if slot < 0 or slot > MAX_SLOTS or not is_safe_save_dir(base_dir):
		return false
	var abs_dir := ProjectSettings.globalize_path(base_dir)
	var dir := DirAccess.open(abs_dir)
	if dir == null:
		return false
	var removed := false
	for p in [slot_path(slot, base_dir), backup_path(slot, base_dir)]:
		var fname: String = str(p).get_file()
		if dir.file_exists(fname):
			if dir.remove(fname) == OK:
				removed = true
	return removed


static func list_slots(base_dir: String = DEFAULT_SAVE_DIR) -> Array[Dictionary]:
	if not is_safe_save_dir(base_dir):
		return []
	var out: Array[Dictionary] = []
	for s in range(0, MAX_SLOTS + 1):
		var loaded := load_slot(s, base_dir)
		out.append({
			"slot": s,
			"exists": not loaded.is_empty(),
			"set": int(loaded.get("set", 1)) if not loaded.is_empty() else 0,
			"level": int(loaded.get("level", 1)) if not loaded.is_empty() else 0,
			"coins": int(loaded.get("coins", 0)) if not loaded.is_empty() else 0,
		})
	return out


static func _parse_envelope(raw: String) -> Dictionary:
	if raw.strip_edges() == "":
		return {}
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return {}
	var parsed: Variant = parser.data
	if not (parsed is Dictionary):
		return {}
	var payload_json: Variant = parsed.get("payload_json")
	var expected_sum: Variant = parsed.get("checksum")
	if not (payload_json is String) or not (expected_sum is String):
		return {}
	if compute_checksum(str(payload_json)) != str(expected_sum):
		return {}
	var inner := JSON.new()
	if inner.parse(str(payload_json)) != OK:
		return {}
	var payload: Variant = inner.data
	if not (payload is Dictionary):
		return {}
	return payload.duplicate(true)
