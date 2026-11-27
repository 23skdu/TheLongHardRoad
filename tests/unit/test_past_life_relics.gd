extends GutTest

const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")


func test_specs_and_level_mapping_cover_all_six_relics() -> void:
	assert_eq(PastLifeRelics.RELIC_ORDER.size(), 6)
	for i in range(6):
		var rid: int = PastLifeRelics.relic_for_set3_level(i + 1)
		assert_eq(rid, PastLifeRelics.RELIC_ORDER[i])
		assert_true(PastLifeRelics.is_valid_relic(rid))
		var spec: Dictionary = PastLifeRelics.get_spec(rid)
		assert_eq(int(spec["level"]), 13 + i)
		assert_ne(str(spec["name"]), "")
		assert_ne(str(spec["clue"]), "")
		assert_ne(str(spec["impact"]), "")
	assert_eq(PastLifeRelics.relic_for_set3_level(0), -1)
	assert_eq(PastLifeRelics.relic_for_set3_level(7), -1)
	assert_false(PastLifeRelics.is_valid_relic(-1))
	assert_false(PastLifeRelics.is_valid_relic(99))
	assert_true(PastLifeRelics.get_spec(99).is_empty())


func test_collect_bonuses_and_identity_dossier() -> void:
	var relics := PastLifeRelics.new()
	assert_eq(relics.count(), 0)
	assert_false(relics.all_collected())
	assert_eq(relics.coin_multiplier(), 1.0)
	assert_eq(relics.kill_armor_restore(), 0.0)
	assert_eq(relics.max_health_bonus(), 0.0)
	assert_eq(relics.melee_life_leech(), 0.0)
	assert_eq(relics.damage_bonus(), 0.0)
	assert_eq(relics.spear_cooldown_reduction(), 0.0)
	assert_eq(relics.max_armor_bonus(), 0.0)
	assert_eq(relics.fire_resistance(), 0.0)

	assert_false(relics.collect(-1))
	assert_false(relics.collect(42))

	assert_true(relics.collect(PastLifeRelics.Relic.SIGNET_RING))
	assert_false(relics.collect(PastLifeRelics.Relic.SIGNET_RING))
	assert_true(relics.has_relic(PastLifeRelics.Relic.SIGNET_RING))
	assert_almost_eq(relics.coin_multiplier(), 1.2, 0.001)

	assert_true(relics.collect(PastLifeRelics.Relic.BRONZE_MEDALLION))
	assert_eq(relics.kill_armor_restore(), 6.0)

	assert_true(relics.collect(PastLifeRelics.Relic.FAMILY_LOCKET))
	assert_eq(relics.max_health_bonus(), 25.0)
	assert_eq(relics.melee_life_leech(), 5.0)

	assert_true(relics.collect(PastLifeRelics.Relic.TRIBUNAL_WRIT))
	assert_eq(relics.damage_bonus(), 10.0)
	assert_almost_eq(relics.spear_cooldown_reduction(), 1.25, 0.001)

	assert_true(relics.collect(PastLifeRelics.Relic.ACQUITTAL_SEAL))
	assert_eq(relics.max_armor_bonus(), 25.0)
	assert_almost_eq(relics.fire_resistance(), 0.25, 0.001)

	assert_false(relics.all_collected())
	assert_true(relics.collect(PastLifeRelics.Relic.BROKEN_SHACKLES))
	assert_true(relics.all_collected())
	assert_eq(relics.count(), 6)
	assert_eq(relics.collected_ids(), PastLifeRelics.RELIC_ORDER)

	var dossier: Array[String] = relics.identity_dossier()
	assert_eq(dossier.size(), 6)
	assert_true(dossier[0].contains("Tarnished Signet Ring"))
	assert_true(dossier[5].contains("Broken Shackles"))


func test_serialization_roundtrip_and_clear() -> void:
	var relics := PastLifeRelics.new()
	relics.collect(PastLifeRelics.Relic.ACQUITTAL_SEAL)
	relics.collect(PastLifeRelics.Relic.SIGNET_RING)
	var saved: Array[int] = relics.to_array()
	assert_eq(saved, [PastLifeRelics.Relic.SIGNET_RING, PastLifeRelics.Relic.ACQUITTAL_SEAL])

	var restored := PastLifeRelics.new()
	restored.from_array([4, 0, 0, "bad", -3, 99, 2.0])
	assert_eq(restored.count(), 3)
	assert_true(restored.has_relic(PastLifeRelics.Relic.SIGNET_RING))
	assert_true(restored.has_relic(PastLifeRelics.Relic.FAMILY_LOCKET))
	assert_true(restored.has_relic(PastLifeRelics.Relic.ACQUITTAL_SEAL))

	restored.clear()
	assert_eq(restored.count(), 0)
	assert_false(restored.all_collected())
