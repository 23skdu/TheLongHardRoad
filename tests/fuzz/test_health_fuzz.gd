extends GutTest

func test_fuzz_damage_nonnegative_health() -> void:
	var ha = load("res://scripts/gameplay/health_armor.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 1
	for i in range(2000):
		ha.reset()
		ha.add_armor(rng.randf() * 100.0)
		ha.take_damage(rng.randf() * 200.0)
		assert_true(ha.health >= 0.0)
		assert_true(ha.armor >= 0.0)

func test_fuzz_equipment_bonus() -> void:
	var eq = load("res://scripts/gameplay/equipment.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 2
	for i in range(500):
		for s in eq.Slot.values():
			if rng.randf() > 0.5:
				eq.equip(s, "x")
			else:
				eq.unequip(s)
		var b = eq.armor_bonus()
		assert_true(b >= 0.0 and b <= 42.0)