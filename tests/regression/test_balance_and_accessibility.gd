extends GutTest

## Automated balance, narrative continuity, and accessibility regression audit
## covering all 18 levels (3 sets of 6), 6 Set 3 Past-Life Relics, economy,
## survivability, colorblind/text-scale HUD controls, audio buses, and dual inputs.

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")
const WeaponArsenal := preload("res://scripts/gameplay/weapon_arsenal.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")
const HudOverlay := preload("res://scripts/presentation/hud_overlay.gd")
const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")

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


func after_each() -> void:
	if audio != null and audio.has_method("stop_all"):
		audio.stop_all()


func test_campaign_balance_curves_economy_and_survivability() -> void:
	var specs: Array[Dictionary] = CampaignData.all_level_specs()
	assert_eq(specs.size(), 18, "Campaign must define exactly 18 levels")

	var prev_hp := 0.0
	var prev_dmg := 0.0
	var prev_area := 0
	var total_enemies := 0
	var total_set3_tolls := 0

	for i in range(specs.size()):
		var spec := specs[i]
		assert_eq(int(spec["index"]), i + 1)
		var w := int(spec["maze_width"])
		var h := int(spec["maze_height"])
		var area := w * h
		assert_gte(area, prev_area, "Maze footprint must not shrink across progression")
		prev_area = area

		var boss: Dictionary = spec["boss"]
		var hp := float(boss["health"])
		var dmg := float(boss["damage"])
		var spd := float(boss["speed"])
		assert_gt(hp, prev_hp, "Boss HP must escalate strictly at level %d" % (i + 1))
		assert_gt(dmg, prev_dmg, "Boss damage must escalate strictly at level %d" % (i + 1))
		assert_between(spd, 3.0, 6.5, "Boss movement speed must stay within fair bounds")
		prev_hp = hp
		prev_dmg = dmg

		var count := int(spec["enemy_count"])
		assert_gte(count, 6)
		total_enemies += count
		if int(spec["set"]) == 1:
			assert_eq(spec["enemy_types"], ["ghost"], "Set 1 enemies must be ghosts only")
		if int(spec["set"]) == 3:
			total_set3_tolls += int(spec["toll_cost"])

	# Economy check: total mandatory tolls (100 coins) are cleanly funded by enemy drops.
	assert_eq(total_set3_tolls, 100)
	assert_gte(total_enemies, 200)
	# Even at conservative 2.5 avg coins/enemy (copper=1, silver=5, gold=25), yields > 5x tolls.
	assert_gt(float(total_enemies) * 2.5, float(total_set3_tolls) * 4.0)

	# Combat TTK & survivability progression check across Sets 1, 2, and 3.
	var arsenal := WeaponArsenal.new(gm.ammo)
	var l1_hp := float(specs[0]["boss"]["health"])
	var ghost_dps: float = arsenal.compute_damage("left_punch", gm) / float(arsenal.weapons["left_punch"].fire_cooldown)
	assert_between(l1_hp / ghost_dps, 2.0, 8.0, "Level 1 ghost melee TTK should be 2s-8s")

	# Mid-campaign (Set 2 complete): full body + full gear + Magic Spear.
	for p in gm.BodyPart.values():
		gm.reclaim_part(p)
	gm.equipment.equip(Equipment.Slot.WEAPON, "short_gladius_sword")
	gm.equipment.equip(Equipment.Slot.SHIELD, "shield")
	gm.equipment.equip(Equipment.Slot.HELMET, "helmet")
	gm.equipment.equip(Equipment.Slot.BREASTPLATE, "breastplate")
	gm.equipment.equip(Equipment.Slot.GREAVES, "greaves")
	gm.equipment.equip(Equipment.Slot.BOOTS, "boots")
	gm.has_magic_spear = true
	gm.sync_vitals_with_progression()
	var gladius_dps: float = arsenal.compute_damage("gladius", gm) / float(arsenal.weapons["gladius"].fire_cooldown)
	var l12_hp := float(specs[11]["boss"]["health"])
	assert_between(l12_hp / gladius_dps, 2.0, 12.0, "Level 12 Gladius TTK should be balanced")

	# Endgame (Set 3 Level 18): 5 prior past-life relics active vs Malakor (950 HP, 40 DMG).
	for r in [
		PastLifeRelics.Relic.SIGNET_RING,
		PastLifeRelics.Relic.BRONZE_MEDALLION,
		PastLifeRelics.Relic.FAMILY_LOCKET,
		PastLifeRelics.Relic.TRIBUNAL_WRIT,
		PastLifeRelics.Relic.ACQUITTAL_SEAL,
	]:
		gm.reclaim_relic(r)
	gm.sync_vitals_with_progression()
	gm.vitals.health = gm.vitals.max_health
	gm.vitals.armor = gm.vitals.max_armor
	assert_almost_eq(gm.vitals.max_health, 175.0, 0.01)
	assert_almost_eq(gm.vitals.max_armor, 217.0, 0.01)
	var malakor_dmg := float(specs[17]["boss"]["damage"])
	var hits_to_die := int((gm.vitals.max_health + gm.vitals.max_armor) / malakor_dmg)
	assert_gte(hits_to_die, 9, "Fully geared Centurion must survive >= 9 unblocked Malakor hits")


