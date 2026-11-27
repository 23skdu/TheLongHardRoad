extends RefCounted

## Health and armor for the player.

var max_health: float = 100.0
var health: float = 100.0
var armor: float = 0.0
var max_armor: float = 100.0


func reset() -> void:
	health = max_health
	armor = 0.0


func heal(amount: float) -> void:
	health = min(max_health, health + max(0.0, amount))


func add_armor(amount: float) -> void:
	armor = min(max_armor, armor + max(0.0, amount))


func take_damage(amount: float) -> float:
	var remaining: float = max(0.0, amount)
	# Armor absorbs first.
	if armor > 0.0:
		var absorbed: float = min(armor, remaining)
		armor -= absorbed
		remaining -= absorbed
	health -= remaining
	if health < 0.0:
		health = 0.0
	return remaining


func is_alive() -> bool:
	return health > 0.0
