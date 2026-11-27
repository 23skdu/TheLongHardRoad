extends RefCounted

## Generic pickup covering coins, reclaimed body parts, Set 2 equipment
## (including the capstone Magic Spear), Set 3 past-life relics, and ammunition.

enum Type {
	COIN,
	BODY_PART,
	EQUIPMENT,
	AMMO,
	RELIC,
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
		Type.EQUIPMENT:
			if value is Dictionary:
				var slot_val: Variant = value.get("slot")
				var item_val: Variant = value.get("item")
				if slot_val is int and item_val is String and str(item_val).strip_edges() != "":
					if gm.has_method("reclaim_equipment"):
						gm.reclaim_equipment(int(slot_val), str(item_val))
			elif value is String and str(value) == "magic_spear":
				if gm.has_method("grant_magic_spear"):
					gm.grant_magic_spear()
		Type.AMMO:
			if value is Dictionary:
				var ammo_type: Variant = value.get("type")
				var amount: Variant = value.get("amount")
				if ammo_type is int and amount is int and int(amount) > 0:
					if gm.has_method("add_ammo"):
						gm.add_ammo(int(ammo_type), int(amount))
		Type.RELIC:
			if value is int and gm.has_method("reclaim_relic"):
				gm.reclaim_relic(int(value))
