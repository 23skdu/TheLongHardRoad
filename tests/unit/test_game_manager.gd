extends GutTest

const Equipment := preload("res://scripts/gameplay/equipment.gd")
const Ammo := preload("res://scripts/gameplay/ammo.gd")
const SaveData := preload("res://scripts/gameplay/save_data.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")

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


func test_torso_boosts_max_health_and_armor_capacity() -> void:
	gm.reclaim_part(gm.BodyPart.TORSO)
	assert_eq(gm.vitals.max_health, 150.0)
	assert_eq(gm.vitals.max_armor, 150.0)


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
	gm.advance_level()
	assert_true(gm.campaign_complete())
	assert_eq(gm.current_set, 3)
	assert_eq(gm.current_level, 6)
	gm.advance_level()
	assert_eq(gm.current_set, 3)
	assert_eq(gm.current_level, 6)


func test_persistence_roundtrip() -> void:
	gm.reclaim_part(gm.BodyPart.ARM_LEFT)
	gm.reclaim_part(gm.BodyPart.HEAD)
	gm.reclaim_equipment(Equipment.Slot.WEAPON, "short_gladius_sword")
	gm.grant_magic_spear()
	gm.add_ammo(Ammo.Type.BULLETS, 10)
	gm.add_clue("a clue")
	gm.add_coin(gm.Coin.GOLD)
	gm.advance_level()
	var snapshot: Dictionary = gm.to_dict()
	var other = load("res://scripts/autoload/game_manager.gd").new()
	other.from_dict(snapshot)
	assert_eq(other.reclaimed_parts.size(), 2)
	assert_true(other.has_part(other.BodyPart.ARM_LEFT))
	assert_true(other.has_part(other.BodyPart.HEAD))
	assert_true(other.equipment.has_item(Equipment.Slot.WEAPON))
	assert_true(other.has_magic_spear)
	assert_eq(other.clues.size(), 1)
	assert_true(other.has_clue("a clue"))
	assert_eq(other.coin_count(), 25)
	assert_eq(other.denomination_count(other.Coin.GOLD), 1)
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


func test_coins_denominations_spending_upgrades_and_tolls() -> void:
	assert_eq(gm.coin_count(), 0)
	gm.add_coin(gm.Coin.COPPER)
	gm.add_coin(gm.Coin.SILVER)
	gm.add_coin(gm.Coin.GOLD)
	gm.add_coin(gm.Coin.GOLD)
	assert_eq(gm.coin_count(), 56)
	assert_eq(gm.denomination_count(gm.Coin.COPPER), 1)
	assert_eq(gm.denomination_count(gm.Coin.SILVER), 1)
	assert_eq(gm.denomination_count(gm.Coin.GOLD), 2)

	assert_false(gm.spend_coins(-5))
	assert_false(gm.spend_coins(999))
	assert_true(gm.spend_coins(6))
	assert_eq(gm.coin_count(), 50)

	assert_true(gm.purchase_upgrade("damage_up"))
	assert_eq(gm.damage_upgrade_bonus(), 5.0)
	assert_true(gm.purchase_upgrade("vitality_up"))
	assert_eq(gm.vitals.max_health, 120.0)
	assert_false(gm.purchase_upgrade("nonexistent"))

	assert_false(gm.has_paid_toll(3, 1))
	assert_true(gm.pay_passage_toll(3, 1, 10))
	assert_true(gm.has_paid_toll(3, 1))


