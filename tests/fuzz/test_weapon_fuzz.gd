extends GutTest

## Fuzz: weapon firing must stay consistent with the ammo pool it draws from.

func test_fuzz_weapon_ammo_accounting() -> void:
	var Ammo = load("res://scripts/gameplay/ammo.gd")
	var Weapon = load("res://scripts/gameplay/weapon.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	for i in range(500):
		var ammo = Ammo.new()
		var start := rng.randi() % 20
		var per_shot := rng.randi() % 5
		ammo.add(ammo.Type.BULLETS, start)
		var w = Weapon.new("w", 0, per_shot, 5.0)
		if rng.randi() % 4 == 0:
			# No ammo provider: the weapon is unlimited (melee / spirit energy).
			w.ammo = null
			assert_true(w.can_fire())
			assert_true(w.fire())
			assert_eq(ammo.get_count(ammo.Type.BULLETS), start)
			continue
		w.ammo = ammo
		var expect_ok: bool = start >= per_shot
		assert_eq(w.can_fire(), expect_ok)
		assert_eq(w.fire(), expect_ok)
		if expect_ok:
			assert_eq(ammo.get_count(ammo.Type.BULLETS), start - per_shot)
		else:
			assert_eq(ammo.get_count(ammo.Type.BULLETS), start)


func test_fuzz_ammo_random_operations() -> void:
	var Ammo = load("res://scripts/gameplay/ammo.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2025
	var ammo = Ammo.new()
	var expected := {}
	for i in range(500):
		var t: int = ammo.Type.values()[rng.randi() % ammo.Type.size()]
		var amount := rng.randi() % 10
		if rng.randi() % 2 == 0:
			ammo.add(t, amount)
			expected[t] = int(expected.get(t, 0)) + amount
		else:
			var have: int = int(expected.get(t, 0))
			var can_spend: bool = have >= amount
			assert_eq(ammo.consume(t, amount), can_spend)
			if can_spend:
				expected[t] = have - amount
		assert_eq(ammo.get_count(t), int(expected.get(t, 0)))
		assert_true(ammo.get_count(t) >= 0)
