extends RefCounted

## Shield block and parry.

var block_reduction: float = 0.6
var is_blocking: bool = false


func start_block() -> void:
	is_blocking = true


func stop_block() -> void:
	is_blocking = false


func apply_damage(amount: float) -> float:
	if is_blocking:
		return amount * (1.0 - block_reduction)
	return amount
