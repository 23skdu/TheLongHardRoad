extends GutTest

func test_next_path() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	assert_eq(lt.next_path(1, 1), "res://scenes/set1_level2.tscn")

func test_wrap() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	assert_eq(lt.next_path(1, 6), "res://scenes/set2_level1.tscn")

func test_end() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	assert_eq(lt.next_path(3, 6), "")

func test_valid() -> void:
	var lt = load("res://scripts/gameplay/level_transition.gd")
	assert_true(lt.is_valid(2, 3))
	assert_false(lt.is_valid(4, 1))