extends GutTest

func test_coin_pickup() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = load("res://scripts/gameplay/pickup.gd").new(0, gm.Coin.GOLD)
	pickup.apply_to(gm)
	assert_eq(gm.coin_count(), 25)
	gm.free()

func test_body_part_pickup() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = load("res://scripts/gameplay/pickup.gd").new(1, gm.BodyPart.LEG_LEFT)
	pickup.apply_to(gm)
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	gm.free()


func test_coin_pickup_without_value_is_safe() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = load("res://scripts/gameplay/pickup.gd").new(0)
	pickup.apply_to(gm)
	assert_eq(gm.coin_count(), 0)
	gm.free()


func test_body_part_pickup_without_value_is_safe() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = load("res://scripts/gameplay/pickup.gd").new(1)
	pickup.apply_to(gm)
	assert_eq(gm.reclaimed_parts.size(), 0)
	gm.free()


func test_pickup_with_non_int_value_is_ignored() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var pickup = load("res://scripts/gameplay/pickup.gd").new(0, "not-a-coin")
	pickup.apply_to(gm)
	assert_eq(gm.coin_count(), 0)
	gm.free()


func test_equipment_and_ammo_pickups_are_no_ops() -> void:
	var gm = load("res://scripts/autoload/game_manager.gd").new()
	var equip = load("res://scripts/gameplay/pickup.gd").new(2, "gladius")
	var ammo = load("res://scripts/gameplay/pickup.gd").new(3, 10)
	equip.apply_to(gm)
	ammo.apply_to(gm)
	assert_eq(gm.coin_count(), 0)
	assert_eq(gm.reclaimed_parts.size(), 0)
	gm.free()


func test_apply_to_null_target_is_safe() -> void:
	var pickup = load("res://scripts/gameplay/pickup.gd").new(0, 5)
	pickup.apply_to(null)
	assert_eq(pickup.value, 5)