extends RefCounted

## Validates level transitions within 3 sets of 6.

const LevelValidator := preload("res://scripts/gameplay/level_validator.gd")


static func next_path(current_set: int, current_level: int) -> String:
	if not is_valid(current_set, current_level):
		return ""
	var s := current_set
	var l := current_level + 1
	if l > 6:
		l = 1
		s += 1
	if s > 3:
		return ""
	return "res://scenes/set%d_level%d.tscn" % [s, l]


static func is_valid(set: int, level: int) -> bool:
	# Single source of truth for level index bounds lives in LevelValidator.
	return LevelValidator.is_valid_level(set, level)
