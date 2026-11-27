extends GutTest


func test_no_legs_slow() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_eq(m.speed(false, false, false), 2.5)


func test_one_leg_intermediate_stride() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_almost_eq(float(m.speed(true, false, false)), 3.75, 0.001)
	assert_almost_eq(float(m.speed(true, false, true)), 3.75, 0.001)


func test_both_legs() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_eq(m.speed(true, true, false), 5.0)


func test_sprint() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_eq(m.speed(true, true, true), 8.0)


func test_can_sprint_jump_crouch_and_boots_velocity() -> void:
	var m = load("res://scripts/gameplay/movement.gd")
	assert_true(m.can_sprint(true, true))
	assert_false(m.can_sprint(true, false))
	assert_true(m.can_jump(true))
	assert_false(m.can_jump(false))
	assert_true(m.can_crouch(true, true))
	assert_false(m.can_crouch(true, false))
	assert_almost_eq(m.effective_speed(true, true, true, false, true), 9.6, 0.001)
	assert_almost_eq(m.effective_speed(true, true, false, true, false), 2.75, 0.001)
	var vel: Vector3 = m.compute_planar_velocity(Vector2(0, -1), Basis.IDENTITY, true, true, false, false, false)
	assert_almost_eq(vel.z, -5.0, 0.001)
	assert_eq(m.compute_planar_velocity(Vector2.ZERO, Basis.IDENTITY, true, true, false, false, false), Vector3.ZERO)
