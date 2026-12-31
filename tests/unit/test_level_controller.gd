extends GutTest

const LevelController := preload("res://scripts/world/level_controller.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const SaveData := preload("res://scripts/gameplay/save_data.gd")
const Pickup := preload("res://scripts/gameplay/pickup.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")

var gm: Node
var audio: Node
var level: Node3D


func before_each() -> void:
	gm = GameManagerScript.new()
	audio = AudioManagerScript.new()
	level = LevelController.new()
	level.auto_build = false
	add_child_autofree(gm)
	add_child_autofree(audio)
	add_child_autofree(level)


func after_each() -> void:
	if audio != null and audio.has_method("stop_all"):
		audio.stop_all()
	SaveData.delete_slot(0)
	SaveData.delete_slot(1)


func test_build_level_multimesh_merged_colliders_ceiling_and_wall_check() -> void:
	assert_true(level.build_level(1, 1, gm, audio, null))
	assert_not_null(level.player)
	assert_not_null(level.boss_actor)
	assert_not_null(level.hud)
	assert_not_null(level.projectile_pool)
	assert_gt(level.enemies.size(), 0)
	assert_gt(level.clue_markers.size(), 0)
	assert_gt(level.pickup_markers.size(), 0)
	assert_gt(level.all_targets().size(), 1)
	assert_gt(level.merged_wall_collider_count, 0)
	var maze_geo := level.get_node_or_null("MazeGeometry")
	assert_not_null(maze_geo.get_node_or_null("WallMultiMesh"))
	assert_not_null(maze_geo.get_node_or_null("MergedWallColliders"))
	assert_not_null(maze_geo.get_node_or_null("HellCeiling"))

	assert_true(level.is_world_point_wall(level.cell_to_world(Vector2i(0, 0))))
	assert_false(level.is_world_point_wall(level.cell_to_world(level.maze_data["spawn"])))
	var rects: Array[Rect2i] = LevelController.merge_wall_rects(
		level.maze_data["grid"],
		int(level.maze_data["width"]),
		int(level.maze_data["height"])
	)
	assert_eq(rects.size(), level.merged_wall_collider_count)
	var cell: Vector2i = level.world_to_cell(level.cell_to_world(Vector2i(2, 3)))
	assert_eq(cell, Vector2i(2, 3))


func test_interact_clues_pickups_world_drops_boss_defeat_and_exit() -> void:
	assert_true(level.build_level(2, 1, gm, audio, null))
	level.player.position = level.exit_pos
	assert_eq(level.try_exit_level(), "locked")

	# Physical world coin drop collection.
	var drop_pos := Vector3(12.0, 0.0, 12.0)
	level.spawn_world_drop("coin", drop_pos, "Gold Coin", Pickup.new(Pickup.Type.COIN, gm.Coin.GOLD))
	level.player.position = drop_pos
	assert_eq(level.collect_nearby_drops(drop_pos), 1)
	assert_eq(gm.coin_count(), 25)

	level.player.position = level.clue_markers[0]["pos"]
	assert_eq(level.interact_nearby(), "clue")
	assert_eq(gm.clues.size(), 1)

	level.player.position = level.pickup_markers[0]["pos"]
	gm.vitals.health = 50.0
	assert_eq(level.interact_nearby(), "pickup")

	level.player.position = level.checkpoint_pos
	assert_eq(level.interact_nearby(), "checkpoint")

	level.player.position = level.shrine_pos
	assert_eq(level.interact_nearby(), "shrine")
	level._on_upgrade_purchased("heal_pack")
	level._on_save_requested(1)
	var shot_res: Dictionary = level.take_screenshot("user://test_lc_shots", "lc")
	assert_true(shot_res.has("ok"))
	level._on_screenshot_requested()

	level.boss_actor.receive_damage(1000.0, gm)
	assert_true(level.exit_unlocked)
	assert_true(gm.equipment.has_item(gm.equipment.Slot.WEAPON))
	assert_true(level.hud.dialogue_panel.visible)
	assert_true(level.hud.vision_panel.visible)

	level.player.position = level.exit_pos
	var next_scene: String = level.try_exit_level()
	assert_eq(next_scene, "res://scenes/set2_level2.tscn")
	assert_eq(int(level.telemetry.totals["levels_cleared"]), 1)
	assert_eq(int(level.telemetry.totals["clues_found"]), 1)
	assert_eq(int(level.telemetry.totals["bosses_defeated"]), 1)
	assert_gte(int(level.telemetry.totals["screenshots_taken"]), 2)


func test_set_3_lava_hazards_toll_gate_and_callbacks() -> void:
	assert_true(level.build_level(3, 1, gm, audio, null))
	assert_gt(level.lava_hazards.size(), 0)
	assert_true(level.check_lava_hazard(level.lava_hazards[0], 0.1))
	assert_lt(gm.vitals.health, gm.vitals.max_health)

	level.boss_actor.receive_damage(2000.0, gm)
	level.player.position = level.exit_pos
	assert_eq(level.try_exit_level(), "toll_required")
	gm.add_coin(gm.Coin.GOLD)
	assert_eq(level.try_exit_level(), "res://scenes/set3_level2.tscn")

	level._on_weapon_changed("pistol")
	level._on_enemy_defeated(null, 5)
	level._on_boss_phase_changed(null, 1)
	level._on_boss_defeated(null, {"reward_label": "Test", "memory_fragment": "Mem", "reward_type": ""})
	level._on_player_damaged({"taken": 5.0})
	level._on_player_died()
	level._on_resume_requested()
	level._on_main_menu_requested()
	level._on_retry_requested()
	level._refresh_hud()
	level._clear_dynamic_children()
	level._build_environment_and_maze()
	level._spawn_player()
	level._spawn_enemies_and_boss()
	level._spawn_zagreus()
	level._spawn_landmarks()
	level._setup_hud()
	var b: MeshInstance3D = level._spawn_beacon("TmpBeacon", Vector3.ZERO, Color.RED)
	assert_not_null(b)


func test_set_3_past_life_relic_world_drops_fire_resist_medallion_and_locket() -> void:
	assert_true(level.build_level(3, 3, gm, audio, null))
	assert_true(level._is_melee_weapon("gladius"))
	assert_true(level._is_melee_weapon("left_punch"))
	assert_false(level._is_melee_weapon("pistol"))

	# Baseline lava hazard deals 6.0 HP (no armor, no Acquittal Seal).
	gm.vitals.armor = 0.0
	gm.vitals.health = gm.vitals.max_health
	assert_true(level.check_lava_hazard(level.lava_hazards[0], 1.0))
	assert_almost_eq(gm.vitals.health, 94.0, 0.01)

	# Silver Acquittal Seal reduces lava hazard damage by 25% (6.0 -> 4.5).
	gm.reclaim_relic(PastLifeRelics.Relic.ACQUITTAL_SEAL)
	gm.vitals.armor = 0.0
	gm.vitals.health = gm.vitals.max_health
	assert_true(level.check_lava_hazard(level.lava_hazards[0], 1.0))
	assert_almost_eq(gm.vitals.health, gm.vitals.max_health - 4.5, 0.01)

	# Cracked Bronze Medallion restores armor on enemy defeat.
	gm.reclaim_relic(PastLifeRelics.Relic.BRONZE_MEDALLION)
	gm.vitals.armor = 10.0
	level._on_enemy_defeated(null, 5)
	assert_almost_eq(gm.vitals.armor, 16.0, 0.01)

	# Defeating Set 3 Level 3 boss drops Charred Family Locket + world relic drop.
	level.boss_actor.receive_damage(2000.0, gm)
	assert_true(gm.has_relic(PastLifeRelics.Relic.FAMILY_LOCKET))
	var found_relic_drop := false
	for d in level.world_drops:
		if str(d["kind"]) == "past_life_relic" and str(d["label"]) == "Charred Family Locket":
			found_relic_drop = true
	assert_true(found_relic_drop)
	assert_true(level.hud.banner_label.text.contains("Charred Family Locket"))
	assert_true(level.hud.vision_label.text.contains("Family Locket"))

	# Charred Family Locket heals on melee kill, NOT on ranged kill.
	gm.vitals.health = 50.0
	level.player.last_weapon_id = "pistol"
	level._on_enemy_defeated(null, 5)
	assert_almost_eq(gm.vitals.health, 50.0, 0.01)
	level.player.last_weapon_id = "gladius"
	level._on_enemy_defeated(null, 5)
	assert_almost_eq(gm.vitals.health, 55.0, 0.01)


func test_zagreus_spawns_on_all_18_levels_and_is_unattackable() -> void:
	for s in range(1, 4):
		for l in range(1, 7):
			assert_true(level.build_level(s, l, gm, audio, null))
			assert_not_null(level.zagreus, "Zagreus must exist on Set %d Level %d" % [s, l])
			assert_eq(level.zagreus.name, "Zagreus")
			assert_false(level.zagreus.can_attack())
			assert_false(level.zagreus.can_be_attacked())
			assert_false(level.zagreus in level.enemies)
			assert_false(level.zagreus in level.all_targets())
	# Stepping Zagreus in Level 18 leaves fading red paw prints and never harms player.
	var hp_before: float = gm.vitals.health
	for _i in range(20):
		level.zagreus.step_cat(0.1, level.player.position, audio)
	assert_gt(level.zagreus.active_paw_print_count(), 0)
	assert_almost_eq(gm.vitals.health, hp_before, 0.001)


func test_walkover_pickups_heal_without_interact() -> void:
	assert_true(level.build_level(1, 1, gm, audio, null))
	var health_marker: Dictionary = {}
	for pm in level.pickup_markers:
		if pm["pickup"].type == Pickup.Type.HEALTH:
			health_marker = pm
			break
	assert_false(health_marker.is_empty(), "Level must spawn at least one health pickup")
	gm.vitals.health = 50.0
	level.player.position = health_marker["pos"]
	level._physics_process(0.016)
	assert_true(bool(health_marker["collected"]))
	assert_almost_eq(gm.vitals.health, 75.0, 0.01)
	# Health gain must be obvious: floating "+HP" label, banner, and heal flash.
	assert_true(level.hud.heal_label.visible)
	assert_eq(level.hud.heal_label.text, "+25 HP")
	assert_true(level.hud.banner_label.text.contains("+25 HP"))
	assert_gt(level.hud.heal_flash_alpha, 0.0)
	assert_eq(level._current_health(), 75.0)
	level._show_heal_feedback(10.0)
	assert_eq(level.hud.heal_label.text, "+10 HP")
	level._show_heal_feedback(0.0)
	assert_eq(level.hud.heal_label.text, "+10 HP")
	assert_eq(level.collect_nearby_pickups(health_marker["pos"]), 0)


class MockSceneSwitcher extends RefCounted:
	var last_path: String = ""
	var call_count: int = 0
	func go_to(path: String) -> void:
		last_path = path
		call_count += 1


func test_defeating_boss_automatically_advances_to_next_level() -> void:
	var switcher := MockSceneSwitcher.new()
	assert_true(level.build_level(1, 1, gm, audio, switcher))
	level.boss_actor.receive_damage(500.0, gm)
	assert_true(level.exit_unlocked)
	assert_eq(switcher.call_count, 1)
	assert_eq(switcher.last_path, "res://scenes/set1_level2.tscn")
	assert_eq(gm.current_level, 2)
	assert_eq(level.try_exit_level(), "res://scenes/set1_level2.tscn")
	assert_eq(switcher.call_count, 1)


func test_level2_arena_health_and_full_heal_on_boss_defeat() -> void:
	assert_true(level.build_level(1, 2, gm, audio, null))
	var health_count := 0
	var arena_count := 0
	for pm in level.pickup_markers:
		if pm["pickup"].type == Pickup.Type.HEALTH:
			health_count += 1
			if str(pm["node"].name).begins_with("HealthPickup_Arena"):
				arena_count += 1
	assert_eq(arena_count, 2)
	assert_gte(health_count, 6)
	# Killing the boss fully heals and permanently raises max HP/armor by 10.
	gm.vitals.health = 25.0
	level.boss_actor.receive_damage(500.0, gm)
	assert_true(level.exit_unlocked)
	assert_eq(gm.bosses_defeated_count, 1)
	assert_almost_eq(gm.boss_vitality_bonus(), 10.0, 0.001)
	assert_almost_eq(gm.vitals.max_health, 110.0, 0.01)
	assert_almost_eq(gm.vitals.max_armor, 110.0, 0.01)
	assert_almost_eq(gm.vitals.health, gm.vitals.max_health, 0.01)
	assert_eq(level.hud.heal_label.text, "+85 HP")
	assert_true(level.hud.banner_label.text.contains("Fully healed"))


func test_walkover_armor_pickups_restores_and_left_at_full_armor() -> void:
	assert_true(level.build_level(2, 1, gm, audio, null))
	var armor_markers: Array = []
	for pm in level.pickup_markers:
		if pm["pickup"].type == Pickup.Type.ARMOR:
			armor_markers.append(pm)
	assert_gte(armor_markers.size(), 2)
	gm.vitals.armor = 10.0
	assert_false(level._armor_is_full())
	assert_almost_eq(level._current_armor(), 10.0, 0.001)
	level.player.position = armor_markers[0]["pos"]
	assert_eq(level.collect_nearby_pickups(armor_markers[0]["pos"]), 1)
	assert_true(bool(armor_markers[0]["collected"]))
	assert_almost_eq(gm.vitals.armor, 30.0, 0.01)
	# At full armor the next plate stays in place until armor is missing.
	gm.vitals.armor = gm.vitals.max_armor
	assert_true(level._armor_is_full())
	level.player.position = armor_markers[1]["pos"]
	level._physics_process(0.016)
	assert_false(bool(armor_markers[1]["collected"]))


func test_pickup_magnetism_drifts_nearby_health_toward_player() -> void:
	assert_true(level.build_level(1, 1, gm, audio, null))
	var start_pos := Vector3(20.0, 0.0, 20.0)
	var node: MeshInstance3D = level._spawn_beacon("MagnetTestBeacon", start_pos, Color(1.0, 0.90, 0.20))
	level.pickup_markers.clear()
	level.pickup_markers.append({
		"pos": start_pos,
		"pickup": Pickup.new(Pickup.Type.HEALTH, 25.0),
		"collected": false,
		"node": node,
	})
	var health_marker: Dictionary = level.pickup_markers[0]
	gm.vitals.health = 50.0
	var near_pos: Vector3 = start_pos + Vector3(3.0, 0.0, 0.0)
	assert_eq(level.collect_nearby_pickups(near_pos, 6.25, 0.5), 0)
	assert_false(bool(health_marker["collected"]))
	assert_almost_eq(gm.vitals.health, 50.0, 0.001)
	assert_lt(near_pos.distance_to(health_marker["pos"]), 3.0)
	var node_pos: Vector3 = (health_marker["node"] as Node3D).global_position
	assert_almost_eq(node_pos.distance_to(health_marker["pos"] + Vector3(0.0, 0.55, 0.0)), 0.0, 0.01)
	# Walking onto the drifted draught still collects and heals.
	assert_eq(level.collect_nearby_pickups(health_marker["pos"]), 1)
	assert_almost_eq(gm.vitals.health, 75.0, 0.01)


func test_focus_loss_auto_pauses_game() -> void:
	assert_true(level.build_level(1, 1, gm, audio, null))
	assert_true(gm.game_state.is_playing())
	level._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_false(gm.game_state.is_playing())
	assert_true(level.hud.pause_panel.visible)
	# A second focus-out while already paused is a no-op.
	level._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_false(gm.game_state.is_playing())
	level._pause_game()
	assert_true(level.hud.pause_panel.visible)


func test_separate_enemies_pushes_overlapping_enemies_apart() -> void:
	assert_true(level.build_level(1, 1, gm, audio, null))
	assert_gte(level.enemies.size(), 2)
	var e0: Node3D = level.enemies[0]
	var e1: Node3D = level.enemies[1]
	var pos0: Vector3 = e0.position
	var pos1: Vector3 = e1.position
	e0.position = e1.position
	assert_gt(level.separate_enemies(), 0)
	var apart: float = e0.global_position.distance_to(e1.global_position)
	assert_gte(apart, 1.19)
	# Restoring the distinct spawn cells leaves nothing overlapping.
	e0.position = pos0
	e1.position = pos1
	assert_eq(level.separate_enemies(), 0)


func test_walkover_clues_and_checkpoint_without_interact() -> void:
	assert_true(level.build_level(1, 1, gm, audio, null))
	assert_eq(level.collect_nearby_clues(Vector3(99999.0, 0.0, 99999.0)), 0)
	assert_false(level.check_checkpoint(Vector3(99999.0, 0.0, 99999.0)))
	var clue_marker: Dictionary = level.clue_markers[0]
	level.player.position = clue_marker["pos"]
	level._physics_process(0.016)
	assert_true(bool(clue_marker["collected"]))
	assert_eq(gm.clues.size(), 1)
	assert_eq(level.collect_nearby_clues(clue_marker["pos"]), 0)
	level.player.position = level.checkpoint_pos
	level._physics_process(0.016)
	assert_true(level.checkpoint_triggered)
	assert_false(level.check_checkpoint(level.checkpoint_pos))


func test_health_pickup_left_in_place_at_full_health() -> void:
	assert_true(level.build_level(1, 1, gm, audio, null))
	var health_marker: Dictionary = {}
	for pm in level.pickup_markers:
		if pm["pickup"].type == Pickup.Type.HEALTH:
			health_marker = pm
			break
	assert_false(health_marker.is_empty(), "Level must spawn at least one health pickup")
	gm.vitals.health = gm.vitals.max_health
	assert_true(level._health_is_full())
	assert_almost_eq(level._current_health(), gm.vitals.max_health, 0.001)
	level.player.position = health_marker["pos"]
	level._physics_process(0.016)
	assert_false(bool(health_marker["collected"]))
	assert_almost_eq(gm.vitals.health, gm.vitals.max_health, 0.001)
	assert_false(level.hud.heal_label.visible)
	# Once hurt, passing over the same draught consumes it and shows feedback.
	gm.vitals.health = 50.0
	assert_false(level._health_is_full())
	assert_eq(level.collect_nearby_pickups(health_marker["pos"]), 1)
	assert_true(bool(health_marker["collected"]))
	assert_almost_eq(gm.vitals.health, 75.0, 0.01)
	assert_eq(level.hud.heal_label.text, "+25 HP")
