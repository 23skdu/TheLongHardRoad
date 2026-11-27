extends GutTest

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")


func test_fuzz_campaign_data_queries_safe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	for i in range(100):
		var s := rng.randi_range(-2, 6)
		var l := rng.randi_range(-2, 10)
		var spec := CampaignData.get_level_spec(s, l)
		if s >= 1 and s <= 3 and l >= 1 and l <= 6:
			assert_false(spec.is_empty())
		else:
			assert_true(spec.is_empty())
		assert_true(CampaignData.get_upgrade_spec("bad_%d" % i).is_empty())
