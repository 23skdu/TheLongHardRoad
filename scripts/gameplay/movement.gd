extends RefCounted

## Movement helpers gated by reclaimed legs and Set 2 Boots equipment.

const BASE_SPEED: float = 5.0
const ONE_LEG_MULTIPLIER: float = 0.75
const SPRINT_MULTIPLIER: float = 1.6
const CROUCH_MULTIPLIER: float = 0.55
const BOOTS_MULTIPLIER: float = 1.2


static func speed(has_left_leg: bool, has_right_leg: bool, sprint: bool) -> float:
	if not has_left_leg and not has_right_leg:
		return BASE_SPEED * 0.5
	if not has_left_leg or not has_right_leg:
		return BASE_SPEED * ONE_LEG_MULTIPLIER
	var s := BASE_SPEED
	if sprint:
		s *= SPRINT_MULTIPLIER
	return s


static func can_sprint(has_left_leg: bool, has_right_leg: bool) -> bool:
	return has_left_leg and has_right_leg


static func can_jump(has_left_leg: bool) -> bool:
	return has_left_leg


static func can_crouch(has_left_leg: bool, has_right_leg: bool) -> bool:
	return has_left_leg and has_right_leg


static func effective_speed(
	has_left_leg: bool,
	has_right_leg: bool,
	sprint: bool,
	crouch: bool,
	has_boots: bool
) -> float:
	var s := speed(has_left_leg, has_right_leg, sprint and not crouch)
	if crouch and can_crouch(has_left_leg, has_right_leg):
		s *= CROUCH_MULTIPLIER
	if has_boots:
		s *= BOOTS_MULTIPLIER
	return s


static func compute_planar_velocity(
	input_dir: Vector2,
	basis: Basis,
	has_left_leg: bool,
	has_right_leg: bool,
	sprint: bool,
	crouch: bool,
	has_boots: bool
) -> Vector3:
	if input_dir.length_squared() <= 0.0001:
		return Vector3.ZERO
	var flat_forward := Vector3(basis.z.x, 0.0, basis.z.z)
	var flat_right := Vector3(basis.x.x, 0.0, basis.x.z)
	if flat_forward.length_squared() > 0.0:
		flat_forward = flat_forward.normalized()
	if flat_right.length_squared() > 0.0:
		flat_right = flat_right.normalized()
	var wish := (flat_right * input_dir.x + flat_forward * input_dir.y)
	if wish.length_squared() > 0.0001:
		wish = wish.normalized()
	var move_speed := effective_speed(has_left_leg, has_right_leg, sprint, crouch, has_boots)
	return wish * move_speed
