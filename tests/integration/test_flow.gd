extends GutTest

## End-to-end integration tests verifying shipped scenes, boss-defeat body-part
## reclamation (Set 1), Level 12 Magic Spear drop (Set 2), and Level 18 escape
## from Hell victory (Set 3).

const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const LevelTransition := preload("res://scripts/gameplay/level_transition.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const GameState := preload("res://scripts/gameplay/game_state.gd")


func after_each() -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").stop_all()


func test_main_menu_scene_loads_with_skull_emblem_and_controls() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(menu)
	assert_eq(String(menu.name), "MainMenu")
	var btn = menu.get_node_or_null("StartButton")
	assert_not_null(btn)
	assert_eq(btn.text, "Descend")
	assert_true(btn.pressed.is_connected(menu._on_start_pressed))
	assert_not_null(menu.get_node_or_null("SkullEmblem"))


func test_level_1_scene_loads_with_maze_player_ghosts_and_boss() -> void:
	var level = load("res://scenes/level_1.tscn").instantiate()
	add_child_autofree(level)
	assert_true(level is Node3D)
	assert_gt(level.get_child_count(), 0)
	assert_not_null(level.player)
	assert_not_null(level.boss_actor)
	for e in level.enemies:
		assert_eq(e.archetype_id, "ghost")


func test_all_18_campaign_scenes_load_and_validate() -> void:
	for s in range(1, 4):
		for l in range(1, 7):
			var path := LevelTransition.scene_path(s, l)
			assert_true(ResourceLoader.exists(path), "Missing scene: " + path)
			var packed := load(path)
			assert_not_null(packed)
			var inst = packed.instantiate()
			inst.auto_build = false
			add_child_autofree(inst)
			assert_eq(inst.set_number, s)
			assert_eq(inst.level_number, l)


func test_integration_set1_boss_defeat_grants_body_part_and_clue() -> void:
	var gm := GameManagerScript.new()
	var audio := AudioManagerScript.new()
	add_child_autofree(gm)
	add_child_autofree(audio)
	var level = load("res://scenes/set1_level1.tscn").instantiate()
	level.auto_build = false
	add_child_autofree(level)
	assert_true(level.build_level(1, 1, gm, audio, null))

	# Defeat a Set 1 ghost and collect its under-tongue coin.
	var ghost = level.enemies[0]
	ghost.receive_damage(200.0, gm)
	assert_gt(gm.coin_count(), 0)

	# Defeat Set 1 Level 1 boss -> Left Leg + Memory I + exit unlocked.
	level.boss_actor.receive_damage(500.0, gm)
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	assert_gt(gm.clues.size(), 0)
	assert_true(level.exit_unlocked)
	level.player.position = level.exit_pos
	assert_eq(level.try_exit_level(), "res://scenes/set1_level2.tscn")


func test_integration_level12_big_boss_grants_boots_and_magic_spear() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var level = load("res://scenes/set2_level6.tscn").instantiate()
	level.auto_build = false
	add_child_autofree(level)
	assert_true(level.build_level(2, 6, gm, null, null))
	assert_false(gm.has_magic_spear)
	level.boss_actor.receive_damage(2000.0, gm)
	assert_true(gm.equipment.has_item(Equipment.Slot.BOOTS))
	assert_true(gm.has_magic_spear)
	assert_true(level.exit_unlocked)


func test_integration_level18_final_boss_triggers_victory_and_full_truth() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var level = load("res://scenes/set3_level6.tscn").instantiate()
	level.auto_build = false
	add_child_autofree(level)
	assert_true(level.build_level(3, 6, gm, null, null))
	level.boss_actor.receive_damage(5000.0, gm)
	assert_eq(gm.game_state.state, GameState.State.VICTORY)
	assert_true(level.hud.victory_panel.visible)
	level.player.position = level.exit_pos
	assert_eq(level.try_exit_level(), "victory")
	assert_true(gm.campaign_complete())
