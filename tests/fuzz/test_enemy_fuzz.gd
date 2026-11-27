extends GutTest

func test_fuzz_enemy_health() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(1000):
		var e = load("res://scripts/gameplay/enemy.gd").new()
		e.take_damage(rng.randf() * 100.0)
		assert_true(e.health >= 0.0)
		assert_true(e.is_alive == (e.health > 0.0))

func test_fuzz_boss_phase() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 12
	for i in range(500):
		var b = load("res://scripts/gameplay/boss.gd").new()
		b.take_damage(rng.randf() * 200.0)
		assert_true(b.health >= 0.0)
		if b.is_defeated():
			assert_eq(b.current_phase(), b.Phase.DEFEATED)