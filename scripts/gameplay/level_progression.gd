extends RefCounted

## Tracks current set and level within 3 sets of 6.
##
## This is the single source of truth for campaign progression; `GameManager`
## delegates to it rather than keeping a second copy of the rules.

const LEVELS_PER_SET: int = 6
const NUM_SETS: int = 3

var current_set: int = 1
var current_level: int = 1
## True once the final level of the final set has been completed.
var finished: bool = false


func advance() -> bool:
	if finished:
		return false
	current_level += 1
	if current_level > LEVELS_PER_SET:
		current_level = 1
		current_set += 1
		if current_set > NUM_SETS:
			# Campaign is over: clamp back onto the final level and stop.
			current_set = NUM_SETS
			current_level = LEVELS_PER_SET
			finished = true
			return false
	return true


func is_complete() -> bool:
	return current_set == NUM_SETS and current_level == LEVELS_PER_SET


func is_finished() -> bool:
	return finished


func reset() -> void:
	current_set = 1
	current_level = 1
	finished = false
