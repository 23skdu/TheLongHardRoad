extends RefCounted

## Shield block and timed parry mechanics (reclaimed in Set 2, Level 8).

var block_reduction: float = 0.6
var parry_window: float = 0.25
var parry_reflect_ratio: float = 0.75
var parry_timer: float = 0.0
var is_blocking: bool = false


func start_block() -> void:
	is_blocking = true
	parry_timer = parry_window


func stop_block() -> void:
	is_blocking = false
	parry_timer = 0.0


func tick(delta: float) -> void:
	if parry_timer > 0.0:
		parry_timer = maxf(0.0, parry_timer - maxf(0.0, delta))


func is_parrying() -> bool:
	return is_blocking and parry_timer > 0.0


func apply_damage(amount: float) -> float:
	if is_blocking:
		return amount * (1.0 - block_reduction)
	return amount


## Resolves an incoming hit considering both active block and timed parry.
## Returns {damage: float, parried: bool, reflected: float}.
func resolve_incoming(amount: float) -> Dictionary:
	var incoming := maxf(0.0, amount)
	if is_parrying():
		return {
			"damage": 0.0,
			"parried": true,
			"reflected": incoming * parry_reflect_ratio,
		}
	return {
		"damage": apply_damage(incoming),
		"parried": false,
		"reflected": 0.0,
	}
