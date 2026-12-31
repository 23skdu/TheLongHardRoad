extends GutTest

## End-to-end integration tests verifying shipped scenes, boss-defeat body-part
## reclamation (Set 1), Level 12 Magic Spear drop (Set 2), and Level 18 escape
## from Hell victory (Set 3).

const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const LevelTransition := preload("res://scripts/gameplay/level_transition.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const GameState := preload("res://scripts/gameplay/game_state.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")
const SaveData := preload("res://scripts/gameplay/save_data.gd")
const WeaponArsenal := preload("res://scripts/gameplay/weapon_arsenal.gd")


func after_each() -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").stop_all()


func test_main_menu_scene_loads_with_skull_emblem_and_controls() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(menu)
	assert_eq(String(menu.name), "MainMenu")
	var btn = menu.get_node_or_null("StartButton")
	assert_not_null(btn)
	assert_eq(btn.text, "Ascend")
	assert_true(btn.pressed.is_connected(menu._on_start_pressed))
	assert_not_null(menu.get_node_or_null("SkullEmblem"))
	var ver_lbl = menu.get_node_or_null("VersionLabel")
	assert_not_null(ver_lbl)
	assert_true(str(ver_lbl.text).begins_with("v"))
	assert_true(str(ver_lbl.text).contains("("))
	assert_false(str(ver_lbl.text).contains("(dev)"))
	assert_not_null(menu.get_node_or_null("ThemeBar"))
	var before_song: String = menu.active_theme_id
	var after_song: String = menu.switch_theme_song(1)
	assert_ne(after_song, before_song)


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


func test_integration_level11_grants_greaves_and_boots_and_level12_grants_only_magic_spear() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var level11 = load("res://scenes/set2_level5.tscn").instantiate()
	level11.auto_build = false
	add_child_autofree(level11)
	assert_true(level11.build_level(2, 5, gm, null, null))
	assert_false(gm.equipment.has_item(Equipment.Slot.GREAVES))
	assert_false(gm.equipment.has_item(Equipment.Slot.BOOTS))
	level11.boss_actor.receive_damage(2000.0, gm)
	assert_true(gm.equipment.has_item(Equipment.Slot.GREAVES))
	assert_true(gm.equipment.has_item(Equipment.Slot.BOOTS))
	assert_false(gm.has_magic_spear)
	assert_true(level11.exit_unlocked)

	# Fresh GameManager confirms Level 12 boss grants ONLY Magic Spear (not Boots).
	var gm12 := GameManagerScript.new()
	add_child_autofree(gm12)
	var level12 = load("res://scenes/set2_level6.tscn").instantiate()
	level12.auto_build = false
	add_child_autofree(level12)
	assert_true(level12.build_level(2, 6, gm12, null, null))
	assert_false(gm12.has_magic_spear)
	level12.boss_actor.receive_damage(2000.0, gm12)
	assert_true(gm12.has_magic_spear)
	assert_false(gm12.equipment.has_item(Equipment.Slot.BOOTS))
	assert_true(level12.exit_unlocked)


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


func test_integration_set3_all_six_bosses_drop_past_life_relics_and_reveal_identity() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	for p in gm.BODY_PART_ORDER:
		gm.reclaim_part(p)
	for s in Equipment.Slot.values():
		gm.reclaim_equipment(s, "gear_%d" % int(s))
	gm.grant_magic_spear()
	for _i in range(6):
		gm.add_coin(gm.Coin.GOLD)

	var arsenal := WeaponArsenal.new(gm.ammo)
	var base_spear_dmg: float = arsenal.compute_damage("magic_spear", gm)
	var base_max_hp: float = gm.vitals.max_health
	var base_max_armor: float = gm.vitals.max_armor

	for l in range(1, 7):
		var path := LevelTransition.scene_path(3, l)
		var level = load(path).instantiate()
		level.auto_build = false
		add_child_autofree(level)
		assert_true(level.build_level(3, l, gm, null, null))

		var expected_relic: int = PastLifeRelics.RELIC_ORDER[l - 1]
		var relic_spec: Dictionary = PastLifeRelics.get_spec(expected_relic)
		assert_false(gm.has_relic(expected_relic))

		level.boss_actor.receive_damage(5000.0, gm)
		assert_true(gm.has_relic(expected_relic))
		assert_eq(gm.relic_count(), l)
		assert_true(gm.has_clue(str(relic_spec["clue"])))
		assert_true(level.hud.relics_label.text.contains("%d/6" % l))
		var saw_world_relic := false
		for d in level.world_drops:
			if str(d["kind"]) == "past_life_relic" and str(d["label"]) == str(relic_spec["name"]):
				saw_world_relic = true
		assert_true(saw_world_relic)

		match l:
			1:
				var coins_before: int = gm.coin_count()
				gm.add_coin(gm.Coin.GOLD)
				assert_eq(gm.coin_count(), coins_before + 30)
			2:
				gm.vitals.armor = 20.0
				level._on_enemy_defeated(null, 5)
				assert_almost_eq(gm.vitals.armor, 26.0, 0.01)
			3:
				# Relic +25 HP plus 3 boss-kill bonuses (+10 each).
				assert_almost_eq(gm.vitals.max_health, base_max_hp + 55.0, 0.01)
				gm.vitals.health = 60.0
				level.player.last_weapon_id = "gladius"
				level._on_enemy_defeated(null, 5)
				assert_almost_eq(gm.vitals.health, 65.0, 0.01)
			4:
				assert_almost_eq(arsenal.compute_damage("magic_spear", gm), base_spear_dmg + 10.0, 0.01)
				assert_almost_eq(gm.magic_spear.cooldown, 3.75, 0.001)
			5:
				# Relic +25 armor plus 5 boss-kill bonuses (+10 each).
				assert_almost_eq(gm.vitals.max_armor, base_max_armor + 75.0, 0.01)
				gm.vitals.armor = 0.0
				gm.vitals.health = gm.vitals.max_health
				assert_true(level.check_lava_hazard(level.lava_hazards[0], 1.0))
				assert_almost_eq(gm.vitals.health, gm.vitals.max_health - 4.5, 0.01)
			6:
				assert_true(gm.all_relics_reclaimed())
				assert_eq(gm.game_state.state, GameState.State.VICTORY)
				assert_true(level.hud.victory_panel.visible)
				assert_true(level.hud.victory_text.text.contains("PAST-LIFE RELICS RECOVERED (6/6)"))
				assert_true(level.hud.victory_text.text.contains("Marcus Vance"))
				for rid in PastLifeRelics.RELIC_ORDER:
					assert_true(level.hud.victory_text.text.contains(str(PastLifeRelics.get_spec(rid)["name"])))
				level.hud.toggle_codex(true)
				assert_true(level.hud.codex_text.text.contains("PAST-LIFE IDENTITY DOSSIER (6/6 RELICS)"))

		level.player.position = level.exit_pos
		var next_res: String = level.try_exit_level()
		if l < 6:
			assert_eq(next_res, LevelTransition.scene_path(3, l + 1))
		else:
			assert_eq(next_res, "victory")
			assert_true(gm.campaign_complete())

	# Save-slot persistence round-trip preserves all 6 relics, clues, and stat caps.
	var test_dir := "user://test_set3_integration_saves"
	assert_true(gm.save_to_slot(3, test_dir))
	var reloaded := GameManagerScript.new()
	assert_true(reloaded.load_from_slot(3, test_dir))
	assert_true(reloaded.all_relics_reclaimed())
	# Relic +25 plus 6 boss-kill bonuses (+10 each) survive the save round-trip.
	assert_almost_eq(reloaded.vitals.max_health, base_max_hp + 85.0, 0.01)
	assert_almost_eq(reloaded.vitals.max_armor, base_max_armor + 85.0, 0.01)
	assert_almost_eq(reloaded.magic_spear.cooldown, 3.75, 0.001)
	for rid in PastLifeRelics.RELIC_ORDER:
		assert_true(reloaded.has_clue(str(PastLifeRelics.get_spec(rid)["clue"])))
	reloaded.free()
	SaveData.delete_slot(3, test_dir)
