extends CanvasLayer

## Full in-game HUD and presentation overlay:
## - Health, armor, active weapon/ammo/reload, Magic Spear cooldown, Shield status
## - Body-part reclamation & equipment trackers, coin counter (total + C/S/G)
## - Live minimap of the Hell maze, boss health bar, crosshair & heat-haze overlay
## - Memory/clue notification modal, Lore Codex, Pause Menu, Settings (volume,
##   colorblind mode, text scale), Upgrade Shrine shop, Death & Victory screens

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const GameState := preload("res://scripts/gameplay/game_state.gd")
const HEAT_HAZE_SHADER := preload("res://shaders/heat_haze.gdshader")

signal resume_requested
signal retry_requested
signal main_menu_requested
signal upgrade_purchased(upgrade_id: String)
signal save_requested(slot: int)

var gm_ref: Object = null
var audio_ref: Object = null
var root_control: Control = null
var haze_rect: ColorRect = null
var haze_mat: ShaderMaterial = null
var status_label: Label = null
var weapon_label: Label = null
var parts_label: Label = null
var equipment_label: Label = null
var coin_label: Label = null
var level_label: Label = null
var boss_bar: ProgressBar = null
var boss_label: Label = null
var banner_label: Label = null
var minimap_panel: Control = null

var pause_panel: PanelContainer = null
var settings_panel: PanelContainer = null
var codex_panel: PanelContainer = null
var codex_text: RichTextLabel = null
var shrine_panel: PanelContainer = null
var death_panel: PanelContainer = null
var victory_panel: PanelContainer = null
var victory_text: RichTextLabel = null

var music_slider: HSlider = null
var sfx_slider: HSlider = null
var colorblind_check: CheckButton = null
var text_scale_slider: HSlider = null

var colorblind_enabled: bool = false
var text_scale_factor: float = 1.0
var damage_flash_alpha: float = 0.0
var banner_timer: float = 0.0
var minimap_grid: Array = []
var minimap_player_cell: Vector2i = Vector2i(1, 1)
var minimap_boss_cell: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	if gm_ref == null and has_node("/root/GameManager"):
		gm_ref = get_node("/root/GameManager")
	if audio_ref == null and has_node("/root/AudioManager"):
		audio_ref = get_node("/root/AudioManager")
	build_ui()


func setup_hud(game_manager: Object, audio_manager: Object = null) -> void:
	gm_ref = game_manager
	audio_ref = audio_manager
	build_ui()
	if gm_ref != null and "settings_store" in gm_ref and gm_ref.settings_store != null:
		apply_settings(gm_ref.settings_store.to_dict())


