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


func test_magazine_reload_and_cooldown() -> void:
	var WeaponCls = load("res://scripts/gameplay/weapon.gd")
	var ammo = load("res://scripts/gameplay/ammo.gd").new()
	ammo.add(ammo.Type.SHELLS, 10)
	var w = WeaponCls.new("shotgun", ammo.Type.SHELLS, 1, 8.0)
	w.ammo = ammo
	w.configure_ballistics(WeaponCls.Kind.HITSCAN, 2, 0.5, 24.0, 6, 0.0)
	assert_true(w.fire())
	assert_false(w.can_fire())
	w.tick(0.5)
	assert_true(w.fire())
	w.tick(0.5)
	assert_true(w.needs_reload())
	assert_false(w.fire())
	assert_eq(w.reload(), 2)
	assert_false(w.needs_reload())
	assert_eq(ammo.get_count(ammo.Type.SHELLS), 8)
