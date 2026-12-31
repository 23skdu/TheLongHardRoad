extends GutTest

const LevelController := preload("res://scripts/world/level_controller.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")


func test_fuzz_level_controller_builds_random_campaign_levels() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	for _i in range(6):
		var s := rng.randi_range(1, 3)
		var l := rng.randi_range(1, 6)
		var lvl := LevelController.new()
		lvl.auto_build = false
		add_child_autofree(lvl)
		assert_true(lvl.build_level(s, l, gm, null, null))
		assert_gt(lvl.all_targets().size(), 0)
		assert_eq(lvl.collect_nearby_clues(Vector3(99999.0, 0.0, 99999.0)), 0)
		assert_false(lvl.check_checkpoint(Vector3(99999.0, 0.0, 99999.0)))
		var heal_amt: float = rng.randf_range(-10.0, 120.0)
		lvl._show_heal_feedback(heal_amt)
		if heal_amt > 0.0:
			assert_eq(lvl.hud.heal_label.text, "+%d HP" % int(round(heal_amt)))
			assert_true(lvl.hud.heal_label.visible)
		assert_false(lvl._health_is_full() and lvl._current_health() < 0.0)
