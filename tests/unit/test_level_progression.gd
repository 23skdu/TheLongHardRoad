extends GutTest

var lp

func before_each() -> void:
	lp = load("res://scripts/gameplay/level_progression.gd").new()

func test_initial() -> void:
	assert_eq(lp.current_set, 1)
	assert_eq(lp.current_level, 1)

func test_advance() -> void:
	assert_true(lp.advance())
	assert_eq(lp.current_level, 2)

func test_wrap_set() -> void:
	for i in range(6):
		lp.advance()
	assert_eq(lp.current_set, 2)
	assert_eq(lp.current_level, 1)

func test_complete() -> void:
	for i in range(17):
		lp.advance()
	assert_true(lp.is_complete())

func test_reset() -> void:
	lp.advance()
	lp.reset()
	assert_eq(lp.current_set, 1)
	assert_eq(lp.current_level, 1)