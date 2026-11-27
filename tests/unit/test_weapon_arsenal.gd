extends GutTest

const WeaponArsenal := preload("res://scripts/gameplay/weapon_arsenal.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const Ammo := preload("res://scripts/gameplay/ammo.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")

var gm: Node
var arsenal: RefCounted


func before_each() -> void:
	gm = GameManagerScript.new()
	add_child_autofree(gm)
	arsenal = WeaponArsenal.new(gm.ammo)


func test_initial_unlocked_weapons_are_ghost_limbs_only() -> void:
	var unlocked: Array[String] = arsenal.unlocked_weapon_ids(gm)
	assert_eq(unlocked, ["left_punch", "right_punch", "kick"])
	assert_false(arsenal.is_unlocked("pistol", gm))
	assert_false(arsenal.is_unlocked("gladius", gm))
	assert_false(arsenal.is_unlocked("magic_spear", gm))
	assert_eq(arsenal.compute_damage("left_punch", gm), 5.0)


func test_reclaiming_limbs_and_equipment_unlocks_and_scales_weapons() -> void:
	gm.reclaim_part(gm.BodyPart.LEG_LEFT)
	assert_eq(arsenal.compute_damage("kick", gm), 20.0)

	gm.reclaim_part(gm.BodyPart.ARM_LEFT)
	assert_true(arsenal.is_unlocked("pistol", gm))
	assert_true(arsenal.is_unlocked("shotgun", gm))
	assert_eq(arsenal.compute_damage("left_punch", gm), 20.0)

	gm.reclaim_part(gm.BodyPart.ARM_RIGHT)
	assert_true(arsenal.is_unlocked("chaingun", gm))
	assert_true(arsenal.is_unlocked("rocket_launcher", gm))
	assert_true(arsenal.is_unlocked("plasma_rifle", gm))
	assert_eq(arsenal.compute_damage("right_punch", gm), 20.0)

	gm.reclaim_equipment(Equipment.Slot.WEAPON, "short_gladius_sword")
	assert_true(arsenal.is_unlocked("gladius", gm))
	assert_gt(arsenal.compute_damage("gladius", gm), 40.0)

	gm.grant_magic_spear()
	assert_true(arsenal.is_unlocked("magic_spear", gm))
	assert_eq(arsenal.compute_damage("magic_spear", gm), 50.0)


func test_select_cycle_fire_reload_and_magic_spear_cooldown() -> void:
	gm.reclaim_part(gm.BodyPart.ARM_LEFT)
	gm.grant_magic_spear()
	assert_true(arsenal.select_weapon("pistol", gm))
	assert_eq(arsenal.current_weapon().name, "Hellfire Pistol")
	var shot: Dictionary = arsenal.try_fire(gm)
	assert_true(bool(shot["fired"]))
	# Emptying magazine triggers reload from reserve.
	arsenal.current_weapon().mag_ammo = 0
	arsenal.tick(1.0, gm)
	assert_gt(arsenal.reload_current(), 0)

	var next_id: String = arsenal.cycle_weapon(1, gm)
	assert_ne(next_id, "pistol")

	assert_true(arsenal.select_weapon("magic_spear", gm))
	var spear_shot: Dictionary = arsenal.try_fire(gm)
	assert_true(bool(spear_shot["fired"]))
	assert_false(bool(arsenal.try_fire(gm)["fired"]))
	arsenal.tick(5.5, gm)
	assert_true(bool(arsenal.try_fire(gm)["fired"]))

	assert_true(arsenal.select_weapon_slot(4, gm))
	assert_eq(arsenal.current_id, "pistol")
	assert_false(arsenal.select_weapon_slot(0, gm))
	assert_false(arsenal.select_weapon_slot(99, gm))
	var left_res: Dictionary = arsenal.fire_left_hand(gm)
	assert_true(bool(left_res["fired"]))


func test_attach_ammo_and_build_weapons() -> void:
	var fresh_ammo := Ammo.new()
	fresh_ammo.add(Ammo.Type.BULLETS, 10)
	arsenal._build_weapons()
	arsenal.attach_ammo(fresh_ammo)
	assert_eq(arsenal.weapons["pistol"].ammo, fresh_ammo)
	assert_eq(arsenal.compute_damage("unknown", gm), 0.0)


func test_tribunal_writ_relic_boosts_damage_and_spear_cooldown() -> void:
	gm.grant_magic_spear()
	var base_punch: float = arsenal.compute_damage("left_punch", gm)
	var base_spear: float = arsenal.compute_damage("magic_spear", gm)
	gm.reclaim_relic(PastLifeRelics.Relic.TRIBUNAL_WRIT)
	assert_eq(arsenal.compute_damage("left_punch", gm), base_punch + 10.0)
	assert_eq(arsenal.compute_damage("magic_spear", gm), base_spear + 10.0)
	assert_true(arsenal.select_weapon("magic_spear", gm))
	assert_true(bool(arsenal.try_fire(gm)["fired"]))
	arsenal.tick(3.8, gm)
	assert_true(bool(arsenal.try_fire(gm)["fired"]))
