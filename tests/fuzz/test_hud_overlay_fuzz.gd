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
		hud.update_hud(rng.randi_range(1, 3), rng.randi_range(1, 6), "Weapon %d" % i, "Boss", rng.randf_range(0, 100), 100.0)
		hud.trigger_damage_flash(rng.randf_range(-1.0, 2.0))
