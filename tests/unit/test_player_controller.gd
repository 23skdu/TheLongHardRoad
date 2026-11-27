extends GutTest

const PlayerController := preload("res://scripts/world/player_controller.gd")
const EnemyActor := preload("res://scripts/world/enemy_actor.gd")
const ProjectilePool := preload("res://scripts/world/projectile_pool.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")

var gm: Node
var audio: Node
var player: CharacterBody3D


func before_each() -> void:
	gm = GameManagerScript.new()
	audio = AudioManagerScript.new()
	player = PlayerController.new()
	add_child_autofree(gm)
	add_child_autofree(audio)
	add_child_autofree(player)
	player.setup_controller(gm, audio)


func test_movement_gating_look_mouse_capture_and_view_model() -> void:
	player.set_mouse_captured(true)
	assert_true(player.mouse_captured)
	player.set_mouse_captured(false)
	assert_false(player.mouse_captured)

	player.apply_look(0.5, 0.3)
	assert_almost_eq(player.pitch, 0.3, 0.001)
	var slow: Vector3 = player.compute_step_velocity(Vector2(0, -1), true, false, false, 0.016)
	assert_almost_eq(Vector2(slow.x, slow.z).length(), 2.5, 0.05)

	gm.reclaim_part(gm.BodyPart.LEG_LEFT)
	var one_leg: Vector3 = player.compute_step_velocity(Vector2(0, -1), false, false, false, 0.016)
	assert_almost_eq(Vector2(one_leg.x, one_leg.z).length(), 3.75, 0.05)

	gm.reclaim_part(gm.BodyPart.LEG_RIGHT)
	gm.reclaim_equipment(Equipment.Slot.BOOTS, "boots")
	var fast: Vector3 = player.compute_step_velocity(Vector2(0, -1), true, false, false, 0.016)
	assert_gt(Vector2(fast.x, fast.z).length(), 8.0)

	player.refresh_view_model()
	player._ensure_body_nodes()
	assert_not_null(player.left_arm_rig)
	assert_not_null(player.right_arm_rig)
	var left_hand: Node = player.left_arm_rig.get_node_or_null("Hand")
	assert_not_null(left_hand)
	assert_not_null(left_hand.get_node_or_null("ThumbBase"))
	assert_not_null(left_hand.get_node_or_null("Finger_0"))
	assert_not_null(left_hand.get_node_or_null("FingerTip_3"))
	var tmp_rig: Node3D = player._build_human_arm_rig("TmpArm", 1.0)
	player._apply_arm_materials(tmp_rig, null, null)
	assert_not_null(tmp_rig.get_node_or_null("Forearm"))
	tmp_rig.free()
	var m: MeshInstance3D = player._make_limb_mesh("Tmp", Vector3.ZERO, Vector3.ONE)
	assert_not_null(m)
	m.free()


func test_shield_parry_block_and_incoming_damage() -> void:
	assert_false(player.set_shield_blocking(true))
	var raw: Dictionary = player.apply_incoming_damage(20.0)
	assert_eq(float(raw["taken"]), 20.0)

	gm.reclaim_equipment(Equipment.Slot.SHIELD, "shield")
	assert_true(player.set_shield_blocking(true))
	var parried: Dictionary = player.apply_incoming_damage(20.0)
	assert_true(bool(parried["parried"]))
	assert_gt(float(parried["reflected"]), 0.0)
	gm.shield.tick(1.0)
	var blocked: Dictionary = player.apply_incoming_damage(20.0)
	assert_false(bool(blocked["parried"]))
	assert_lt(float(blocked["taken"]), 20.0)
	assert_false(player.set_shield_blocking(false))


func test_combat_wall_occlusion_slots_left_hand_and_pooled_projectiles() -> void:
	var target := EnemyActor.new()
	add_child_autofree(target)
	target.setup_enemy("ghost")
	target.global_position = Vector3(0, 0, -2.0)

	# Wall occlusion blocks attack through solid walls.
	assert_false(player.has_line_of_sight(Vector3.ZERO, Vector3(0, 0, -3.0), func(_p: Vector3) -> bool: return true))
	assert_true(player.has_line_of_sight(Vector3.ZERO, Vector3(0, 0, -3.0), func(_p: Vector3) -> bool: return false))
	var blocked_shot: Dictionary = player.perform_attack([target], "", func(_p: Vector3) -> bool: return true)
	assert_eq(int(blocked_shot["hits"]), 0)
	player.arsenal.tick(0.5, gm)

	var melee: Dictionary = player.perform_attack([target])
	assert_true(bool(melee["fired"]))
	assert_eq(int(melee["hits"]), 1)

	gm.reclaim_part(gm.BodyPart.ARM_LEFT)
	gm.reclaim_part(gm.BodyPart.ARM_RIGHT)
	gm.grant_magic_spear()
	assert_true(player.select_weapon_slot(4))
	assert_eq(player.arsenal.current_id, "pistol")
	assert_true(player.select_weapon_by_id("pistol"))
	assert_ne(player.cycle_active_weapon(1), "")
	assert_true(player.select_weapon_by_id("pistol"))
	player.arsenal.current_weapon().mag_ammo = 0
	assert_gt(player.reload_active_weapon(), 0)

	var left_res: Dictionary = player.perform_left_hand_attack([target])
	assert_true(bool(left_res["fired"]))

	# Pooled projectile launch when firing into open corridor.
	var pool := ProjectilePool.new()
	pool.initialize(self, 4)
	player.attach_projectile_pool(pool)
	assert_true(player.select_weapon_by_id("plasma_rifle"))
	var pooled_shot: Dictionary = player.perform_attack([])
	assert_true(bool(pooled_shot["fired"]))
	assert_eq(pool.active_count(), 1)
	pool.clear()

	assert_true(player.select_weapon_by_id("magic_spear"))
	var spear_hit: Dictionary = player.perform_attack([target])
	assert_true(bool(spear_hit["fired"]))
	assert_false(target.is_alive())
	player._play_attack_sfx("kick")
	player._play_sfx("ui_click")
