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
