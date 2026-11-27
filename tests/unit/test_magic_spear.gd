extends GutTest

var ms

func before_each() -> void:
	ms = load("res://scripts/gameplay/magic_spear.gd").new()

func test_can_use_initially() -> void:
	assert_true(ms.can_use())

func test_use_sets_cooldown() -> void:
	assert_true(ms.use())
	assert_false(ms.can_use())

func test_tick_ready() -> void:
	ms.use()
	ms.tick(5.0)
	assert_true(ms.is_ready())

func test_tick_partial() -> void:
	ms.use()
	ms.tick(2.0)
	assert_false(ms.is_ready())