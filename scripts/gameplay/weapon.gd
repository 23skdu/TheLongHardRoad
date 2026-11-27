extends RefCounted

## A weapon definition with ammo consumption.
##
## A weapon with no `ammo` provider is unlimited (melee, spirit energy):
## `can_fire()` and `fire()` succeed without spending anything. Attach an
## `Ammo` instance to make the weapon consume rounds.

var name: String = ""
var ammo_type: int = 0  # Ammo.Type
var ammo_per_shot: int = 1
var damage: float = 10.0
var ammo: Object = null  # Ammo instance (null = unlimited)


func _init(weapon_name: String, type: int, per_shot: int, dmg: float) -> void:
	name = weapon_name
	ammo_type = type
	ammo_per_shot = per_shot
	damage = dmg


func can_fire() -> bool:
	if ammo == null:
		return true
	return ammo.has(ammo_type, ammo_per_shot)


func fire() -> bool:
	if ammo == null:
		return true
	if not can_fire():
		return false
	return ammo.consume(ammo_type, ammo_per_shot)
