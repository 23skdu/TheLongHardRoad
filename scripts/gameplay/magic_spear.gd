extends RefCounted

## Magic spear ultimate weapon.

var damage: float = 50.0
var cooldown: float = 5.0
var timer: float = 0.0


func can_use() -> bool:
	return timer <= 0.0


func use() -> bool:
	if not can_use():
		return false
	timer = cooldown
	return true


func tick(delta: float) -> void:
	if timer > 0.0:
		timer -= delta
		if timer < 0.0:
			timer = 0.0


func is_ready() -> bool:
	return timer <= 0.0
