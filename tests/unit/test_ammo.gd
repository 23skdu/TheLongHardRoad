extends GutTest

var a

func before_each() -> void:
	a = load("res://scripts/gameplay/ammo.gd").new()

func test_initial_zero() -> void:
	assert_eq(a.get_count(a.Type.BULLETS), 0)

func test_add() -> void:
	a.add(a.Type.SHELLS, 5)
	assert_eq(a.get_count(a.Type.SHELLS), 5)

func test_consume_success() -> void:
	a.add(a.Type.BULLETS, 10)
	assert_true(a.consume(a.Type.BULLETS, 3))
	assert_eq(a.get_count(a.Type.BULLETS), 7)

func test_consume_fail_insufficient() -> void:
	a.add(a.Type.BULLETS, 2)
	assert_false(a.consume(a.Type.BULLETS, 5))
	assert_eq(a.get_count(a.Type.BULLETS), 2)

func test_has() -> void:
	a.add(a.Type.CELLS, 4)
	assert_true(a.has(a.Type.CELLS, 4))
	assert_false(a.has(a.Type.CELLS, 5))

func test_negative_ignored() -> void:
	a.add(a.Type.BULLETS, -5)
	assert_eq(a.get_count(a.Type.BULLETS), 0)
	assert_false(a.consume(a.Type.BULLETS, -1))