extends GutTest

const Equipment := preload("res://scripts/gameplay/equipment.gd")
const Ammo := preload("res://scripts/gameplay/ammo.gd")
const Pickup := preload("res://scripts/gameplay/pickup.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")


func test_coin_pickup() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = Pickup.new(Pickup.Type.COIN, gm.Coin.GOLD)
	pickup.apply_to(gm)
	assert_eq(gm.coin_count(), 25)
	gm.free()


func test_body_part_pickup() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = Pickup.new(Pickup.Type.BODY_PART, gm.BodyPart.LEG_LEFT)
	pickup.apply_to(gm)
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	gm.free()


func test_equipment_and_magic_spear_pickups() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var gladius = Pickup.new(Pickup.Type.EQUIPMENT, {"slot": Equipment.Slot.WEAPON, "item": "short_gladius_sword"})
	var spear = Pickup.new(Pickup.Type.EQUIPMENT, "magic_spear")
	gladius.apply_to(gm)
	spear.apply_to(gm)
	assert_eq(gm.equipment.item_in(Equipment.Slot.WEAPON), "short_gladius_sword")
	assert_true(gm.has_magic_spear)
	gm.free()


func test_ammo_pickup() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var before: int = gm.ammo.get_count(Ammo.Type.SHELLS)
	var shells = Pickup.new(Pickup.Type.AMMO, {"type": Ammo.Type.SHELLS, "amount": 8})
	shells.apply_to(gm)
	assert_eq(gm.ammo.get_count(Ammo.Type.SHELLS), before + 8)
	gm.free()


func test_coin_pickup_without_value_is_safe() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = Pickup.new(Pickup.Type.COIN)
	pickup.apply_to(gm)
	assert_eq(gm.coin_count(), 0)
	gm.free()


func test_body_part_pickup_without_value_is_safe() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = Pickup.new(Pickup.Type.BODY_PART)
	pickup.apply_to(gm)
	assert_eq(gm.reclaimed_parts.size(), 0)
	gm.free()


func test_pickup_with_malformed_values_is_ignored() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	Pickup.new(Pickup.Type.COIN, "not-a-coin").apply_to(gm)
	Pickup.new(Pickup.Type.EQUIPMENT, "unknown_string").apply_to(gm)
	Pickup.new(Pickup.Type.AMMO, {"type": "bad", "amount": -5}).apply_to(gm)
	assert_eq(gm.coin_count(), 0)
	assert_false(gm.has_magic_spear)
	gm.free()


func test_apply_to_null_target_is_safe() -> void:
	var pickup = Pickup.new(Pickup.Type.COIN, 5)
	pickup.apply_to(null)
	assert_eq(pickup.value, 5)


func test_pickup_type_values_are_available() -> void:
	var vals: Array = Pickup.Type.values()
	assert_eq(vals.size(), Pickup.Type.size())
	assert_true(vals.has(Pickup.Type.HEALTH))
	assert_true(vals.has(Pickup.Type.ARMOR))


func test_armor_pickup_restores_armor_and_ignores_malformed() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	gm.vitals.armor = 10.0
	Pickup.new(Pickup.Type.ARMOR, 20.0).apply_to(gm)
	assert_almost_eq(gm.vitals.armor, 30.0, 0.001)
	Pickup.new(Pickup.Type.ARMOR, {"amount": 15}).apply_to(gm)
	assert_almost_eq(gm.vitals.armor, 45.0, 0.001)
	Pickup.new(Pickup.Type.ARMOR, -10.0).apply_to(gm)
	Pickup.new(Pickup.Type.ARMOR, "plate").apply_to(gm)
	assert_almost_eq(gm.vitals.armor, 45.0, 0.001)
	gm.vitals.add_armor(9999.0)
	assert_almost_eq(gm.vitals.armor, gm.vitals.max_armor, 0.001)
	gm.free()

func test_past_life_relic_pickup_and_malformed_ignored() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	Pickup.new(Pickup.Type.RELIC, PastLifeRelics.Relic.SIGNET_RING).apply_to(gm)
	assert_true(gm.has_relic(PastLifeRelics.Relic.SIGNET_RING))
	assert_eq(gm.relic_count(), 1)
	Pickup.new(Pickup.Type.RELIC, "invalid").apply_to(gm)
	Pickup.new(Pickup.Type.RELIC, 999).apply_to(gm)
	assert_eq(gm.relic_count(), 1)
	gm.free()
