extends RefCounted

## Generic pickup.

enum Type {
	COIN,
	BODY_PART,
	EQUIPMENT,
	AMMO,
}

var type: Type = Type.COIN
var value: Variant = null


func _init(t: Type, v: Variant = null) -> void:
	type = t
	value = v


func apply_to(gm: Object) -> void:
	if gm == null:
		return
	match type:
		Type.COIN:
			if value is int and gm.has_method("add_coin"):
				gm.add_coin(int(value))
		Type.BODY_PART:
			if value is int and gm.has_method("reclaim_part"):
				gm.reclaim_part(int(value))
		Type.EQUIPMENT, Type.AMMO:
			# Applied by the equipment and ammo pickup flows once they are
			# wired to the GameManager (see roadmap M3/M6). No-op for now.
			pass
