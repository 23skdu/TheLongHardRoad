extends GutTest

var gm: Node


func before_each() -> void:
	gm = load("res://scripts/autoload/game_manager.gd").new()
	add_child_autofree(gm)


func test_fuzz_reclaim_parts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var seen := {}
	for i in range(1000):
		var part := rng.randi() % 6
		gm.reclaim_part(part)
		seen[part] = true
		assert_true(gm.has_part(part))
		# Reclaiming is idempotent: no duplicates may accumulate.
		var unique := {}
		for p in gm.reclaimed_parts:
			unique[p] = true
		assert_eq(gm.reclaimed_parts.size(), unique.size())
	assert_eq(gm.reclaimed_parts.size(), seen.size())


func test_fuzz_advance_level_no_crash() -> void:
	for i in range(100):
		gm.advance_level()
		assert_true(gm.current_level >= 1 and gm.current_level <= 6)
		assert_true(gm.current_set >= 1)
	assert_true(gm.campaign_complete())


func test_fuzz_state_roundtrip() -> void:
	var other = load("res://scripts/autoload/game_manager.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in range(300):
		gm.reset()
		for p in range(rng.randi() % 7):
			gm.reclaim_part(rng.randi() % 6)
		for c in range(rng.randi() % 5):
			gm.add_clue("clue_%d" % (rng.randi() % 20))
		for k in range(rng.randi() % 5):
			gm.add_coin(rng.randi() % 3)
		for a in range(rng.randi() % 25):
			gm.advance_level()
		other.from_dict(gm.to_dict())
		assert_eq(other.coin_count(), gm.coin_count())
		assert_eq(other.clues.size(), gm.clues.size())
		assert_eq(other.reclaimed_parts.size(), gm.reclaimed_parts.size())
		assert_eq(other.current_set, gm.current_set)
		assert_eq(other.current_level, gm.current_level)
		assert_eq(other.campaign_complete(), gm.campaign_complete())
	other.free()


func test_fuzz_from_dict_never_crashes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100
	for i in range(300):
		gm.from_dict({
			"reclaimed_parts": rng.randi() % 2,
			"clues": "not-an-array",
			"coins": "not-an-int",
			"set": rng.randi() % 20 - 5,
			"level": rng.randi() % 20 - 5,
			"finished": rng.randi() % 2,
		})
		assert_true(gm.current_set >= 1 and gm.current_set <= 3)
		assert_true(gm.current_level >= 1 and gm.current_level <= 6)
		assert_true(gm.coin_count() >= 0)