extends RefCounted

## Generic pickup covering coins, reclaimed body parts, Set 2 equipment
## (including the capstone Magic Spear), Set 3 past-life relics, ammunition,
## health draughts, and armor plates.

class Type:
	const COIN := 0
	const BODY_PART := 1
	const EQUIPMENT := 2
	const AMMO := 3
	const RELIC := 4
	const HEALTH := 5
	const HEAL := 5
	const ARMOR := 6

	static func values() -> Array[int]:
		return [COIN, BODY_PART, EQUIPMENT, AMMO, RELIC, HEALTH, ARMOR]

	static func size() -> int:
		return 7

var type: int = Type.COIN
var value: Variant = null


func _init(t: int = Type.COIN, v: Variant = null) -> void:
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
		Type.HEALTH:
			var amount: float = 0.0
			if value is int or value is float:
				amount = float(value)
			elif value is Dictionary:
				var amt_val: Variant = value.get("amount", 0.0)
				if amt_val is int or amt_val is float:
					amount = float(amt_val)
			if amount > 0.0 and "vitals" in gm and gm.vitals != null and gm.vitals.has_method("heal"):
				gm.vitals.heal(amount)
		Type.ARMOR:
			var armor_amount: float = 0.0
			if value is int or value is float:
				armor_amount = float(value)
			elif value is Dictionary:
				var armor_val: Variant = value.get("amount", 0.0)
				if armor_val is int or armor_val is float:
					armor_amount = float(armor_val)
			if armor_amount > 0.0 and "vitals" in gm and gm.vitals != null and gm.vitals.has_method("add_armor"):
				gm.vitals.add_armor(armor_amount)