func test_boss_rewards_and_slot_save_load() -> void:
	gm.set_level_position(1, 1)
	var r1: Dictionary = gm.apply_boss_reward(1, 1)
	assert_eq(str(r1["reward_label"]), "Left Leg")
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	assert_gt(gm.clues.size(), 0)

	var r11: Dictionary = gm.apply_boss_reward(2, 5)
	assert_eq(str(r11["reward_type"]), "equipment_pair")
	assert_true(gm.equipment.has_item(Equipment.Slot.GREAVES))
	assert_true(gm.equipment.has_item(Equipment.Slot.BOOTS))
	assert_false(gm.has_magic_spear)

	var r12: Dictionary = gm.apply_boss_reward(2, 6)
	assert_eq(str(r12["reward_type"]), "magic_spear")
	assert_true(gm.has_magic_spear)
	gm.sync_vitals_with_progression()
	# Three boss kills grant +10 max HP/armor each.
	assert_eq(gm.bosses_defeated_count, 3)
	assert_almost_eq(gm.boss_vitality_bonus(), 30.0, 0.001)
	assert_eq(gm.vitals.max_health, 130.0)
	# Armor: 100 base + 30 boss bonus + 12 Greaves/Boots equipment bonus.
	assert_eq(gm.vitals.max_armor, 142.0)

	var test_dir := "user://test_gm_saves"
	assert_true(gm.save_to_slot(2, test_dir))
	var other = load("res://scripts/autoload/game_manager.gd").new()
	assert_true(other.load_from_slot(2, test_dir))
	assert_true(other.has_part(other.BodyPart.LEG_LEFT))
	assert_true(other.has_magic_spear)
	other.free()
	SaveData.delete_slot(2, test_dir)


func test_reset_clears_coins() -> void:
	gm.add_coin(gm.Coin.GOLD)
	gm.apply_boss_reward(1, 1)
	gm.reset()
	assert_eq(gm.coin_count(), 0)
	assert_eq(gm.bosses_defeated_count, 0)
	assert_almost_eq(gm.boss_vitality_bonus(), 0.0, 0.001)


func test_past_life_relics_boss_rewards_bonuses_and_persistence() -> void:
	assert_eq(gm.relic_count(), 0)
	assert_false(gm.all_relics_reclaimed())
	assert_false(gm.reclaim_relic(999))

	var r13: Dictionary = gm.apply_boss_reward(3, 1)
	assert_eq(int(r13["reward_relic"]), PastLifeRelics.Relic.SIGNET_RING)
	assert_true(gm.has_relic(PastLifeRelics.Relic.SIGNET_RING))
	gm.add_coin(gm.Coin.GOLD)
	assert_eq(gm.coin_count(), 30)

	gm.apply_boss_reward(3, 2)
	assert_true(gm.has_relic(PastLifeRelics.Relic.BRONZE_MEDALLION))

	gm.apply_boss_reward(3, 3)
	assert_true(gm.has_relic(PastLifeRelics.Relic.FAMILY_LOCKET))
	# 100 base + 25 relic HP + 30 (3 bosses x +10) boss bonus.
	assert_eq(gm.vitals.max_health, 155.0)
	assert_eq(gm.bosses_defeated_count, 3)
	assert_almost_eq(gm.boss_vitality_bonus(), 30.0, 0.001)

	gm.apply_boss_reward(3, 4)
	assert_true(gm.has_relic(PastLifeRelics.Relic.TRIBUNAL_WRIT))
	assert_almost_eq(gm.magic_spear.cooldown, 3.75, 0.001)

	gm.apply_boss_reward(3, 5)
	assert_true(gm.has_relic(PastLifeRelics.Relic.ACQUITTAL_SEAL))
	# 100 base + 25 relic armor + 50 (5 bosses x +10) boss bonus.
	assert_eq(gm.vitals.max_armor, 175.0)

	gm.apply_boss_reward(3, 6)
	assert_true(gm.has_relic(PastLifeRelics.Relic.BROKEN_SHACKLES))
	assert_eq(gm.relic_count(), 6)
	assert_true(gm.all_relics_reclaimed())
	assert_false(gm.reclaim_relic(PastLifeRelics.Relic.SIGNET_RING))

	var snap: Dictionary = gm.to_dict()
	assert_eq(int(snap["bosses_defeated_count"]), 6)
	var clone = load("res://scripts/autoload/game_manager.gd").new()
	clone.from_dict(snap)
	assert_true(clone.all_relics_reclaimed())
	assert_eq(clone.bosses_defeated_count, 6)
	assert_almost_eq(clone.boss_vitality_bonus(), 60.0, 0.001)
	# 100 base + 25 relic + 60 (6 bosses x +10) boss bonus, restored from save.
	assert_eq(clone.vitals.max_health, 185.0)
	assert_eq(clone.vitals.max_armor, 185.0)
	assert_almost_eq(clone.magic_spear.cooldown, 3.75, 0.001)
	clone.free()
