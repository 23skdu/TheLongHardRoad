extends RefCounted

## Equipment slots and stat modifiers.

enum Slot {
	WEAPON,
	SHIELD,
	HELMET,
	BREASTPLATE,
	GREAVES,
	BOOTS,
}

var slots: Dictionary = {}


func _init() -> void:
	for s in Slot.values():
		slots[s] = null


func equip(slot: Slot, item: String) -> void:
	slots[slot] = item


func unequip(slot: Slot) -> void:
	slots[slot] = null


func has_item(slot: Slot) -> bool:
	return slots.get(slot, null) != null


func item_in(slot: Slot) -> String:
	var v = slots.get(slot, null)
	if v == null:
		return ""
	return str(v)


func armor_bonus() -> float:
	var bonus := 0.0
	if has_item(Slot.HELMET):
		bonus += 5.0
	if has_item(Slot.BREASTPLATE):
		bonus += 15.0
	if has_item(Slot.GREAVES):
		bonus += 8.0
	if has_item(Slot.BOOTS):
		bonus += 4.0
	if has_item(Slot.SHIELD):
		bonus += 10.0
	return bonus


func damage_bonus() -> float:
	if has_item(Slot.WEAPON):
		return 10.0
	return 0.0


func all_equipped() -> bool:
	for s in Slot.values():
		if not has_item(s):
			return false
	return true
