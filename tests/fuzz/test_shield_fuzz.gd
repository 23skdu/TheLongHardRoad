extends GutTest

func test_fuzz_shield() -> void:
	var s = load("res://scripts/gameplay/shield.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 41
	for i in range(1000):
		if rng.randf() > 0.5:
			s.start_block()
		else:
			s.stop_block()
		var d = s.apply_damage(rng.randf() * 50.0)
		assert_true(d >= 0.0)

func test_fuzz_spear() -> void:
	var ms = load("res://scripts/gameplay/magic_spear.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(1000):
		if ms.can_use() and rng.randf() > 0.7:
			ms.use()
		ms.tick(rng.randf() * 2.0)
		assert_true(ms.timer >= 0.0)