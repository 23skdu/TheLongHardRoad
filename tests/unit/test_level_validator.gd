extends GutTest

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
