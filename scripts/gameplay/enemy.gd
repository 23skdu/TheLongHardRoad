extends RefCounted

## Basic enemy.

var health: float = 30.0
var damage: float = 5.0
var is_alive: bool = true


func take_damage(amount: float) -> void:
	if not is_alive:
		return
	health -= amount
	if health <= 0.0:
		health = 0.0
		is_alive = false


func attack() -> float:
	if not is_alive:
		return 0.0
	return damage
