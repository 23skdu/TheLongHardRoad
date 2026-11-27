extends RefCounted

## Tracks current set and level within 3 sets of 6.

const LEVELS_PER_SET: int = 6
const NUM_SETS: int = 3

var current_set: int = 1
var current_level: int = 1


func advance() -> bool:
	current_level += 1
	if current_level > LEVELS_PER_SET:
		current_level = 1
		current_set += 1
		if current_set > NUM_SETS:
			current_set = NUM_SETS
			current_level = LEVELS_PER_SET
			return false
	return true


func is_complete() -> bool:
	return current_set == NUM_SETS and current_level == LEVELS_PER_SET


func reset() -> void:
	current_set = 1
	current_level = 1