func build_ui() -> void:
	if root_control != null:
		return
	root_control = Control.new()
	root_control.name = "HudRoot"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_control)

	# Heat-haze & damage flash full-screen overlay.
	haze_rect = ColorRect.new()
	haze_rect.name = "HeatHaze"
	haze_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	haze_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haze_mat = ShaderMaterial.new()
	haze_mat.shader = HEAT_HAZE_SHADER
	haze_rect.material = haze_mat
	root_control.add_child(haze_rect)

	# Top-left level & vitals HUD.
	var top_left := VBoxContainer.new()
	top_left.name = "TopLeftHud"
	top_left.position = Vector2(20, 16)
	root_control.add_child(top_left)

	level_label = _make_label("LevelLabel", "Set I - Level 1")
	status_label = _make_label("StatusLabel", "HP: 100/100 | Armor: 0/100")
	weapon_label = _make_label("WeaponLabel", "Weapon: Left Punch")
	coin_label = _make_label("CoinLabel", "Coins: 0 (C:0 S:0 G:0)")
	parts_label = _make_label("PartsLabel", "Body: 0/6")
	equipment_label = _make_label("EquipLabel", "Gear: None")
	for lbl in [level_label, status_label, weapon_label, coin_label, parts_label, equipment_label]:
		top_left.add_child(lbl)

	# Boss bar at top center.
	var boss_box := VBoxContainer.new()
	boss_box.name = "BossBox"
	boss_box.position = Vector2(560, 18)
	boss_box.custom_minimum_size = Vector2(800, 64)
	root_control.add_child(boss_box)
	boss_label = _make_label("BossLabel", "")
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = ProgressBar.new()
	boss_bar.name = "BossBar"
	boss_bar.custom_minimum_size = Vector2(800, 22)
	boss_bar.visible = false
	boss_box.add_child(boss_label)
	boss_box.add_child(boss_bar)

	# Banner for clues / memory fragments / boss rewards.
	banner_label = _make_label("BannerLabel", "")
	banner_label.position = Vector2(360, 110)
	banner_label.custom_minimum_size = Vector2(1200, 72)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_control.add_child(banner_label)

	# Crosshair at center.
	var crosshair := _make_label("Crosshair", "+")
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8, -14)
	root_control.add_child(crosshair)

	# Live Minimap in top-right.
	minimap_panel = Control.new()
	minimap_panel.name = "Minimap"
	minimap_panel.position = Vector2(1700, 16)
	minimap_panel.custom_minimum_size = Vector2(200, 200)
	minimap_panel.draw.connect(_draw_minimap)
	root_control.add_child(minimap_panel)

	_build_pause_panel()
	_build_settings_panel()
	_build_codex_panel()
	_build_shrine_panel()
	_build_death_panel()
	_build_victory_panel()


func _make_label(lbl_name: String, initial_text: String) -> Label:
	var lbl := Label.new()
	lbl.name = lbl_name
	lbl.text = initial_text
	return lbl


