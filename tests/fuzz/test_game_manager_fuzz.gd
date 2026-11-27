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