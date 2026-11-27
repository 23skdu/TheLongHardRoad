extends GutTest

func test_fuzz_damage() -> void:
	var ds = load("res://scripts/combat/damage_scaler.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(1000):
		var reclaimed = rng.randf() > 0.5
		var d = ds.damage_for_limb(reclaimed)
		assert_true(d >= 5.0 and d <= 20.0)

func test_fuzz_rarity() -> void:
	var cls = load("res://scripts/gameplay/ghost_enemy.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 99
	var counts = {0:0, 1:0, 2:0}
	for i in range(10000):
		var r = cls.roll_rarity(rng)
		counts[r] += 1
	assert_true(counts[0] > counts[1])
	assert_true(counts[1] > counts[2])