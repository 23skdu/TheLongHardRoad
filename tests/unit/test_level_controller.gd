extends GutTest

const LevelController := preload("res://scripts/world/level_controller.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const SaveData := preload("res://scripts/gameplay/save_data.gd")
const Pickup := preload("res://scripts/gameplay/pickup.gd")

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
	assert_eq(level.interact_nearby(), "pickup")

	level.player.position = level.checkpoint_pos
	assert_eq(level.interact_nearby(), "checkpoint")

	level.player.position = level.shrine_pos
	assert_eq(level.interact_nearby(), "shrine")
	level._on_upgrade_purchased("heal_pack")
	level._on_save_requested(1)

	level.boss_actor.receive_damage(1000.0, gm)
	assert_true(level.exit_unlocked)
	assert_true(gm.equipment.has_item(gm.equipment.Slot.WEAPON))
	assert_true(level.hud.dialogue_panel.visible)
	assert_true(level.hud.vision_panel.visible)

	level.player.position = level.exit_pos
	var next_scene: String = level.try_exit_level()
	assert_eq(next_scene, "res://scenes/set2_level2.tscn")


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
	level._spawn_landmarks()
	level._setup_hud()
	var b: MeshInstance3D = level._spawn_beacon("TmpBeacon", Vector3.ZERO, Color.RED)
	assert_not_null(b)
