extends GutTest

const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")


func test_valid() -> void:
	var lv = load("res://scripts/gameplay/level_validator.gd")
	assert_true(lv.is_valid_level(1, 1))
	assert_true(lv.is_valid_level(3, 6))


func test_invalid() -> void:
	var lv = load("res://scripts/gameplay/level_validator.gd")
	assert_false(lv.is_valid_level(0, 1))
	assert_false(lv.is_valid_level(4, 1))
	assert_false(lv.is_valid_level(1, 7))


func test_total() -> void:
	var lv = load("res://scripts/gameplay/level_validator.gd")
	assert_eq(lv.total_levels(), 18)


func test_validate_maze_geometry_and_reachability() -> void:
	var lv = load("res://scripts/gameplay/level_validator.gd")
	var valid_maze := MazeGenerator.generate(1, 1)
	var res: Dictionary = lv.validate_maze(valid_maze)
	assert_true(bool(res["valid"]))
	assert_true(lv._is_walkable(valid_maze["grid"], valid_maze["width"], valid_maze["height"], valid_maze["spawn"]))
	assert_false(lv._is_walkable(valid_maze["grid"], valid_maze["width"], valid_maze["height"], Vector2i(-1, 0)))

	# Empty maze fails.
	assert_false(bool(lv.validate_maze({})["valid"]))

	# Breaching the outer boundary fails validation.
	var broken := valid_maze.duplicate(true)
	broken["grid"][0][1] = 0
	assert_false(bool(lv.validate_maze(broken)["valid"]))

	# Unreachable boss fails validation.
	var isolated := valid_maze.duplicate(true)
	isolated["boss_cell"] = Vector2i(0, 0)
	assert_false(bool(lv.validate_maze(isolated)["valid"]))
