extends GutTest

## Regression invariants for campaign progression, level routing, scene presence,
## and Set 1 / Set 2 reward ordering.


func test_level_progression_never_exceeds_campaign_bounds() -> void:
	var lp = load("res://scripts/gameplay/level_progression.gd").new()
	for i in range(200):
		lp.advance()
		assert_true(lp.current_set >= 1 and lp.current_set <= 3)
		assert_true(lp.current_level >= 1 and lp.current_level <= 6)
	assert_false(lp.advance())


func test_game_manager_completes_only_after_final_level() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	for i in range(17):
		gm.advance_level()
		assert_false(gm.campaign_complete())
	gm.advance_level()
	assert_true(gm.campaign_complete())
	gm.free()


func test_level_transition_paths_stay_within_campaign_and_exist_on_disk() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	for s in range(1, 4):
		for l in range(1, 7):
			var cur_path: String = lt.scene_path(s, l)
			assert_true(ResourceLoader.exists(cur_path), "Missing scene: " + cur_path)
			var path: String = lt.next_path(s, l)
			if s == 3 and l == 6:
				assert_eq(path, "")
			else:
				assert_true(path.begins_with("res://scenes/set"))
				assert_true(ResourceLoader.exists(path), "Missing next scene: " + path)
	assert_eq(lt.next_path(4, 1), "")
	assert_eq(lt.next_path(0, 3), "")


func test_full_18_boss_campaign_rewards_yield_complete_body_gear_and_spear() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	for s in range(1, 4):
		for l in range(1, 7):
			gm.apply_boss_reward(s, l)
	assert_true(gm.all_parts_reclaimed())
	assert_true(gm.equipment.all_equipped())
	assert_true(gm.has_magic_spear)
	assert_true(gm.all_relics_reclaimed())
	assert_eq(gm.clues.size(), 24)
	gm.free()


func test_set3_past_life_relic_order_clues_and_save_invariants() -> void:
	var relics_script = load("res://scripts/gameplay/past_life_relics.gd")
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	for l in range(1, 7):
		var reward: Dictionary = gm.apply_boss_reward(3, l)
		var expected_relic: int = relics_script.RELIC_ORDER[l - 1]
		assert_eq(int(reward["reward_relic"]), expected_relic)
		assert_true(gm.has_relic(expected_relic))
		assert_true(gm.has_clue(str(reward["relic_clue"])))
	assert_true(gm.all_relics_reclaimed())
	var snap: Dictionary = gm.to_dict()
	var noisy_relics: Array = []
	noisy_relics.append_array(snap["past_life_relics"])
	noisy_relics.append_array(["corrupt", -9, 999, 0])
	snap["past_life_relics"] = noisy_relics
	var restored = load("res://scripts/autoload/game_manager.gd").new()
	restored.from_dict(snap)
	assert_eq(restored.relic_count(), 6)
	assert_true(restored.all_relics_reclaimed())
	assert_almost_eq(restored.magic_spear.cooldown, 3.75, 0.001)
	restored.free()
	gm.free()
