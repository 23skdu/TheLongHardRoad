extends RefCounted

## Manages the player's full Doom-style weapon roster, arm/equipment gating,
## ghost vs. reclaimed limb damage scaling, ammo/reload, and Magic Spear.

const Ammo := preload("res://scripts/gameplay/ammo.gd")
const Weapon := preload("res://scripts/gameplay/weapon.gd")
const DamageScaler := preload("res://scripts/combat/damage_scaler.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")

const WEAPON_ORDER: Array[String] = [
	"left_punch",
	"right_punch",
	"kick",
	"pistol",
	"shotgun",
	"chaingun",
	"rocket_launcher",
	"plasma_rifle",
	"gladius",
	"magic_spear",
]

var weapons: Dictionary = {}
var current_id: String = "left_punch"
var ammo_store: Object = null


func _init(ammo_ref: Object = null) -> void:
	ammo_store = ammo_ref if ammo_ref != null else Ammo.new()
	_build_weapons()


func _build_weapons() -> void:
	weapons.clear()

	var lp := Weapon.new("Left Punch", Ammo.Type.BULLETS, 0, DamageScaler.GHOST_DAMAGE)
	lp.configure_ballistics(Weapon.Kind.MELEE, 0, 0.30, 2.4)
	weapons["left_punch"] = lp

	var rp := Weapon.new("Right Punch", Ammo.Type.BULLETS, 0, DamageScaler.GHOST_DAMAGE)
	rp.configure_ballistics(Weapon.Kind.MELEE, 0, 0.30, 2.4)
	weapons["right_punch"] = rp

	var kick := Weapon.new("Spirit Kick", Ammo.Type.BULLETS, 0, DamageScaler.GHOST_DAMAGE)
	kick.configure_ballistics(Weapon.Kind.MELEE, 0, 0.42, 2.7)
	weapons["kick"] = kick

	var pistol := Weapon.new("Hellfire Pistol", Ammo.Type.BULLETS, 1, 18.0)
	pistol.ammo = ammo_store
	pistol.configure_ballistics(Weapon.Kind.HITSCAN, 12, 0.24, 42.0, 1)
	weapons["pistol"] = pistol

	var shotgun := Weapon.new("Obsidian Shotgun", Ammo.Type.SHELLS, 1, 8.0)
	shotgun.ammo = ammo_store
	shotgun.configure_ballistics(Weapon.Kind.HITSCAN, 6, 0.65, 24.0, 6)
	weapons["shotgun"] = shotgun

	var chaingun := Weapon.new("Brimstone Chaingun", Ammo.Type.BULLETS, 1, 14.0)
	chaingun.ammo = ammo_store
	chaingun.configure_ballistics(Weapon.Kind.HITSCAN, 40, 0.10, 40.0, 1)
	weapons["chaingun"] = chaingun

	var rocket := Weapon.new("Soul Rocket Launcher", Ammo.Type.ROCKETS, 1, 65.0)
	rocket.ammo = ammo_store
	rocket.configure_ballistics(Weapon.Kind.PROJECTILE, 4, 0.85, 55.0, 1, 4.5)
	weapons["rocket_launcher"] = rocket

	var plasma := Weapon.new("Inferno Plasma Rifle", Ammo.Type.CELLS, 1, 28.0)
	plasma.ammo = ammo_store
	plasma.configure_ballistics(Weapon.Kind.PROJECTILE, 24, 0.16, 48.0, 1, 1.0)
	weapons["plasma_rifle"] = plasma

	var gladius := Weapon.new("Short Gladius Sword", Ammo.Type.BULLETS, 0, 32.0)
	gladius.configure_ballistics(Weapon.Kind.MELEE, 0, 0.34, 3.4)
	weapons["gladius"] = gladius

	var spear := Weapon.new("Magic Spear", Ammo.Type.CELLS, 0, 50.0)
	spear.configure_ballistics(Weapon.Kind.PROJECTILE, 0, 0.40, 60.0, 1, 3.0)
	weapons["magic_spear"] = spear


func attach_ammo(ammo_ref: Object) -> void:
	if ammo_ref == null:
		return
	ammo_store = ammo_ref
	for wid in ["pistol", "shotgun", "chaingun", "rocket_launcher", "plasma_rifle"]:
		if weapons.has(wid):
			weapons[wid].ammo = ammo_store


func is_unlocked(weapon_id: String, gm: Object) -> bool:
	if not weapons.has(weapon_id):
		return false
	if weapon_id in ["left_punch", "right_punch", "kick"]:
		return true
	if gm == null:
		return false
	match weapon_id:
		"pistol", "shotgun":
			return gm.has_part(gm.BodyPart.ARM_LEFT)
		"chaingun", "rocket_launcher", "plasma_rifle":
			return gm.has_part(gm.BodyPart.ARM_RIGHT)
		"gladius":
			return gm.equipment != null and gm.equipment.has_item(Equipment.Slot.WEAPON)
		"magic_spear":
			return bool(gm.has_magic_spear)
		_:
			return false


