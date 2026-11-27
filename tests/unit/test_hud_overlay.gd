extends GutTest

const HudOverlay := preload("res://scripts/presentation/hud_overlay.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")

var gm: Node
var audio: Node
var hud: CanvasLayer


func before_each() -> void:
	gm = GameManagerScript.new()
	audio = AudioManagerScript.new()
	hud = HudOverlay.new()
	add_child_autofree(gm)
	add_child_autofree(audio)
	add_child_autofree(hud)
	hud.setup_hud(gm, audio)


func test_hud_updates_vitals_portrait_dialogue_vision_and_cached_minimap() -> void:
	assert_true(hud.refresh_portrait().contains("GHOST SPIRIT"))
	gm.add_coin(gm.Coin.GOLD)
	gm.reclaim_part(gm.BodyPart.HEAD)
	assert_true(hud.refresh_portrait().contains("BLOODIED HEAD"))
	gm.reclaim_equipment(Equipment.Slot.HELMET, "helmet")
	assert_true(hud.refresh_portrait().contains("HELMED CENTURION"))

	gm.grant_magic_spear()
	hud.set_level_header(1, 1)
	hud.update_hud(1, 1, "Weapon: Magic Spear", "Marrow-Thief Cael", 45.0, 90.0)
	assert_true(hud.boss_bar.visible)
	assert_true(hud.coin_label.text.contains("25"))
	assert_true(hud.parts_label.text.contains("1/6"))
	assert_true(hud.equipment_label.text.contains("magic_spear"))

	var maze := MazeGenerator.generate(1, 1)
	var baked: ImageTexture = hud.bake_minimap_texture(maze["grid"])
	assert_not_null(baked)
	hud.set_minimap_data(maze["grid"], maze["spawn"], maze["boss_cell"])
	assert_true(hud.minimap_panel.draw.is_connected(hud._draw_minimap))
	assert_eq(hud.minimap_player_cell, maze["spawn"])
	assert_eq(hud.minimap_boss_cell, maze["boss_cell"])

	hud.show_banner("Memory Unlocked", 3.0)
	assert_eq(hud.banner_label.text, "Memory Unlocked")
	hud.show_boss_dialogue("Malakor", "Stay dead!", 4.0)
	assert_true(hud.dialogue_panel.visible)
	hud.show_vision_flashback("Memory I: Cold marble...", 4.0)
	assert_true(hud.vision_panel.visible)
	hud.trigger_damage_flash(0.9)
	assert_almost_eq(hud.damage_flash_alpha, 0.9, 0.001)


func test_modals_accessibility_and_settings_sliders() -> void:
	hud.toggle_pause(true)
	assert_true(hud.pause_panel.visible)
	assert_true(hud.modal_backdrop.visible)
	assert_not_null(hud.pause_panel.get_node_or_null("Content/ScreenshotBtn"))
	# Opening Settings from Pause must hide Pause so menus never overlap.
	hud.toggle_settings(true)
	assert_true(hud.settings_panel.visible)
	assert_false(hud.pause_panel.visible)
	# Closing Settings restores Pause cleanly.
	hud.toggle_settings(false)
	assert_false(hud.settings_panel.visible)
	assert_true(hud.pause_panel.visible)
	gm.add_clue("Clue A")
	# Opening Codex from Pause must hide Pause so modals never overlap.
	hud.toggle_codex(true)
	assert_true(hud.codex_panel.visible)
	assert_false(hud.pause_panel.visible)
	assert_true(hud.codex_text.text.contains("Clue A"))
	hud.toggle_codex(false)
	assert_false(hud.codex_panel.visible)
	assert_true(hud.pause_panel.visible)
	hud.toggle_shrine(true)
	assert_true(hud.shrine_panel.visible)
	assert_false(hud.pause_panel.visible)
	hud.toggle_shrine(false)
	assert_false(hud.shrine_panel.visible)
	assert_false(hud.modal_backdrop.visible)
	hud.show_death_screen()
	assert_true(hud.death_panel.visible)
	hud.show_victory_screen("Escaped Hell!")
	assert_true(hud.victory_panel.visible)
	assert_false(hud.death_panel.visible)
	assert_not_null(hud.victory_progress_bar)
	hud.hide_all_modals()
	assert_false(hud.victory_panel.visible)
	assert_false(hud.modal_backdrop.visible)
	assert_not_null(hud._make_hud_style())
	hud._sync_modal_backdrop()

	hud._on_music_slider_changed(0.6)
	hud._on_sfx_slider_changed(0.4)
	hud._on_colorblind_toggled(true)
	hud._on_text_scale_changed(1.25)
	assert_true(hud.colorblind_enabled)
	assert_almost_eq(hud.text_scale_factor, 1.25, 0.001)
	hud.apply_settings({"colorblind": false, "text_scale": 1.0, "music_volume": 0.9, "sfx_volume": 0.8})
	assert_false(hud.colorblind_enabled)

	hud.build_ui()
	var lbl: Label = hud._make_label("Tmp", "x")
	assert_not_null(lbl)
	lbl.free()
	var modal: VBoxContainer = hud._make_modal("TmpModal", "Tmp")
	var btn: Button = hud._add_button(modal, "TmpBtn", "Ok", func() -> void: pass)
	assert_not_null(btn)
	hud._build_pause_panel()
	hud._build_settings_panel()
	hud._build_codex_panel()
	hud._build_shrine_panel()
	hud._build_death_panel()
	hud._build_victory_panel()


func test_past_life_relics_hud_codex_dossier_and_victory_reveal() -> void:
	hud.update_hud(3, 1, "Weapon: Magic Spear")
	assert_true(hud.relics_label.text.contains("0/6"))
	for rid in PastLifeRelics.RELIC_ORDER:
		gm.reclaim_relic(rid)
	hud.update_hud(3, 6, "Weapon: Magic Spear")
	assert_true(hud.relics_label.text.contains("6/6"))

	hud.toggle_codex(true)
	assert_true(hud.codex_text.text.contains("PAST-LIFE IDENTITY DOSSIER (6/6 RELICS)"))
	assert_true(hud.codex_text.text.contains("Tarnished Signet Ring"))
	assert_true(hud.codex_text.text.contains("Broken Shackles"))

	hud.show_victory_screen("Centurion Marcus Vance ascends into the dawn.")
	assert_true(hud.victory_panel.visible)
	assert_true(hud.victory_text.text.contains("PAST-LIFE RELICS RECOVERED (6/6)"))
	assert_true(hud.victory_text.text.contains("Silver Acquittal Seal"))
	assert_true(hud.victory_text.text.contains("Broken Shackles"))
