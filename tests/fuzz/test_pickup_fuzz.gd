extends GutTest

func test_fuzz_level_transition() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 51
	for i in range(500):
		var s = rng.randi() % 5
		var l = rng.randi() % 8
		var v = lt.is_valid(s, l)
		if s >= 1 and s <= 3 and l >= 1 and l <= 6:
			assert_true(v)
		else:
			assert_false(v)