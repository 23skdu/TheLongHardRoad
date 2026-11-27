extends RefCounted

## A weapon definition supporting melee, hitscan, and projectile firing modes
## with ammo accounting, magazine capacity, reload, and fire-rate cooldowns.
##
## A weapon with no `ammo` provider is unlimited (melee, spirit energy):
## `can_fire()` and `fire()` succeed without spending anything. Attach an
## `Ammo` instance to make the weapon consume rounds.

enum Kind {
	MELEE,
	HITSCAN,
	PROJECTILE,
}

var name: String = ""
var ammo_type: int = 0  # Ammo.Type
var ammo_per_shot: int = 1
var damage: float = 10.0
var ammo: Object = null  # Ammo instance (null = unlimited)
var kind: Kind = Kind.MELEE
var mag_size: int = 0  # 0 = draws directly from reserve ammo
var mag_ammo: int = 0
var fire_cooldown: float = 0.0
var cooldown_timer: float = 0.0
var range_dist: float = 3.0
var pellets: int = 1
var splash_radius: float = 0.0


func _init(weapon_name: String, type: int, per_shot: int, dmg: float) -> void:
	name = weapon_name
	ammo_type = type
	ammo_per_shot = per_shot
	damage = dmg


func configure_ballistics(
	weapon_kind: Kind,
	magazine_size: int,
	cooldown_sec: float,
	max_range: float,
	pellet_count: int = 1,
	splash: float = 0.0
) -> void:
	kind = weapon_kind
	mag_size = maxi(0, magazine_size)
	mag_ammo = mag_size
	fire_cooldown = maxf(0.0, cooldown_sec)
	range_dist = maxf(0.5, max_range)
	pellets = maxi(1, pellet_count)
	splash_radius = maxf(0.0, splash)


func tick(delta: float) -> void:
	if cooldown_timer > 0.0:
		cooldown_timer = maxf(0.0, cooldown_timer - maxf(0.0, delta))


func needs_reload() -> bool:
	return ammo != null and mag_size > 0 and mag_ammo < ammo_per_shot


func reload() -> int:
	if ammo == null or mag_size <= 0:
		return 0
	var needed := mag_size - mag_ammo
	if needed <= 0:
		return 0
	var reserve: int = ammo.get_count(ammo_type)
	var loaded := mini(needed, reserve)
	if loaded <= 0:
		return 0
	if ammo.consume(ammo_type, loaded):
		mag_ammo += loaded
		return loaded
	return 0


func can_fire() -> bool:
	if cooldown_timer > 0.0:
		return false
	if ammo == null:
		return true
	if mag_size > 0:
		return mag_ammo >= ammo_per_shot
	return ammo.has(ammo_type, ammo_per_shot)


func fire() -> bool:
	if not can_fire():
		return false
	if ammo == null:
		cooldown_timer = fire_cooldown
		return true
	if mag_size > 0:
		mag_ammo -= ammo_per_shot
		cooldown_timer = fire_cooldown
		return true
	if ammo.consume(ammo_type, ammo_per_shot):
		cooldown_timer = fire_cooldown
		return true
	return false
