extends GutTest

const PlaytestTelemetry := preload("res://scripts/gameplay/playtest_telemetry.gd")

const TEST_DIR := "user://test_telemetry_unit"


func after_each() -> void:
	var abs_dir := ProjectSettings.globalize_path(TEST_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var d := DirAccess.open(abs_dir)
		if d != null:
			d.list_dir_begin()
			var f := d.get_next()
			while f != "":
				if not d.current_is_dir():
					DirAccess.remove_absolute(abs_dir + "/" + f)
				f = d.get_next()
			d.list_dir_end()
		DirAccess.remove_absolute(abs_dir)


func test_safe_telemetry_dir_validation() -> void:
	assert_true(PlaytestTelemetry.is_safe_telemetry_dir("user://telemetry"))
	assert_true(PlaytestTelemetry.is_safe_telemetry_dir(TEST_DIR))
	assert_false(PlaytestTelemetry.is_safe_telemetry_dir(""))
	assert_false(PlaytestTelemetry.is_safe_telemetry_dir("user://"))
	assert_false(PlaytestTelemetry.is_safe_telemetry_dir("res://telemetry"))
	assert_false(PlaytestTelemetry.is_safe_telemetry_dir("/tmp/telemetry"))
	assert_false(PlaytestTelemetry.is_safe_telemetry_dir("user://telemetry/../escape"))
	assert_false(PlaytestTelemetry.is_safe_telemetry_dir("user://telemetry\\escape"))
	assert_false(PlaytestTelemetry.is_safe_telemetry_dir("user://telemetry\nnewline"))


func test_full_telemetry_lifecycle_and_report_save() -> void:
	var t := PlaytestTelemetry.new()
	assert_true(t.session_id.begins_with("session_"))
	t.begin_level(3, 4)
	assert_eq(int(t.current_run["global_level"]), 16)

	t.record_damage(12.5)
	t.record_damage(-5.0)
	t.record_damage(NAN)
	t.record_damage(INF)
	t.record_kill(10)
	t.record_kill(-2)
	t.record_clue()
	t.record_upgrade("max_health")
	t.record_upgrade("   ")
	t.record_screenshot()
	t.record_death()
	t.record_boss_defeat("Inquisitor Vael", "Blood-Stained Tribunal Writ", true)

	var summary: Dictionary = t.complete_level(84.256)
	assert_true(bool(summary["completed"]))
	assert_almost_eq(float(summary["elapsed_sec"]), 84.26, 0.01)
	assert_eq(int(summary["kills"]), 2)
	assert_eq(int(summary["coins_earned"]), 10)
	assert_eq(int(summary["deaths"]), 1)
	assert_eq(int(summary["clues_found"]), 1)
	assert_true(bool(summary["boss_defeated"]))
	assert_true(bool(summary["relic_collected"]))
	assert_eq(str(summary["boss_name"]), "Inquisitor Vael")
	assert_eq(t.level_runs.size(), 1)

	var snapshot: Dictionary = t.to_dict()
	assert_eq(str(snapshot["schema"]), "tlhr-playtest-telemetry/1.0")
	assert_eq(int(snapshot["totals"]["levels_cleared"]), 1)
	assert_eq(int(snapshot["totals"]["relics_collected"]), 1)
	assert_eq(int(snapshot["totals"]["upgrades_bought"]), 1)
	assert_eq(int(snapshot["totals"]["screenshots_taken"]), 1)

	var bad_save: Dictionary = t.save_report("res://cannot_write")
	assert_false(bool(bad_save["ok"]))

	var saved: Dictionary = t.save_report(TEST_DIR)
	assert_true(bool(saved["ok"]))
	assert_gt(int(saved["bytes"]), 20)
	assert_true(FileAccess.file_exists(str(saved["path"])))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(saved["path"])))
	assert_true(parsed is Dictionary)
	assert_eq(str(parsed["session_id"]), t.session_id)

	t.reset()
	assert_eq(t.level_runs.size(), 0)
	assert_eq(int(t.totals["kills"]), 0)
