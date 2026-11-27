extends GutTest

func test_fuzz_speed_bounds() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 31
	for i in range(1000):
		var l = rng.randf() > 0.5
		var r = rng.randf() > 0.5
		var s = rng.randf() > 0.5
		var sp = m.speed(l, r, s)
		assert_true(sp > 0.0)

func test_fuzz_level_progression() -> void:
	var lp = load("res://scripts/gameplay/level_progression.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 32
	for i in range(100):
		lp.advance()
	assert_true(lp.current_set <= 3)
	assert_true(lp.current_level <= 6)