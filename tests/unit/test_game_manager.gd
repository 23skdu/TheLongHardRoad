extends GutTest

var gm: Node


func before_each() -> void:
	gm = load("res://scripts/autoload/game_manager.gd").new()
	add_child_autofree(gm)


func test_reset_state() -> void:
	gm.reclaim_part(gm.BodyPart.LEG_LEFT)
	gm.advance_level()
	gm.add_clue("a clue")
	gm.reset()
	assert_eq(gm.reclaimed_parts.size(), 0)
	assert_eq(gm.current_set, 1)
	assert_eq(gm.current_level, 1)
	assert_eq(gm.clues.size(), 0)


func test_reclaim_part_and_has_part() -> void:
	gm.reclaim_part(gm.BodyPart.LEG_LEFT)
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	assert_false(gm.has_part(gm.BodyPart.HEAD))


func test_reclaim_part_idempotent() -> void:
	gm.reclaim_part(gm.BodyPart.LEG_LEFT)
	gm.reclaim_part(gm.BodyPart.LEG_LEFT)
	assert_eq(gm.reclaimed_parts.size(), 1)


func test_all_parts_reclaimed_false_initially() -> void:
	assert_false(gm.all_parts_reclaimed())


func test_all_parts_reclaimed_true_when_all() -> void:
	for part in gm.BODY_PART_ORDER:
		gm.reclaim_part(part)
	assert_true(gm.all_parts_reclaimed())


func test_advance_level_increments() -> void:
	gm.advance_level()
	assert_eq(gm.current_level, 2)


func test_advance_level_wraps_to_next_set() -> void:
	for i in range(6):
		gm.advance_level()
	assert_eq(gm.current_set, 2)
	assert_eq(gm.current_level, 1)


func test_add_clue_unique() -> void:
	gm.add_clue("hello")
	gm.add_clue("hello")
	gm.add_clue("  ")
	assert_eq(gm.clues.size(), 1)


func test_campaign_complete() -> void:
	assert_false(gm.campaign_complete())
	gm.current_set = 4
	assert_true(gm.campaign_complete())

func test_coins_start_zero() -> void:
	assert_eq(gm.coin_count(), 0)

func test_add_coin_copper() -> void:
	gm.add_coin(gm.Coin.COPPER)
	assert_eq(gm.coin_count(), 1)

func test_add_coin_silver_and_gold() -> void:
	gm.add_coin(gm.Coin.SILVER)
	gm.add_coin(gm.Coin.GOLD)
	assert_eq(gm.coin_count(), 30)

func test_reset_clears_coins() -> void:
	gm.add_coin(gm.Coin.GOLD)
	gm.reset()
	assert_eq(gm.coin_count(), 0)