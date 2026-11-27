extends RefCounted

## Movement helpers gated by reclaimed legs.

const BASE_SPEED: float = 5.0
const SPRINT_MULTIPLIER: float = 1.6


static func speed(has_left_leg: bool, has_right_leg: bool, sprint: bool) -> float:
	if not has_left_leg or not has_right_leg:
		return BASE_SPEED * 0.5
	var s := BASE_SPEED
	if sprint:
		s *= SPRINT_MULTIPLIER
	return s


static func can_sprint(has_left_leg: bool, has_right_leg: bool) -> bool:
	return has_left_leg and has_right_leg
