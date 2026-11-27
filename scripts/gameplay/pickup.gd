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
	match type:
		Type.COIN:
			if gm != null and gm.has_method("add_coin"):
				gm.add_coin(value)
		Type.BODY_PART:
			if gm != null and gm.has_method("reclaim_part"):
				gm.reclaim_part(value)
		_:
			pass
