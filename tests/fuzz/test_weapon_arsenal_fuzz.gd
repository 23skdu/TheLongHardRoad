extends GutTest

const WeaponArsenal := preload("res://scripts/gameplay/weapon_arsenal.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")


func test_fuzz_weapon_arsenal_switching_and_firing() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var arsenal := WeaponArsenal.new(gm.ammo)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(120):
		if i == 20:
			gm.reclaim_part(gm.BodyPart.ARM_LEFT)
		elif i == 40:
			gm.reclaim_part(gm.BodyPart.ARM_RIGHT)
		elif i == 60:
			gm.reclaim_equipment(Equipment.Slot.WEAPON, "short_gladius_sword")
		elif i == 80:
			gm.grant_magic_spear()
		arsenal.tick(rng.randf_range(0.0, 1.5), gm)
		arsenal.cycle_weapon(rng.randi_range(-2, 2), gm)
		var shot := arsenal.try_fire(gm)
		assert_gte(float(shot["damage"]), 0.0)
		arsenal.reload_current()