func test_narrative_continuity_across_18_levels_and_relics() -> void:
	var specs: Array[Dictionary] = CampaignData.all_level_specs()
	var seen_titles := {}
	var seen_bosses := {}
	var seen_memories := {}
	var seen_clues := {}

	for spec in specs:
		var title := str(spec.get("title", "")).strip_edges()
		var mem := str(spec.get("memory_fragment", "")).strip_edges()
		var boss: Dictionary = spec.get("boss", {})
		var b_name := str(boss.get("name", "")).strip_edges()
		var intro := str(boss.get("intro", "")).strip_edges()
		var defeat := str(boss.get("defeat", "")).strip_edges()
		var clues: Array = spec.get("clues", [])

		assert_ne(title, "")
		assert_ne(mem, "")
		assert_ne(b_name, "")
		assert_ne(intro, "")
		assert_ne(defeat, "")
		assert_eq(clues.size(), 2, "Every level must provide 2 environmental clues")
		assert_false(seen_titles.has(title), "Duplicate level title: " + title)
		assert_false(seen_bosses.has(b_name), "Duplicate boss name: " + b_name)
		assert_false(seen_memories.has(mem), "Duplicate memory fragment")
		seen_titles[title] = true
		seen_bosses[b_name] = true
		seen_memories[mem] = true
		for c in clues:
			var cs := str(c).strip_edges()
			assert_ne(cs, "")
			assert_false(seen_clues.has(cs), "Duplicate clue: " + cs)
			seen_clues[cs] = true

	assert_eq(seen_clues.size(), 36)
	# Chronological identity arc checks.
	assert_true(str(specs[4]["memory_fragment"]).contains("Marcus Vance"))
	assert_true(str(specs[5]["boss"]["defeat"]).contains("Marcus Vance"))
	assert_true(str(specs[6]["clues"][0]).contains("LEGIO VII"))
	assert_true(str(specs[11]["memory_fragment"]).contains("Magic Spear"))

	# All 6 Set 3 past-life relics have unique non-empty clues tying into final truth.
	var seen_relic_clues := {}
	for i in range(6):
		var relic_id := PastLifeRelics.RELIC_ORDER[i]
		var rspec := PastLifeRelics.get_spec(relic_id)
		var rclue := str(rspec.get("clue", "")).strip_edges()
		assert_ne(rclue, "")
		assert_false(seen_relic_clues.has(rclue))
		seen_relic_clues[rclue] = true
		assert_eq(int(rspec["level"]), 13 + i)
		assert_eq(str(specs[12 + i]["boss"]["relic_clue"]), rclue)

	var finale := str(specs[17]["memory_fragment"])
	assert_true(finale.contains("Centurion Marcus Vance"))
	assert_true(finale.contains("Magistrate Severus"))
	assert_true(finale.contains("Malakor"))
	assert_true(finale.contains("Long Hard Road"))


