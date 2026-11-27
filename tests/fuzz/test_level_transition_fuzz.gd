extends GutTest

func test_fuzz_level_transition_paths() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for i in range(500):
		var s := rng.randi() % 5
		var l := rng.randi() % 8
		var valid: bool = lt.is_valid(s, l)
		if s >= 1 and s <= 3 and l >= 1 and l <= 6:
			assert_true(valid)
		else:
			assert_false(valid)
		var path: String = lt.next_path(s, l)
		if valid and not (s == 3 and l == 6):
			assert_true(path.begins_with("res://scenes/set"))
		if not valid:
			# Out-of-range indices must never yield a scene path.
			assert_eq(path, "")


func test_fuzz_invalid_input_yields_no_path() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	for i in range(500):
		var s := rng.randi() % 7
		var l := rng.randi() % 10
		if lt.is_valid(s, l):
			continue
		assert_eq(lt.next_path(s, l), "")
