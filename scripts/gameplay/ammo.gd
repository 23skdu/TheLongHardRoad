extends RefCounted

## Ammo accounting for different ammo types.

enum Type {
	BULLETS,
	SHELLS,
	ROCKETS,
	CELLS,
}

var counts: Dictionary = {}


func _init() -> void:
	for t in Type.values():
		counts[t] = 0


func add(type: Type, amount: int) -> void:
	if amount < 0:
		return
	counts[type] = counts.get(type, 0) + amount


func consume(type: Type, amount: int) -> bool:
	if amount < 0:
		return false
	var have: int = counts.get(type, 0)
	if have < amount:
		return false
	counts[type] = have - amount
	return true


func get_count(type: Type) -> int:
	return counts.get(type, 0)


func has(type: Type, amount: int) -> bool:
	return get_count(type) >= amount
