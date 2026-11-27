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