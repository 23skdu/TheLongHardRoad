extends GutTest

## Regression invariants for campaign progression and level routing.


func test_level_progression_never_exceeds_campaign_bounds() -> void:
	var lp = load("res://scripts/gameplay/level_progression.gd").new()
	for i in range(200):
		lp.advance()
		assert_true(lp.current_set >= 1 and lp.current_set <= 3)
		assert_true(lp.current_level >= 1 and lp.current_level <= 6)
	# Once clamped at the last level, further advances report failure.
	assert_false(lp.advance())


func test_game_manager_completes_only_after_final_level() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	for i in range(17):
		gm.advance_level()
		assert_false(gm.campaign_complete())
	gm.advance_level()
	assert_true(gm.campaign_complete())
	gm.free()


func test_level_transition_paths_stay_within_campaign() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	for s in range(1, 4):
		for l in range(1, 7):
			var path: String = lt.next_path(s, l)
			if s == 3 and l == 6:
				assert_eq(path, "")
			else:
				assert_true(path.begins_with("res://scenes/set"))
	assert_eq(lt.next_path(4, 1), "")
	assert_eq(lt.next_path(0, 3), "")