func _make_modal(panel_name: String, title_text: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -300
	panel.offset_top = -220
	panel.offset_right = 300
	panel.offset_bottom = 220
	panel.visible = false
	root_control.add_child(panel)

	var box := VBoxContainer.new()
	box.name = "Content"
	panel.add_child(box)

	var title := _make_label("Title", title_text)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	return box


func _build_pause_panel() -> void:
	var box := _make_modal("PausePanel", "PAUSED — THE LONG HARD ROAD")
	pause_panel = box.get_parent() as PanelContainer
	_add_button(box, "ResumeBtn", "Resume", func() -> void:
		hide_all_modals()
		resume_requested.emit()
	)
	_add_button(box, "SaveBtn", "Quick Save (Slot 1)", func() -> void:
		save_requested.emit(1)
		show_banner("Progress saved to Slot 1.")
	)
	_add_button(box, "CodexBtn", "Memory & Lore Codex", func() -> void:
		toggle_codex(true)
	)
	_add_button(box, "SettingsBtn", "Settings & Accessibility", func() -> void:
		toggle_settings(true)
	)
	_add_button(box, "MenuBtn", "Return to Main Menu", func() -> void:
		main_menu_requested.emit()
	)


func _build_settings_panel() -> void:
	var box := _make_modal("SettingsPanel", "SETTINGS & ACCESSIBILITY")
	settings_panel = box.get_parent() as PanelContainer

	box.add_child(_make_label("MusicLbl", "Music Volume"))
	music_slider = HSlider.new()
	music_slider.name = "MusicSlider"
	music_slider.min_value = 0.0
	music_slider.max_value = 1.5
	music_slider.step = 0.05
	music_slider.value = 1.0
	music_slider.value_changed.connect(_on_music_slider_changed)
	box.add_child(music_slider)

	box.add_child(_make_label("SfxLbl", "SFX Volume"))
	sfx_slider = HSlider.new()
	sfx_slider.name = "SfxSlider"
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.5
	sfx_slider.step = 0.05
	sfx_slider.value = 1.0
	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	box.add_child(sfx_slider)

	colorblind_check = CheckButton.new()
	colorblind_check.name = "ColorblindCheck"
	colorblind_check.text = "Colorblind High-Contrast Palette"
	colorblind_check.toggled.connect(_on_colorblind_toggled)
	box.add_child(colorblind_check)

	box.add_child(_make_label("ScaleLbl", "HUD Text Scale"))
	text_scale_slider = HSlider.new()
	text_scale_slider.name = "TextScaleSlider"
	text_scale_slider.min_value = 0.85
	text_scale_slider.max_value = 1.5
	text_scale_slider.step = 0.05
	text_scale_slider.value = 1.0
	text_scale_slider.value_changed.connect(_on_text_scale_changed)
	box.add_child(text_scale_slider)

	_add_button(box, "CloseSettingsBtn", "Back", func() -> void:
		settings_panel.visible = false
	)


func _build_codex_panel() -> void:
	var box := _make_modal("CodexPanel", "MEMORY & LORE CODEX")
	codex_panel = box.get_parent() as PanelContainer
	codex_text = RichTextLabel.new()
	codex_text.name = "CodexText"
	codex_text.custom_minimum_size = Vector2(560, 320)
	codex_text.fit_content = false
	box.add_child(codex_text)
	_add_button(box, "CloseCodexBtn", "Close Codex", func() -> void:
		codex_panel.visible = false
	)


func _build_shrine_panel() -> void:
	var box := _make_modal("ShrinePanel", "SOUL SHRINE — SPEND COINS")
	shrine_panel = box.get_parent() as PanelContainer
	for uid in CampaignData.available_upgrades():
		var spec := CampaignData.get_upgrade_spec(uid)
		var label := "%s (%d coins)" % [str(spec["name"]), int(spec["cost"])]
		var captured_id := uid
		_add_button(box, "Upgrade_" + uid, label, func() -> void:
			upgrade_purchased.emit(captured_id)
		)
	_add_button(box, "CloseShrineBtn", "Leave Shrine", func() -> void:
		shrine_panel.visible = false
	)


func _build_death_panel() -> void:
	var box := _make_modal("DeathPanel", "YOU FELL — YET REFUSE TO STAY DEAD")
	death_panel = box.get_parent() as PanelContainer
	_add_button(box, "RetryBtn", "Rise Again (Retry Level)", func() -> void:
		retry_requested.emit()
	)
	_add_button(box, "DeathMenuBtn", "Main Menu", func() -> void:
		main_menu_requested.emit()
	)


func _build_victory_panel() -> void:
	var box := _make_modal("VictoryPanel", "THE LONG HARD ROAD OUT OF HELL")
	victory_panel = box.get_parent() as PanelContainer
	victory_text = RichTextLabel.new()
	victory_text.name = "VictoryText"
	victory_text.custom_minimum_size = Vector2(560, 280)
	victory_text.text = "Whole in body, clad in steel, and bearing the Magic Spear, Centurion Marcus Vance shatters Magistrate Severus's false writ and ascends from the 18th circle into the dawn."
	box.add_child(victory_text)
	_add_button(box, "VictoryMenuBtn", "Return to Main Menu", func() -> void:
		main_menu_requested.emit()
	)


func _add_button(parent: Control, btn_name: String, label: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = label
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn


func update_hud(
	set_num: int,
	level_num: int,
	weapon_text: String,
	boss_name: String = "",
	boss_hp: float = 0.0,
	boss_max_hp: float = 0.0
) -> void:
	if root_control == null:
		build_ui()
	var spec := CampaignData.get_level_spec(set_num, level_num)
	var title := str(spec.get("title", "Set %d Level %d" % [set_num, level_num]))
	level_label.text = "%s | L%d: %s" % [CampaignData.get_set_title(set_num), level_num, title]
	weapon_label.text = weapon_text
	if gm_ref != null:
		status_label.text = "HP: %d/%d | Armor: %d/%d" % [
			int(round(gm_ref.vitals.health)),
			int(round(gm_ref.vitals.max_health)),
			int(round(gm_ref.vitals.armor)),
			int(round(gm_ref.vitals.max_armor)),
		]
		coin_label.text = "Coins: %d (C:%d S:%d G:%d)" % [
			gm_ref.coin_count(),
			gm_ref.denomination_count(gm_ref.Coin.COPPER),
			gm_ref.denomination_count(gm_ref.Coin.SILVER),
			gm_ref.denomination_count(gm_ref.Coin.GOLD),
		]
		parts_label.text = "Body Parts: %d/6" % gm_ref.reclaimed_parts.size()
		var gear: Array[String] = []
		for s in Equipment.Slot.values():
			var item: String = gm_ref.equipment.item_in(s)
			if item != "":
				gear.append(item)
		if gm_ref.has_magic_spear:
			gear.append("magic_spear")
		equipment_label.text = "Gear: " + (", ".join(gear) if not gear.is_empty() else "Ghost Form")
	if boss_max_hp > 0.0 and boss_hp > 0.0:
		boss_label.text = boss_name
		boss_bar.max_value = boss_max_hp
		boss_bar.value = boss_hp
		boss_bar.visible = true
	else:
		boss_label.text = ""
		boss_bar.visible = false


func set_minimap_data(grid: Array, player_cell: Vector2i, boss_cell: Vector2i) -> void:
	minimap_grid = grid
	minimap_player_cell = player_cell
	minimap_boss_cell = boss_cell
	if minimap_panel != null:
		minimap_panel.queue_redraw()


func show_banner(message: String, duration: float = 4.0) -> void:
	if banner_label != null:
		banner_label.text = message
	banner_timer = maxf(0.1, duration)


func trigger_damage_flash(strength: float = 0.85) -> void:
	damage_flash_alpha = clampf(strength, 0.0, 1.0)
	if haze_mat != null:
		haze_mat.set_shader_parameter("damage_flash", damage_flash_alpha)


func hide_all_modals() -> void:
	for panel in [pause_panel, settings_panel, codex_panel, shrine_panel, death_panel, victory_panel]:
		if panel != null:
			panel.visible = false


func toggle_pause(show_panel: bool) -> void:
	hide_all_modals()
	if pause_panel != null:
		pause_panel.visible = show_panel


func toggle_settings(show_panel: bool) -> void:
	if settings_panel != null:
		settings_panel.visible = show_panel


func toggle_codex(show_panel: bool) -> void:
	if codex_panel == null:
		return
	if show_panel and codex_text != null:
		var lines: Array[String] = []
		if gm_ref != null and not gm_ref.clues.is_empty():
			for i in range(gm_ref.clues.size()):
				lines.append("%d. %s" % [i + 1, gm_ref.clues[i]])
		else:
			lines.append("No memories recovered yet. Explore the maze and defeat its warden.")
		codex_text.text = "\n\n".join(lines)
	codex_panel.visible = show_panel


func toggle_shrine(show_panel: bool) -> void:
	if shrine_panel != null:
		shrine_panel.visible = show_panel


func show_death_screen() -> void:
	hide_all_modals()
	if death_panel != null:
		death_panel.visible = true


func show_victory_screen(summary: String = "") -> void:
	hide_all_modals()
	if victory_text != null and summary.strip_edges() != "":
		victory_text.text = summary
	if victory_panel != null:
		victory_panel.visible = true


## Applies audio and accessibility settings (colorblind palette + HUD text scale).
func apply_settings(settings: Dictionary) -> void:
	if settings.has("colorblind"):
		colorblind_enabled = bool(settings["colorblind"])
		if colorblind_check != null and colorblind_check.button_pressed != colorblind_enabled:
			colorblind_check.set_pressed_no_signal(colorblind_enabled)
		if haze_mat != null:
			haze_mat.set_shader_parameter("colorblind_mode", colorblind_enabled)
		if minimap_panel != null:
			minimap_panel.queue_redraw()
	var ts: Variant = settings.get("text_scale")
	if ts is int or ts is float:
		text_scale_factor = clampf(float(ts), 0.85, 1.5)
		var font_px := int(round(18.0 * text_scale_factor))
		for lbl in [level_label, status_label, weapon_label, coin_label, parts_label, equipment_label, boss_label, banner_label]:
			if lbl != null:
				lbl.add_theme_font_size_override("font_size", font_px)
		if text_scale_slider != null and not is_equal_approx(text_scale_slider.value, text_scale_factor):
			text_scale_slider.set_value_no_signal(text_scale_factor)
	var mv: Variant = settings.get("music_volume")
	if (mv is int or mv is float) and music_slider != null:
		music_slider.set_value_no_signal(float(mv))
	var sv: Variant = settings.get("sfx_volume")
	if (sv is int or sv is float) and sfx_slider != null:
		sfx_slider.set_value_no_signal(float(sv))


func _on_music_slider_changed(val: float) -> void:
	if gm_ref != null and "settings_store" in gm_ref and gm_ref.settings_store != null:
		gm_ref.settings_store.set_setting("music_volume", val)
		if audio_ref != null:
			gm_ref.settings_store.apply_to(audio_ref)


func _on_sfx_slider_changed(val: float) -> void:
	if gm_ref != null and "settings_store" in gm_ref and gm_ref.settings_store != null:
		gm_ref.settings_store.set_setting("sfx_volume", val)
		if audio_ref != null:
			gm_ref.settings_store.apply_to(audio_ref)


func _on_colorblind_toggled(enabled: bool) -> void:
	if gm_ref != null and "settings_store" in gm_ref and gm_ref.settings_store != null:
		gm_ref.settings_store.set_setting("colorblind", enabled)
		apply_settings(gm_ref.settings_store.to_dict())
	else:
		apply_settings({"colorblind": enabled})


func _on_text_scale_changed(val: float) -> void:
	if gm_ref != null and "settings_store" in gm_ref and gm_ref.settings_store != null:
		gm_ref.settings_store.set_setting("text_scale", val)
		apply_settings(gm_ref.settings_store.to_dict())
	else:
		apply_settings({"text_scale": val})


func _draw_minimap() -> void:
	if minimap_panel == null or minimap_grid.is_empty():
		return
	var h := minimap_grid.size()
	var w: int = minimap_grid[0].size() if h > 0 else 0
	if w <= 0:
		return
	var cell_px := minf(200.0 / float(w), 200.0 / float(h))
	var wall_col := Color(0.18, 0.28, 0.52, 0.9) if colorblind_enabled else Color(0.55, 0.10, 0.05, 0.9)
	var floor_col := Color(0.10, 0.12, 0.16, 0.8)
	var player_col := Color(0.95, 0.85, 0.12) if colorblind_enabled else Color(0.25, 0.95, 0.45)
	var boss_col := Color(0.95, 0.45, 0.05) if colorblind_enabled else Color(1.0, 0.15, 0.15)
	for y in range(h):
		for x in range(w):
			var rect := Rect2(x * cell_px, y * cell_px, cell_px - 1.0, cell_px - 1.0)
			minimap_panel.draw_rect(rect, wall_col if int(minimap_grid[y][x]) == 1 else floor_col)
	if minimap_boss_cell.x >= 0:
		minimap_panel.draw_rect(Rect2(minimap_boss_cell.x * cell_px, minimap_boss_cell.y * cell_px, cell_px, cell_px), boss_col)
	minimap_panel.draw_rect(Rect2(minimap_player_cell.x * cell_px, minimap_player_cell.y * cell_px, cell_px, cell_px), player_col)


func _process(delta: float) -> void:
	if damage_flash_alpha > 0.0:
		damage_flash_alpha = maxf(0.0, damage_flash_alpha - delta * 2.2)
		if haze_mat != null:
			haze_mat.set_shader_parameter("damage_flash", damage_flash_alpha)
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0 and banner_label != null:
			banner_label.text = ""
