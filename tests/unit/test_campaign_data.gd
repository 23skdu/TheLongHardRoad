extends GutTest

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")


func test_all_18_levels_exist_with_valid_specs() -> void:
	var specs := CampaignData.all_level_specs()
	assert_eq(specs.size(), 18)
	for s in range(1, 4):
		assert_ne(CampaignData.get_set_title(s), "")
		for l in range(1, 7):
			var spec := CampaignData.get_level_spec(s, l)
			assert_false(spec.is_empty())
			assert_eq(int(spec["set"]), s)
			assert_eq(int(spec["level"]), l)
			assert_gt(str(spec["memory_fragment"]).length(), 10)
			assert_gt((spec["clues"] as Array).size(), 0)


func test_set_1_uses_only_ghosts_and_grants_body_parts_in_order() -> void:
	for l in range(1, 7):
		var spec := CampaignData.get_level_spec(1, l)
		assert_eq(spec["enemy_types"], ["ghost"])
		var boss: Dictionary = spec["boss"]
		assert_eq(str(boss["reward_type"]), "body_part")
		assert_eq(int(boss["reward_part"]), l - 1)


func test_set_2_grants_equipment_in_order_and_magic_spear_on_level_12() -> void:
	var expected_slots := [
		Equipment.Slot.WEAPON,
		Equipment.Slot.SHIELD,
		Equipment.Slot.HELMET,
		Equipment.Slot.BREASTPLATE,
		Equipment.Slot.GREAVES,
	]
	for l in range(1, 7):
		var spec := CampaignData.get_level_spec(2, l)
		var boss: Dictionary = spec["boss"]
		if l == 5:
			assert_eq(str(boss["reward_type"]), "equipment_pair")
			assert_eq(int(boss["reward_slot"]), Equipment.Slot.GREAVES)
			assert_eq(int(boss["secondary_slot"]), Equipment.Slot.BOOTS)
		elif l == 6:
			assert_eq(str(boss["reward_type"]), "magic_spear")
			assert_eq(str(boss["reward_item"]), "magic_spear")
		else:
			assert_eq(str(boss["reward_type"]), "equipment")
			assert_eq(int(boss["reward_slot"]), expected_slots[l - 1])


func test_set_3_level_18_grants_victory_and_invalid_returns_empty() -> void:
	for l in range(1, 7):
		var spec := CampaignData.get_level_spec(3, l)
		var boss: Dictionary = spec["boss"]
		var expected_relic := PastLifeRelics.RELIC_ORDER[l - 1]
		var relic_spec := PastLifeRelics.get_spec(expected_relic)
		assert_eq(int(boss["reward_relic"]), expected_relic)
		assert_eq(str(boss["reward_label"]), str(relic_spec["name"]))
		assert_eq(str(boss["relic_clue"]), str(relic_spec["clue"]))
		if l == 6:
			assert_eq(str(boss["reward_type"]), "victory")
		else:
			assert_eq(str(boss["reward_type"]), "relic")
	var final_spec := CampaignData.get_level_spec(3, 6)
	var readonly_spec := CampaignData.get_level_spec_readonly(3, 6)
	assert_eq(str(readonly_spec["title"]), str(final_spec["title"]))
	assert_true(CampaignData.get_level_spec(0, 1).is_empty())
	assert_true(CampaignData.get_level_spec_readonly(4, 1).is_empty())


func test_upgrades_catalog_valid() -> void:
	var ids := CampaignData.available_upgrades()
	assert_gte(ids.size(), 5)
	for uid in ids:
		var u := CampaignData.get_upgrade_spec(uid)
		assert_gt(int(u["cost"]), 0)
	assert_true(CampaignData.get_upgrade_spec("missing").is_empty())
	assert_eq(str(CampaignData.get_past_life_relic_spec(1)["id"]), "signet_ring")
	assert_true(CampaignData.get_past_life_relic_spec(0).is_empty())
