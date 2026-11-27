extends GutTest

func test_fuzz_ammo_consistency() -> void:
	var a = load("res://scripts/gameplay/ammo.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 3
	for i in range(2000):
		var t = rng.randi() % 4
		var amt = rng.randi() % 10
		a.add(t, amt)
		assert_true(a.get_count(t) >= 0)
		# consume random
		var c = rng.randi() % (amt + 1)
		var ok = a.consume(t, c)
		if ok:
			assert_true(true)
		else:
			assert_true(a.get_count(t) < c)