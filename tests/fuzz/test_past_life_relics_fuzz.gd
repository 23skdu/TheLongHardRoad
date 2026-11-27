extends GutTest

const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")


func test_fuzz_past_life_relics_invariants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x5E73A1
	var relics := PastLifeRelics.new()
	for i in range(150):
		var rid := rng.randi_range(-5, 12)
		var added: bool = relics.collect(rid)
		if added:
			assert_true(PastLifeRelics.is_valid_relic(rid))
		assert_lte(relics.count(), 6)
		assert_gte(relics.coin_multiplier(), 1.0)
		assert_gte(relics.fire_resistance(), 0.0)
		assert_lte(relics.fire_resistance(), 0.25)
		if i % 25 == 0:
			var arr: Array = [rng.randi_range(-3, 9), "junk", float(rng.randi_range(0, 5))]
			relics.from_array(arr)
			assert_lte(relics.count(), 6)
			assert_eq(relics.to_array().size(), relics.count())
			assert_eq(relics.identity_dossier().size(), relics.count())
	relics.clear()
	assert_eq(relics.count(), 0)
