extends GutTest

func test_can_fire_no_ammo() -> void:
	var w = load("res://scripts/gameplay/weapon.gd").new("fist", 0, 0, 5.0)
	assert_true(w.can_fire())
	assert_true(w.fire())

func test_fire_consumes_ammo() -> void:
	var ammo = load("res://scripts/gameplay/ammo.gd").new()
	ammo.add(ammo.Type.BULLETS, 5)
	var w = load("res://scripts/gameplay/weapon.gd").new("pistol", ammo.Type.BULLETS, 1, 10.0)
	w.ammo = ammo
	assert_true(w.fire())
	assert_eq(ammo.get_count(ammo.Type.BULLETS), 4)

func test_fire_fail_no_ammo() -> void:
	var ammo = load("res://scripts/gameplay/ammo.gd").new()
	var w = load("res://scripts/gameplay/weapon.gd").new("pistol", ammo.Type.BULLETS, 1, 10.0)
	w.ammo = ammo
	assert_false(w.fire())