extends GutTest

const PlaytestTelemetry := preload("res://scripts/gameplay/playtest_telemetry.gd")


func test_fuzz_playtest_telemetry_inputs() -> void:
	var t := PlaytestTelemetry.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261127
	var weird_paths: Array[String] = [
		"",
		"user://",
		"res://foo",
		"/etc/passwd",
		"user://../escape",
		"user://a\\b",
		"user://good_dir",
	]
	for p in weird_paths:
		var ok := PlaytestTelemetry.is_safe_telemetry_dir(p)
		assert_eq(ok, p == "user://good_dir")

	for i in range(200):
		t.begin_level(rng.randi_range(-10, 10), rng.randi_range(-10, 10))
		assert_gte(int(t.current_run["set"]), 1)
		assert_lte(int(t.current_run["set"]), 3)
		assert_gte(int(t.current_run["level"]), 1)
		assert_lte(int(t.current_run["level"]), 6)

		t.record_damage(rng.randf_range(-500.0, 500000.0))
		t.record_damage(NAN)
		t.record_damage(INF)
		t.record_kill(rng.randi_range(-50, 500000))
		t.record_clue()
		t.record_death()
		t.record_screenshot()
		t.record_upgrade("upg_%d" % i)
		t.record_boss_defeat("Boss_%d" % i, "Reward_%d" % i, i % 2 == 0)
		var res := t.complete_level(rng.randf_range(-100.0, 200000.0))
		assert_gte(float(res["elapsed_sec"]), 0.0)
		assert_lte(float(res["elapsed_sec"]), 86400.0)
		assert_lte(t.level_runs.size(), PlaytestTelemetry.MAX_STORED_RUNS)

	var snap := t.to_dict()
	assert_eq(int(snap["totals"]["levels_cleared"]), 200)
	assert_false(bool(t.save_report("/tmp/forbidden_dir")["ok"]))
