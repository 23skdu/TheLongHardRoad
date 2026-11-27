extends GutTest

func test_no_legs_slow() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_eq(m.speed(false, false, false), 2.5)

func test_both_legs() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_eq(m.speed(true, true, false), 5.0)

func test_sprint() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_eq(m.speed(true, true, true), 8.0)

func test_can_sprint() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_true(m.can_sprint(true, true))
	assert_false(m.can_sprint(true, false))