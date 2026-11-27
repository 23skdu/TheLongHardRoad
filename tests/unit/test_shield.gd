extends GutTest

var s


func before_each() -> void:
	s = load("res://scripts/gameplay/shield.gd").new()


func test_block_reduces() -> void:
	s.start_block()
	assert_eq(s.apply_damage(10.0), 4.0)


func test_no_block_full() -> void:
	assert_eq(s.apply_damage(10.0), 10.0)


func test_stop_block() -> void:
	s.start_block()
	s.stop_block()
	assert_eq(s.apply_damage(10.0), 10.0)


func test_parry_window_and_resolve_incoming() -> void:
	s.start_block()
	assert_true(s.is_parrying())
	var parry: Dictionary = s.resolve_incoming(20.0)
	assert_true(bool(parry["parried"]))
	assert_eq(float(parry["damage"]), 0.0)
	assert_almost_eq(float(parry["reflected"]), 15.0, 0.001)

	s.tick(0.5)
	assert_false(s.is_parrying())
	var blocked: Dictionary = s.resolve_incoming(20.0)
	assert_false(bool(blocked["parried"]))
	assert_almost_eq(float(blocked["damage"]), 8.0, 0.001)