func unlocked_weapon_ids(gm: Object) -> Array[String]:
	var out: Array[String] = []
	for wid in WEAPON_ORDER:
		if is_unlocked(wid, gm):
			out.append(wid)
	return out


func select_weapon(weapon_id: String, gm: Object) -> bool:
	if not is_unlocked(weapon_id, gm):
		return false
	current_id = weapon_id
	return true


## Direct 1..9 hotkey slot selection mapped onto WEAPON_ORDER.
func select_weapon_slot(slot_number: int, gm: Object) -> bool:
	var idx := slot_number - 1
	if idx < 0 or idx >= WEAPON_ORDER.size():
		return false
	return select_weapon(WEAPON_ORDER[idx], gm)


## Dedicated left-hand attack / ability: fires left punch as a ghost or an
## empowered left-hand pistol shot once the Left Arm is reclaimed.
func fire_left_hand(gm: Object) -> Dictionary:
	var prev := current_id
	var chosen := "pistol" if (is_unlocked("pistol", gm) and weapons["pistol"].can_fire()) else "left_punch"
	current_id = chosen
	var res := try_fire(gm)
	current_id = prev
	return res


func cycle_weapon(step: int, gm: Object) -> String:
	var unlocked := unlocked_weapon_ids(gm)
	if unlocked.is_empty():
		return current_id
	var idx := unlocked.find(current_id)
	if idx == -1:
		idx = 0
	else:
		idx = posmod(idx + step, unlocked.size())
	current_id = unlocked[idx]
	return current_id


func current_weapon() -> Weapon:
	return weapons.get(current_id, weapons["left_punch"])


func compute_damage(weapon_id: String, gm: Object) -> float:
	if not weapons.has(weapon_id):
		return 0.0
	var bonus_upgrade := 0.0
	if gm != null and gm.has_method("damage_upgrade_bonus"):
		bonus_upgrade = float(gm.damage_upgrade_bonus())
	var relic_dmg := 0.0
	if gm != null and "relics" in gm and gm.relics != null:
		relic_dmg = float(gm.relics.damage_bonus())
	var total_bonus := bonus_upgrade + relic_dmg
	match weapon_id:
		"left_punch":
			var real_la: bool = gm != null and gm.has_part(gm.BodyPart.ARM_LEFT)
			return DamageScaler.damage_for_limb(real_la) + total_bonus
		"right_punch":
			var real_ra: bool = gm != null and gm.has_part(gm.BodyPart.ARM_RIGHT)
			return DamageScaler.damage_for_limb(real_ra) + total_bonus
		"kick":
			var real_leg: bool = gm != null and (gm.has_part(gm.BodyPart.LEG_LEFT) or gm.has_part(gm.BodyPart.LEG_RIGHT))
			return DamageScaler.damage_for_limb(real_leg) + total_bonus
		"gladius":
			var w_gladius: Weapon = weapons["gladius"]
			var eq_bonus := 0.0
			if gm != null and gm.equipment != null:
				eq_bonus = gm.equipment.damage_bonus()
			var limb_boost := 10.0 if (gm != null and gm.has_part(gm.BodyPart.ARM_RIGHT)) else 0.0
			return w_gladius.damage + eq_bonus + limb_boost + total_bonus
		"magic_spear":
			var spear_dmg := 50.0
			if gm != null and gm.magic_spear != null:
				spear_dmg = gm.magic_spear.damage
			return spear_dmg + total_bonus
		_:
			var w: Weapon = weapons[weapon_id]
			return w.damage + total_bonus


func tick(delta: float, gm: Object = null) -> void:
	for wid in weapons.keys():
		weapons[wid].tick(delta)
	if gm != null and gm.magic_spear != null:
		gm.magic_spear.tick(delta)


func try_fire(gm: Object) -> Dictionary:
	if not is_unlocked(current_id, gm):
		current_id = "left_punch"
	var w: Weapon = current_weapon()
	if current_id == "magic_spear":
		if gm == null or gm.magic_spear == null or not gm.magic_spear.use():
			return {"fired": false, "weapon_id": current_id, "damage": 0.0, "kind": w.kind, "pellets": 1, "range": w.range_dist, "splash": w.splash_radius}
		w.cooldown_timer = w.fire_cooldown
		return {
			"fired": true,
			"weapon_id": current_id,
			"damage": compute_damage(current_id, gm),
			"kind": w.kind,
			"pellets": w.pellets,
			"range": w.range_dist,
			"splash": w.splash_radius,
		}
	if not w.fire():
		return {"fired": false, "weapon_id": current_id, "damage": 0.0, "kind": w.kind, "pellets": w.pellets, "range": w.range_dist, "splash": w.splash_radius}
	return {
		"fired": true,
		"weapon_id": current_id,
		"damage": compute_damage(current_id, gm),
		"kind": w.kind,
		"pellets": w.pellets,
		"range": w.range_dist,
		"splash": w.splash_radius,
	}


func reload_current() -> int:
	var w := current_weapon()
	return w.reload()
