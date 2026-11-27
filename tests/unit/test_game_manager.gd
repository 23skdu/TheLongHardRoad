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
	for i in range(17):
		gm.advance_level()
		assert_false(gm.campaign_complete())
	# The 18th advance completes the final level of set 3.
	gm.advance_level()
	assert_true(gm.campaign_complete())
	assert_eq(gm.current_set, 3)
	assert_eq(gm.current_level, 6)
	# Progression clamps instead of running past the end of the campaign.
	gm.advance_level()
	assert_eq(gm.current_set, 3)
	assert_eq(gm.current_level, 6)

func test_persistence_roundtrip() -> void:
	gm.reclaim_part(gm.BodyPart.ARM_LEFT)
	gm.reclaim_part(gm.BodyPart.HEAD)
	gm.add_clue("a clue")
	gm.add_coin(gm.Coin.GOLD)
	gm.advance_level()
	var snapshot: Dictionary = gm.to_dict()
	var other = load("res://scripts/autoload/game_manager.gd").new()
	other.from_dict(snapshot)
	assert_eq(other.reclaimed_parts.size(), 2)
	assert_true(other.has_part(other.BodyPart.ARM_LEFT))
	assert_true(other.has_part(other.BodyPart.HEAD))
	assert_eq(other.clues.size(), 1)
	assert_true(other.has_clue("a clue"))
	assert_eq(other.coin_count(), 25)
	assert_eq(other.current_set, gm.current_set)
	assert_eq(other.current_level, gm.current_level)
	assert_eq(other.campaign_complete(), gm.campaign_complete())
	other.free()

func test_has_clue_delegates_to_journal() -> void:
	gm.add_clue("who am I")
	assert_true(gm.has_clue("who am I"))
	assert_false(gm.has_clue("nope"))

func test_from_dict_ignores_malformed_entries() -> void:
	gm.from_dict({
		"reclaimed_parts": "not-an-array",
		"clues": 42,
		"coins": -10,
		"set": 99,
		"level": 0,
	})
	assert_eq(gm.reclaimed_parts.size(), 0)
	assert_eq(gm.clues.size(), 0)
	assert_eq(gm.coin_count(), 0)
	assert_eq(gm.current_set, 3)
	assert_eq(gm.current_level, 1)

func test_from_dict_dedupes_parts_and_clues() -> void:
	gm.from_dict({
		"reclaimed_parts": [1, 1, "x", 3],
		"clues": ["a", "a", 7],
	})
	assert_eq(gm.reclaimed_parts.size(), 2)
	assert_true(gm.has_part(gm.BodyPart.LEG_RIGHT))
	assert_true(gm.has_part(gm.BodyPart.ARM_RIGHT))
	assert_eq(gm.clues.size(), 2)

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