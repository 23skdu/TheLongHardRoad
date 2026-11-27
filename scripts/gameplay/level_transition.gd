extends RefCounted

## Validates level transitions within 3 sets of 6 and builds scene paths.

const LevelValidator := preload("res://scripts/gameplay/level_validator.gd")


static func scene_path(set_num: int, level_num: int) -> String:
	if not is_valid(set_num, level_num):
		return ""
	return "res://scenes/set%d_level%d.tscn" % [set_num, level_num]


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
	return scene_path(s, l)


static func is_valid(set_num: int, level_num: int) -> bool:
	# Single source of truth for level index bounds lives in LevelValidator.
	return LevelValidator.is_valid_level(set_num, level_num)
