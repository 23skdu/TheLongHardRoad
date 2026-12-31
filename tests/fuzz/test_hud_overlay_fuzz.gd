extends GutTest

const HudOverlay := preload("res://scripts/presentation/hud_overlay.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")


func test_fuzz_hud_overlay_updates_and_accessibility() -> void:
	var gm := GameManagerScript.new()
	var hud := HudOverlay.new()
	add_child_autofree(gm)
	add_child_autofree(hud)
	hud.setup_hud(gm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	for i in range(40):
		hud.apply_settings({
			"colorblind": i % 2 == 0,
			"text_scale": rng.randf_range(-1.0, 5.0),
			"music_volume": rng.randf_range(-1.0, 5.0),
			"sfx_volume": rng.randf_range(-1.0, 5.0),
		})
		assert_gte(hud.text_scale_factor, 0.85)
		assert_lte(hud.text_scale_factor, 1.5)
		gm.vitals.health = rng.randf_range(0.0, float(gm.vitals.max_health))
		hud.update_hud(rng.randi_range(1, 3), rng.randi_range(1, 6), "Weapon %d" % i, "Boss", rng.randf_range(0, 100), 100.0)
		hud.trigger_damage_flash(rng.randf_range(-1.0, 2.0))
		assert_gte(hud.damage_flash_alpha, 0.0)
		assert_lte(hud.damage_flash_alpha, 1.0)
		var heal_amt: float = rng.randf_range(-10.0, 250.0)
		hud.trigger_heal_feedback(heal_amt)
		assert_gte(hud.heal_flash_alpha, 0.0)
		assert_lte(hud.heal_flash_alpha, 1.0)
		if heal_amt > 0.0:
			assert_almost_eq(hud.heal_amount_shown, heal_amt, 0.001)
			assert_eq(hud.heal_label.text, "+%d HP" % int(round(heal_amt)))
			assert_true(hud.heal_label.visible)
		hud.trigger_hitmarker()
		assert_true(hud.hitmarker_label.visible)
		assert_eq(hud.hitmarker_label.text, "X")
		hud._process(rng.randf_range(0.0, 0.5))
		assert_gte(hud.heal_flash_alpha, 0.0)
		assert_lte(hud.heal_flash_alpha, 1.0)
