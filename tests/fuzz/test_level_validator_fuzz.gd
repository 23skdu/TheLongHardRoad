extends GutTest

func test_fuzz() -> void:
	var lv = load("res://scripts/gameplay/level_validator.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 61
	for i in range(1000):
		var s = rng.randi() % 6
		var l = rng.randi() % 8
		var v = lv.is_valid_level(s, l)
		if s >= 1 and s <= 3 and l >= 1 and l <= 6:
			assert_true(v)
		else:
			assert_false(v)
