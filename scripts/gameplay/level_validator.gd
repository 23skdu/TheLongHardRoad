extends RefCounted

## Validates level set/level indices.

static func is_valid_level(set: int, level: int) -> bool:
	return set >= 1 and set <= 3 and level >= 1 and level <= 6


static func total_levels() -> int:
	return 3 * 6
