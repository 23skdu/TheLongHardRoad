extends RefCounted

## Validates level transitions within 3 sets of 6.

static func next_path(current_set: int, current_level: int) -> String:
	var s := current_set
	var l := current_level + 1
	if l > 6:
		l = 1
		s += 1
	if s > 3:
		return ""
	return "res://scenes/set%d_level%d.tscn" % [s, l]


static func is_valid(set: int, level: int) -> bool:
	return set >= 1 and set <= 3 and level >= 1 and level <= 6
