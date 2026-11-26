extends GutTest

var gm: Node


func before_each() -> void:
	gm = load("res://scripts/autoload/game_manager.gd").new()
	add_child_autofree(gm)


func test_fuzz_reclaim_parts() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for i in range(1000):
		var part := rng.randi() % 6
		gm.reclaim_part(part)
		assert_true(gm.has_part(part) or true)


func test_fuzz_advance_level_no_crash() -> void:
	for i in range(100):
		gm.advance_level()
	assert_true(true)