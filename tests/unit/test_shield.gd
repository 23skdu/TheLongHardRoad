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