extends GutTest

var e

func before_each() -> void:
	e = load("res://scripts/gameplay/enemy.gd").new()

func test_alive_initial() -> void:
	assert_true(e.is_alive)

func test_take_damage() -> void:
	e.take_damage(10.0)
	assert_eq(e.health, 20.0)
	assert_true(e.is_alive)

func test_death() -> void:
	e.take_damage(50.0)
	assert_false(e.is_alive)
	assert_eq(e.health, 0.0)

func test_dead_no_damage() -> void:
	e.take_damage(50.0)
	e.take_damage(10.0)
	assert_eq(e.health, 0.0)

func test_attack() -> void:
	assert_eq(e.attack(), 5.0)
	e.take_damage(50.0)
	assert_eq(e.attack(), 0.0)