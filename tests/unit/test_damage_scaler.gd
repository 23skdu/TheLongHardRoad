extends GutTest

func test_ghost_damage() -> void:
	var ds = load("res://scripts/combat/damage_scaler.gd")
	assert_eq(ds.damage_for_limb(false), 5.0)

func test_real_damage() -> void:
	var ds = load("res://scripts/combat/damage_scaler.gd")
	assert_eq(ds.damage_for_limb(true), 20.0)

func test_real_stronger() -> void:
	var ds = load("res://scripts/combat/damage_scaler.gd")
	assert_true(ds.is_stronger(true))
	assert_false(ds.is_stronger(false))