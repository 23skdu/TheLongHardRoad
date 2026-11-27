extends RefCounted

## Damage scaling for ghost vs. reclaimed limbs.
## Ghost limbs are weak; reclaimed real limbs hit harder.

const GHOST_DAMAGE: float = 5.0
const REAL_DAMAGE: float = 20.0


static func damage_for_limb(reclaimed: bool) -> float:
	if reclaimed:
		return REAL_DAMAGE
	return GHOST_DAMAGE


static func is_stronger(reclaimed: bool) -> bool:
	return reclaimed
