extends GutTest

const SaveData := preload("res://scripts/gameplay/save_data.gd")

const TEST_DIR: String = "user://test_save_data_unit"

var sd


func before_each() -> void:
	sd = SaveData.new()


func after_each() -> void:
	for s in range(0, 4):
		SaveData.delete_slot(s, TEST_DIR)


func test_set_get() -> void:
	sd.set_value("hp", 42)
	assert_eq(sd.get_value("hp"), 42)


func test_default() -> void:
	assert_eq(sd.get_value("missing", 7), 7)


func test_has_key() -> void:
	sd.set_value("k", 1)
	assert_true(sd.has_key("k"))
	assert_false(sd.has_key("nope"))


func test_roundtrip() -> void:
	sd.set_value("a", "b")
	var d = sd.to_dict()
	var sd2 = SaveData.new()
	sd2.from_dict(d)
	assert_eq(sd2.get_value("a"), "b")


func test_file_slots_checksum_and_corruption_recovery() -> void:
	var payload_v1 := {"set": 1, "level": 2, "coins": 15}
	var payload_v2 := {"set": 2, "level": 3, "coins": 40}
	assert_ne(SaveData.compute_checksum("{}"), "")
	assert_true(SaveData.slot_path(1, TEST_DIR).ends_with("slot_1.json"))
	assert_true(SaveData.backup_path(1, TEST_DIR).ends_with("slot_1.json.bak"))

	assert_true(SaveData.save_slot(1, payload_v1, TEST_DIR))
	assert_true(SaveData.slot_exists(1, TEST_DIR))
	# Second save rotates payload_v1 into .bak.
	assert_true(SaveData.save_slot(1, payload_v2, TEST_DIR))
	var loaded := SaveData.load_slot(1, TEST_DIR)
	assert_eq(int(loaded["coins"]), 40)

	# Corrupt the primary save file and verify automatic recovery from .bak!
	var abs_primary := ProjectSettings.globalize_path(SaveData.slot_path(1, TEST_DIR))
	var fh := FileAccess.open(abs_primary, FileAccess.WRITE)
	fh.store_string("{corrupted-json!!!")
	fh.close()
	var recovered := SaveData.load_slot(1, TEST_DIR)
	assert_eq(int(recovered["coins"]), 15)

	# Envelope parsing rejects tampered checksums and garbage.
	assert_true(SaveData._parse_envelope("").is_empty())
	assert_true(SaveData._parse_envelope('{"payload":{},"checksum":"bad"}').is_empty())

	var slots := SaveData.list_slots(TEST_DIR)
	assert_eq(slots.size(), 4)
	assert_true(SaveData.delete_slot(1, TEST_DIR))
	assert_false(SaveData.slot_exists(1, TEST_DIR))
	assert_false(SaveData.save_slot(-1, payload_v1, TEST_DIR))
	assert_true(SaveData.load_slot(99, TEST_DIR).is_empty())

	# Security: path traversal and non-user:// directories are rejected.
	assert_true(SaveData.is_safe_save_dir(TEST_DIR))
	assert_false(SaveData.is_safe_save_dir("/tmp/evil"))
	assert_false(SaveData.is_safe_save_dir("user://saves/../../etc"))
	assert_false(SaveData.save_slot(1, payload_v1, "user://../escape"))
	assert_true(SaveData.load_slot(1, "/tmp/evil").is_empty())
	assert_false(SaveData.delete_slot(1, "/tmp/evil"))
	assert_eq(SaveData.list_slots("/tmp/evil").size(), 0)
	assert_eq(SaveData._read_bounded_file(ProjectSettings.globalize_path("user://missing_save_999.json")), "")
