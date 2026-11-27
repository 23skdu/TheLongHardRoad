extends GutTest

const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const LevelValidator := preload("res://scripts/gameplay/level_validator.gd")


func test_fuzz_maze_generation_and_validation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in range(40):
		var s := rng.randi_range(-1, 5)
		var l := rng.randi_range(-1, 8)
		var maze := MazeGenerator.generate(s, l)
		if LevelValidator.is_valid_level(s, l):
			assert_true(bool(LevelValidator.validate_maze(maze)["valid"]))
		else:
			assert_true(maze.is_empty())