func test_accessibility_colorblind_text_scale_audio_and_dual_inputs() -> void:
	hud.setup_hud(gm, audio)
	var maze := MazeGenerator.generate(1, 1)
	hud.set_minimap_data(maze["grid"], maze["spawn"], maze["boss_cell"])

	# 1. Colorblind high-contrast palette toggles shader uniform & minimap wall colors.
	var default_wall_col: Color = hud.minimap_wall_texture.get_image().get_pixel(0, 0)
	hud.apply_settings({"colorblind": true})
	assert_true(hud.colorblind_enabled)
	assert_true(bool(hud.haze_mat.get_shader_parameter("colorblind_mode")))
	var cb_wall_col: Color = hud.minimap_wall_texture.get_image().get_pixel(0, 0)
	assert_ne(cb_wall_col, default_wall_col, "Colorblind mode must change minimap palette")
	assert_gt(cb_wall_col.b, cb_wall_col.r, "Colorblind wall palette must avoid red-dominant hue")

	# 2. HUD Text Scale sweeps 0.85x..1.5x and clamps safely across all 12 labels.
	hud.apply_settings({"text_scale": 1.5})
	assert_almost_eq(hud.text_scale_factor, 1.5, 0.001)
	var expected_px := int(round(18.0 * 1.5))
	for lbl in [
		hud.level_label, hud.status_label, hud.weapon_label, hud.coin_label,
		hud.parts_label, hud.equipment_label, hud.relics_label, hud.boss_label,
		hud.banner_label, hud.portrait_label, hud.dialogue_label, hud.vision_label,
	]:
		assert_eq(lbl.get_theme_font_size("font_size"), expected_px)
	hud.apply_settings({"text_scale": 9.0})
	assert_almost_eq(hud.text_scale_factor, 1.5, 0.001)
	hud.apply_settings({"text_scale": 0.1})
	assert_almost_eq(hud.text_scale_factor, 0.85, 0.001)

	# 3. Independent Music and SFX audio buses respond cleanly including mute.
	var music_bus := AudioServer.get_bus_index("Music")
	var sfx_bus := AudioServer.get_bus_index("SFX")
	assert_ne(music_bus, -1)
	assert_ne(sfx_bus, -1)
	gm.settings_store.set_setting("music_volume", 0.0)
	gm.settings_store.set_setting("sfx_volume", 1.2)
	gm.settings_store.apply_to(audio)
	assert_almost_eq(AudioServer.get_bus_volume_db(music_bus), -80.0, 0.05)
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_bus), AudioManagerScript.volume_to_db(1.2), 0.05)
	audio.set_music_volume(1.0)
	audio.set_sfx_volume(1.0)

	# 4. Dual keyboard/mouse + gamepad input bindings for core actions.
	var dual_actions: Array[String] = [
		"move_forward", "move_back", "move_left", "move_right",
		"sprint", "crouch", "jump", "attack", "block",
		"reload", "interact", "weapon_next", "weapon_prev", "pause",
	]
	for act in dual_actions:
		assert_true(InputMap.has_action(act), "Missing required action: " + act)
		var has_kbm := false
		var has_pad := false
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey or ev is InputEventMouseButton:
				has_kbm = true
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				has_pad = true
		assert_true(has_kbm, "Action missing keyboard/mouse binding: " + act)
		assert_true(has_pad, "Action missing gamepad binding: " + act)
	assert_true(InputMap.has_action("codex"))
	assert_true(InputMap.has_action("screenshot"))
