extends GutTest

const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const LevelValidator := preload("res://scripts/gameplay/level_validator.gd")


func test_all_18_mazes_generate_and_pass_reachability_validation() -> void:
	for s in range(1, 4):
		for l in range(1, 7):
			var maze := MazeGenerator.generate(s, l)
			assert_false(maze.is_empty(), "Empty maze at %d-%d" % [s, l])
			var check := LevelValidator.validate_maze(maze)
			assert_true(bool(check["valid"]), "Invalid maze %d-%d: %s" % [s, l, str(check["errors"])])
			assert_gte(int(maze["width"]), 17)
			assert_gte(int(maze["height"]), 17)
			assert_gt(int(check["reachable_count"]), 60)
			if s >= 2:
				assert_gte((maze["shrine"] as Vector2i).x, 0)


func test_generate_is_deterministic_and_invalid_indices_empty() -> void:
	var a := MazeGenerator.generate(2, 3)
	var b := MazeGenerator.generate(2, 3)
	assert_eq(a["grid"], b["grid"])
	assert_eq(a["grid_flat"], b["grid_flat"])
	assert_eq(MazeGenerator.cell_at(a, 0, 0), MazeGenerator.CELL_WALL)
	assert_eq(MazeGenerator.cell_at(a, 1, 1), MazeGenerator.CELL_FLOOR)
	assert_eq(MazeGenerator.cell_at(a, -1, -1), MazeGenerator.CELL_WALL)
	assert_eq(a["boss_cell"], b["boss_cell"])
	assert_true(MazeGenerator.generate(0, 1).is_empty())
	assert_eq(MazeGenerator._pick_unused([], 0, {}), Vector2i(-1, -1))
