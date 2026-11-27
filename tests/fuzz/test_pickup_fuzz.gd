extends GutTest

func test_fuzz_pickup_apply_matches_expected_totals() -> void:
	var Pickup = load("res://scripts/gameplay/pickup.gd")
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var expected_coins := 0
	var expected_parts := {}
	for i in range(500):
		var t := rng.randi() % 4
		var v: Variant = null
		match rng.randi() % 3:
			0:
				v = null
			1:
				v = rng.randi() % 30
			2:
				v = "not-a-value"
		var pickup = Pickup.new(t, v)
		pickup.apply_to(gm)
		if v is int:
			if t == 0:
				expected_coins += int(v)
			elif t == 1:
				expected_parts[int(v)] = true
	assert_eq(gm.coin_count(), expected_coins)
	assert_eq(gm.reclaimed_parts.size(), expected_parts.size())
	gm.free()


func test_fuzz_pickup_null_target_is_safe() -> void:
	var Pickup = load("res://scripts/gameplay/pickup.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	for i in range(200):
		var v := rng.randi() % 10
		var pickup = Pickup.new(rng.randi() % 4, v)
		pickup.apply_to(null)
		# A null target must leave the pickup untouched instead of crashing.
		assert_eq(pickup.value, v)
