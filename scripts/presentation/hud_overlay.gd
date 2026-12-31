extends CanvasLayer

## Full in-game HUD and presentation overlay:
## - Event-driven vitals, weapon/ammo/reload, Magic Spear cooldown, Shield status
## - Doom-style evolving protagonist portrait (Ghost -> Bloodied Head -> Helmeted)
## - Cached static-texture minimap with dynamic player/boss markers
## - Boss health bar, structured Boss Dialogue box, Flashback Vision vignette
## - Lore Codex, Pause Menu, Settings & Accessibility (Colorblind, Text Scale),
##   Upgrade Shrine shop, Death screen, and animated Dawn-Ascent Victory sequence

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const GameState := preload("res://scripts/gameplay/game_state.gd")
const SettingsStore := preload("res://scripts/gameplay/settings_store.gd")
const HEAT_HAZE_SHADER := preload("res://shaders/heat_haze.gdshader")

signal resume_requested
signal retry_requested
signal main_menu_requested
signal upgrade_purchased(upgrade_id: String)
signal save_requested(slot: int)
signal screenshot_requested

var gm_ref: Object = null
var audio_ref: Object = null
var root_control: Control = null
var top_left_card: PanelContainer = null
var haze_rect: ColorRect = null
var haze_mat: ShaderMaterial = null
var status_label: Label = null
var weapon_label: Label = null
var parts_label: Label = null
var equipment_label: Label = null
var relics_label: Label = null
var coin_label: Label = null
var level_label: Label = null
var portrait_panel: PanelContainer = null
var portrait_label: Label = null
var portrait_stage: String = "GHOST SPIRIT"
var boss_box: VBoxContainer = null
var boss_bar: ProgressBar = null
var boss_label: Label = null
var banner_label: Label = null
var heal_label: Label = null
var crosshair_label: Label = null
var hitmarker_label: Label = null
var dialogue_panel: PanelContainer = null
var dialogue_label: Label = null
var vision_panel: PanelContainer = null
var vision_label: Label = null
var minimap_panel: Control = null
var minimap_wall_texture: ImageTexture = null
var touch_controls: Control = null
var touch_buttons: Dictionary = {}
var touch_controls_enabled: bool = false

var modal_backdrop: ColorRect = null
var pause_panel: PanelContainer = null
var settings_panel: PanelContainer = null
var codex_panel: PanelContainer = null
var codex_text: RichTextLabel = null
var shrine_panel: PanelContainer = null
var death_panel: PanelContainer = null
var victory_panel: PanelContainer = null
var victory_text: RichTextLabel = null
var victory_progress_bar: ProgressBar = null

var music_slider: HSlider = null
var sfx_slider: HSlider = null
var colorblind_check: CheckButton = null
var fullscreen_check: CheckButton = null
var text_scale_slider: HSlider = null

var colorblind_enabled: bool = false
var fullscreen_enabled: bool = false
var text_scale_factor: float = 1.0

static var _roman_border_tex_cache: ImageTexture = null
var damage_flash_alpha: float = 0.0
var heal_flash_alpha: float = 0.0
var low_health_warning: bool = false
var _low_hp_time: float = 0.0
var heal_timer: float = 0.0
var hitmarker_timer: float = 0.0
var heal_amount_shown: float = 0.0
var banner_timer: float = 0.0
var dialogue_timer: float = 0.0
var vision_timer: float = 0.0
var victory_ascent_progress: float = 0.0
var _return_to_pause: bool = false
var _cached_level_header: String = ""
var _cached_set: int = 0
var _cached_level: int = 0
var minimap_grid: Array = []
var minimap_player_cell: Vector2i = Vector2i(1, 1)
var minimap_boss_cell: Vector2i = Vector2i(-1, -1)
var minimap_exit_cell: Vector2i = Vector2i(-1, -1)
var minimap_checkpoint_cell: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	if gm_ref == null and has_node("/root/GameManager"):
		gm_ref = get_node("/root/GameManager")
	if audio_ref == null and has_node("/root/AudioManager"):
		audio_ref = get_node("/root/AudioManager")
	build_ui()


func _exit_tree() -> void:
	minimap_wall_texture = null
	haze_mat = null
	touch_buttons.clear()
	minimap_grid = []


func setup_hud(game_manager: Object, audio_manager: Object = null) -> void:
	gm_ref = game_manager
	audio_ref = audio_manager
	build_ui()
	if gm_ref != null and "settings_store" in gm_ref and gm_ref.settings_store != null:
		apply_settings(gm_ref.settings_store.to_dict())
	refresh_portrait()


func build_ui() -> void:
	if root_control != null:
		return
	root_control = Control.new()
	root_control.name = "HudRoot"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_control)

	# Refractive heat-haze & damage flash full-screen overlay.
	haze_rect = ColorRect.new()
	haze_rect.name = "HeatHaze"
	haze_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	haze_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haze_mat = ShaderMaterial.new()
	haze_mat.shader = HEAT_HAZE_SHADER
	haze_rect.material = haze_mat
	root_control.add_child(haze_rect)

	# Top-left level & vitals HUD framed by carved Roman marble architecture.
	top_left_card = PanelContainer.new()
	top_left_card.name = "TopLeftCard"
	top_left_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_left_card.offset_left = 14.0
	top_left_card.offset_top = 14.0
	top_left_card.offset_right = 460.0
	top_left_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left_card.add_theme_stylebox_override("panel", build_roman_frame_style())
	root_control.add_child(top_left_card)

	var top_left := VBoxContainer.new()
	top_left.name = "TopLeftHud"
	top_left.add_theme_constant_override("separation", 4)
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left_card.add_child(top_left)

	level_label = _make_label("LevelLabel", "Set I - Level 1")
	status_label = _make_label("StatusLabel", "HP: 100/100 | Armor: 0/100")
	weapon_label = _make_label("WeaponLabel", "Weapon: Left Punch")
	coin_label = _make_label("CoinLabel", "Coins: 0 (C:0 S:0 G:0)")
	parts_label = _make_label("PartsLabel", "Body: 0/6")
	equipment_label = _make_label("EquipLabel", "Gear: None")
	relics_label = _make_label("RelicsLabel", "Past-Life Relics: 0/6")
	for lbl in [level_label, status_label, weapon_label, coin_label, parts_label, equipment_label, relics_label]:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(396.0, 0.0)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_left.add_child(lbl)

	# Top-center non-overlapping vertical stack: Boss bar -> Banner -> Vision flashback.
	var top_center := VBoxContainer.new()
	top_center.name = "TopCenterStack"
	top_center.anchor_left = 0.5
	top_center.anchor_right = 0.5
	top_center.anchor_top = 0.0
	top_center.anchor_bottom = 0.0
	top_center.offset_left = -420.0
	top_center.offset_right = 420.0
	top_center.offset_top = 16.0
	top_center.add_theme_constant_override("separation", 10)
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(top_center)

	boss_box = VBoxContainer.new()
	boss_box.name = "BossBox"
	boss_box.add_theme_constant_override("separation", 4)
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.add_child(boss_box)
	boss_label = _make_label("BossLabel", "")
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = ProgressBar.new()
	boss_bar.name = "BossBar"
	boss_bar.custom_minimum_size = Vector2(760.0, 22.0)
	boss_bar.visible = false
	boss_box.add_child(boss_label)
	boss_box.add_child(boss_bar)

	banner_label = _make_label("BannerLabel", "")
	banner_label.custom_minimum_size = Vector2(820.0, 0.0)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_label.visible = false
	banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.add_child(banner_label)

	vision_panel = PanelContainer.new()
	vision_panel.name = "VisionPanel"
	vision_panel.custom_minimum_size = Vector2(820.0, 0.0)
	vision_panel.add_theme_stylebox_override("panel", _make_hud_style(0.88, 14.0))
	vision_panel.visible = false
	vision_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_center.add_child(vision_panel)
	vision_label = _make_label("VisionLabel", "")
	vision_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vision_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vision_panel.add_child(vision_label)

	# Bottom-center non-overlapping stack: Boss dialogue above Doom portrait.
	var bottom_center := VBoxContainer.new()
	bottom_center.name = "BottomCenterStack"
	bottom_center.anchor_left = 0.5
	bottom_center.anchor_right = 0.5
	bottom_center.anchor_top = 1.0
	bottom_center.anchor_bottom = 1.0
	bottom_center.offset_left = -460.0
	bottom_center.offset_right = 460.0
	bottom_center.offset_top = -230.0
	bottom_center.offset_bottom = -16.0
	bottom_center.alignment = BoxContainer.ALIGNMENT_END
	bottom_center.add_theme_constant_override("separation", 10)
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(bottom_center)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.name = "BossDialoguePanel"
	dialogue_panel.custom_minimum_size = Vector2(880.0, 0.0)
	dialogue_panel.add_theme_stylebox_override("panel", _make_hud_style(0.88, 14.0))
	dialogue_panel.visible = false
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_center.add_child(dialogue_panel)
	dialogue_label = _make_label("DialogueLabel", "")
	dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_panel.add_child(dialogue_label)

	portrait_panel = PanelContainer.new()
	portrait_panel.name = "DoomPortrait"
	portrait_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait_panel.custom_minimum_size = Vector2(320.0, 56.0)
	portrait_panel.add_theme_stylebox_override("panel", _make_hud_style(0.84, 10.0))
	portrait_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_center.add_child(portrait_panel)
	portrait_label = _make_label("PortraitLabel", "[GHOST SPIRIT]")
	portrait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait_panel.add_child(portrait_label)

	# Crosshair centered via anchors (never overridden with raw .position).
	var crosshair := _make_label("Crosshair", "+")
	crosshair.anchor_left = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -12.0
	crosshair.offset_top = -14.0
	crosshair.offset_right = 12.0
	crosshair.offset_bottom = 14.0
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(crosshair)
	crosshair_label = crosshair

	# Hitmarker flashed over the crosshair whenever a player attack lands.
	hitmarker_label = _make_label("HitmarkerLabel", "X")
	hitmarker_label.anchor_left = 0.5
	hitmarker_label.anchor_right = 0.5
	hitmarker_label.anchor_top = 0.5
	hitmarker_label.anchor_bottom = 0.5
	hitmarker_label.offset_left = -14.0
	hitmarker_label.offset_top = -18.0
	hitmarker_label.offset_right = 14.0
	hitmarker_label.offset_bottom = 18.0
	hitmarker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hitmarker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hitmarker_label.add_theme_font_size_override("font_size", 28)
	hitmarker_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	hitmarker_label.visible = false
	hitmarker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(hitmarker_label)

	# Floating "+HP" heal feedback just below the crosshair so health gains
	# from walk-over pickups (and leech/shrine healing) are unmistakable.
	heal_label = _make_label("HealLabel", "")
	heal_label.anchor_left = 0.5
	heal_label.anchor_right = 0.5
	heal_label.anchor_top = 0.5
	heal_label.anchor_bottom = 0.5
	heal_label.offset_left = -160.0
	heal_label.offset_top = 18.0
	heal_label.offset_right = 160.0
	heal_label.offset_bottom = 58.0
	heal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heal_label.add_theme_font_size_override("font_size", 30)
	heal_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45))
	heal_label.visible = false
	heal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(heal_label)

	# Live Minimap anchored top-right so it never collides across resolutions.
	minimap_panel = Control.new()
	minimap_panel.name = "Minimap"
	minimap_panel.anchor_left = 1.0
	minimap_panel.anchor_right = 1.0
	minimap_panel.anchor_top = 0.0
	minimap_panel.anchor_bottom = 0.0
	minimap_panel.offset_left = -216.0
	minimap_panel.offset_top = 16.0
	minimap_panel.offset_right = -16.0
	minimap_panel.offset_bottom = 216.0
	minimap_panel.custom_minimum_size = Vector2(200.0, 200.0)
	minimap_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_panel.draw.connect(_draw_minimap)
	root_control.add_child(minimap_panel)

	_build_touch_controls()

	# Dimming backdrop rendered behind modals and above HUD readouts.
	modal_backdrop = ColorRect.new()
	modal_backdrop.name = "ModalBackdrop"
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.color = Color(0.02, 0.01, 0.01, 0.80)
	modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_backdrop.visible = false
	root_control.add_child(modal_backdrop)

	_build_pause_panel()
	_build_settings_panel()
	_build_codex_panel()
	_build_shrine_panel()
	_build_death_panel()
	_build_victory_panel()


## Generates and caches a 9-slice classical Roman Carrara marble architectural
## border texture (carved entablature cornice, dentil frieze, fluted pilasters,
## ornate gold corner bosses, and dark obsidian-crimson status interior).
static func build_roman_border_texture(tex_size: int = 128) -> ImageTexture:
	if _roman_border_tex_cache != null and tex_size == 128:
		return _roman_border_tex_cache
	var s := clampi(tex_size, 64, 256)
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var border_px := int(round(float(s) * 0.18))  # ~23 px on 128x128
	var corner_px := border_px + 4
	var inv_s := 1.0 / float(s)

	for y in range(s):
		for x in range(s):
			var d_left := x
			var d_right := s - 1 - x
			var d_top := y
			var d_bottom := s - 1 - y
			var d_edge := mini(mini(d_left, d_right), mini(d_top, d_bottom))
			var in_corner := (mini(d_left, d_right) < corner_px) and (mini(d_top, d_bottom) < corner_px)

			if d_edge >= border_px:
				# Dark translucent obsidian-crimson interior for razor-sharp HUD legibility.
				var inner_glow := clampf(1.0 - float(d_edge - border_px) / 8.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.06 + inner_glow * 0.08, 0.02 + inner_glow * 0.02, 0.02, 0.84))
				continue

			var u := float(x) * inv_s
			var v := float(y) * inv_s
			var t_border := float(d_edge) / maxf(1.0, float(border_px))

			# Carrara marble veining.
			var vein := sin(u * 20.0 + v * 26.0 + sin(v * 14.0 - u * 9.0) * 1.6)
			var v_mask := clampf((absf(vein) - 0.80) / 0.20, 0.0, 1.0)
			var base_r := lerpf(0.90, 0.62, v_mask * 0.55)
			var base_g := lerpf(0.86, 0.59, v_mask * 0.55)
			var base_b := lerpf(0.79, 0.54, v_mask * 0.50)

			var shade := 0.88
			var is_gold := false

			if d_edge <= 2:
				# Outer carved stone rim bevel.
				shade = 1.06 if (d_top <= 2 or d_left <= 2) else 0.64
			elif d_edge >= border_px - 3:
				# Inner Imperial gold-leaf trim fillet.
				is_gold = true
				shade = 0.96 + 0.14 * sin(t_border * PI)
			elif in_corner:
				# Carved Roman corner plinth & golden rosette boss.
				var cx := float(d_left if d_left < d_right else d_right) - float(border_px) * 0.5
				var cy := float(d_top if d_top < d_bottom else d_bottom) - float(border_px) * 0.5
				var cr := sqrt(cx * cx + cy * cy) / maxf(1.0, float(border_px) * 0.45)
				if cr < 0.55:
					is_gold = true
					shade = 1.08 - cr * 0.45
				elif cr < 0.82:
					shade = 0.70 + 0.25 * cos(atan2(cy, cx) * 8.0)
				else:
					shade = 0.92
			else:
				# Horizontal edges: carved Roman dentil cornice blocks;
				# Vertical edges: miniature fluted marble pilaster channels.
				var horiz := mini(d_top, d_bottom) <= mini(d_left, d_right)
				if horiz:
					var dentil_band := t_border > 0.30 and t_border < 0.72
					var dentil := 1.0 if (int(floor(float(x) / 6.0)) % 2 == 0) else 0.58
					shade = (0.94 * dentil) if dentil_band else (0.98 - absf(t_border - 0.5) * 0.42)
				else:
					var flute := cos(t_border * 3.0 * TAU)
					shade = 0.86 + 0.18 * flute

			if is_gold:
				base_r = 0.93
				base_g = 0.74
				base_b = 0.34

			# Subtle warm Hellfire ember reflection near the inner lip.
			var ember := clampf((t_border - 0.68) / 0.32, 0.0, 1.0) * 0.20
			img.set_pixel(
				x,
				y,
				Color(
					clampf(base_r * shade + ember * 0.90, 0.0, 1.0),
					clampf(base_g * shade + ember * 0.32, 0.0, 1.0),
					clampf(base_b * shade + ember * 0.06, 0.0, 1.0),
					0.98
				)
			)

	var tex := ImageTexture.create_from_image(img)
	if tex_size == 128:
		_roman_border_tex_cache = tex
	return tex


static func build_roman_frame_style() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = build_roman_border_texture()
	style.texture_margin_left = 26.0
	style.texture_margin_right = 26.0
	style.texture_margin_top = 26.0
	style.texture_margin_bottom = 26.0
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return style


func _make_hud_style(alpha: float = 0.82, pad: float = 12.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.02, 0.02, alpha)
	style.border_color = Color(0.72, 0.16, 0.08, 0.90)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	return style


func _make_label(lbl_name: String, initial_text: String) -> Label:
	var lbl := Label.new()
	lbl.name = lbl_name
	lbl.text = initial_text
	return lbl


func _make_modal(panel_name: String, title_text: String) -> VBoxContainer:
	var existing := root_control.get_node_or_null(panel_name)
	if existing != null:
		root_control.remove_child(existing)
		existing.free()
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -330.0
	panel.offset_top = -260.0
	panel.offset_right = 330.0
	panel.offset_bottom = 260.0
	panel.add_theme_stylebox_override("panel", _make_hud_style(0.97, 24.0))
	panel.visible = false
	root_control.add_child(panel)

	var box := VBoxContainer.new()
	box.name = "Content"
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := _make_label("Title", title_text)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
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
	_add_button(box, "ScreenshotBtn", "Save Screenshot (F12)", func() -> void:
		hide_all_modals()
		screenshot_requested.emit()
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

	fullscreen_check = CheckButton.new()
	fullscreen_check.name = "FullscreenCheck"
	fullscreen_check.text = "Fullscreen Mode (F11)"
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	box.add_child(fullscreen_check)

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
		toggle_settings(false)
	)


func _build_codex_panel() -> void:
	var box := _make_modal("CodexPanel", "MEMORY & LORE CODEX")
	codex_panel = box.get_parent() as PanelContainer
	codex_text = RichTextLabel.new()
	codex_text.name = "CodexText"
	codex_text.custom_minimum_size = Vector2(580, 340)
	codex_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	codex_text.fit_content = false
	box.add_child(codex_text)
	_add_button(box, "CloseCodexBtn", "Close Codex", func() -> void:
		toggle_codex(false)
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
		toggle_shrine(false)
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
	victory_progress_bar = ProgressBar.new()
	victory_progress_bar.name = "AscentBar"
	victory_progress_bar.min_value = 0.0
	victory_progress_bar.max_value = 100.0
	victory_progress_bar.value = 0.0
	box.add_child(victory_progress_bar)
	victory_text = RichTextLabel.new()
	victory_text.name = "VictoryText"
	victory_text.custom_minimum_size = Vector2(580, 300)
	victory_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	victory_text.text = "Whole in body, clad in steel, and bearing the Magic Spear, Centurion Marcus Vance shatters Magistrate Severus's false writ and ascends from the 18th circle into the dawn."
	box.add_child(victory_text)
	_add_button(box, "VictoryMenuBtn", "Return to Main Menu", func() -> void:
		main_menu_requested.emit()
	)


func _add_button(parent: Control, btn_name: String, label: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = label
	btn.custom_minimum_size = Vector2(0.0, 40.0)
	btn.pressed.connect(cb)
	parent.add_child(btn)
	return btn


static func is_mobile_platform() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()


func _build_touch_controls() -> void:
	if touch_controls != null and is_instance_valid(touch_controls):
		return
	touch_controls = Control.new()
	touch_controls.name = "TouchControls"
	touch_controls.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_controls_enabled = is_mobile_platform()
	touch_controls.visible = touch_controls_enabled
	root_control.add_child(touch_controls)
	touch_buttons.clear()

	# Bottom-left virtual D-pad for Android / iOS / touchscreens.
	var dpad := GridContainer.new()
	dpad.name = "TouchDpad"
	dpad.columns = 3
	dpad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dpad.offset_left = 24.0
	dpad.offset_top = -224.0
	dpad.offset_right = 224.0
	dpad.offset_bottom = -24.0
	dpad.add_theme_constant_override("h_separation", 6)
	dpad.add_theme_constant_override("v_separation", 6)
	touch_controls.add_child(dpad)

	var dpad_layout: Array[Dictionary] = [
		{"label": "", "action": ""},
		{"label": "W", "action": "move_forward"},
		{"label": "", "action": ""},
		{"label": "A", "action": "move_left"},
		{"label": "S", "action": "move_back"},
		{"label": "D", "action": "move_right"},
	]
	for entry in dpad_layout:
		var act := str(entry["action"])
		if act == "":
			var spacer := Control.new()
			spacer.custom_minimum_size = Vector2(60.0, 60.0)
			spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dpad.add_child(spacer)
		else:
			var b := Button.new()
			b.name = "Touch_" + act
			b.text = str(entry["label"])
			b.custom_minimum_size = Vector2(60.0, 60.0)
			b.button_down.connect(_press_touch_action.bind(act))
			b.button_up.connect(_release_touch_action.bind(act))
			dpad.add_child(b)
			touch_buttons[act] = b

	# Bottom-right combat & interact pad for mobile play.
	var apad := GridContainer.new()
	apad.name = "TouchActions"
	apad.columns = 2
	apad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	apad.offset_left = -228.0
	apad.offset_top = -224.0
	apad.offset_right = -24.0
	apad.offset_bottom = -24.0
	apad.add_theme_constant_override("h_separation", 8)
	apad.add_theme_constant_override("v_separation", 8)
	touch_controls.add_child(apad)

	var action_layout: Array[Dictionary] = [
		{"label": "ATK", "action": "attack"},
		{"label": "KICK", "action": "alt_attack"},
		{"label": "BLK", "action": "block"},
		{"label": "JUMP", "action": "jump"},
		{"label": "USE", "action": "interact"},
		{"label": "WPN", "action": "weapon_next"},
	]
	for entry in action_layout:
		var act := str(entry["action"])
		var b := Button.new()
		b.name = "Touch_" + act
		b.text = str(entry["label"])
		b.custom_minimum_size = Vector2(92.0, 56.0)
		b.button_down.connect(_press_touch_action.bind(act))
		b.button_up.connect(_release_touch_action.bind(act))
		apad.add_child(b)
		touch_buttons[act] = b


func set_touch_controls_visible(enabled: bool) -> void:
	touch_controls_enabled = enabled
	if touch_controls != null:
		var modal_open := modal_backdrop != null and modal_backdrop.visible
		touch_controls.visible = enabled and not modal_open


func _press_touch_action(action_name: String) -> void:
	if InputMap.has_action(action_name):
		Input.action_press(action_name)


func _release_touch_action(action_name: String) -> void:
	if InputMap.has_action(action_name):
		Input.action_release(action_name)


func set_level_header(set_num: int, level_num: int) -> void:
	if _cached_set == set_num and _cached_level == level_num and _cached_level_header != "":
		return
	_cached_set = set_num
	_cached_level = level_num
	var spec := CampaignData.get_level_spec_readonly(set_num, level_num)
	var title := str(spec.get("title", "Set %d Level %d" % [set_num, level_num]))
	_cached_level_header = "%s | L%d: %s" % [CampaignData.get_set_title(set_num), level_num, title]
	if level_label != null:
		level_label.text = _cached_level_header


func refresh_portrait() -> String:
	var stage := "GHOST SPIRIT"
	var mood := "STEADY"
	if gm_ref != null:
		if gm_ref.equipment != null and gm_ref.equipment.has_item(Equipment.Slot.HELMET):
			stage = "HELMED CENTURION"
		elif gm_ref.has_part(gm_ref.BodyPart.HEAD):
			stage = "BLOODIED HEAD"
		elif gm_ref.reclaimed_parts.size() > 0:
			stage = "EMBODYING (%d/6)" % gm_ref.reclaimed_parts.size()
		var hp_ratio: float = float(gm_ref.vitals.health) / maxf(1.0, float(gm_ref.vitals.max_health))
		if hp_ratio <= 0.25:
			mood = "CRITICAL"
		elif hp_ratio <= 0.6:
			mood = "BLOODIED"
	portrait_stage = "%s — %s" % [stage, mood]
	if portrait_label != null:
		portrait_label.text = "[ %s ]" % portrait_stage
	return portrait_stage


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
	set_level_header(set_num, level_num)
	weapon_label.text = weapon_text
	if gm_ref != null:
		var hp_ratio := float(gm_ref.vitals.health) / maxf(1.0, float(gm_ref.vitals.max_health))
		low_health_warning = hp_ratio > 0.0 and hp_ratio <= 0.25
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
		if relics_label != null and "relics" in gm_ref and gm_ref.relics != null:
			relics_label.text = "Past-Life Relics: %d/6" % int(gm_ref.relics.count())
		refresh_portrait()
	if boss_max_hp > 0.0 and boss_hp > 0.0:
		boss_label.text = boss_name
		boss_bar.max_value = boss_max_hp
		boss_bar.value = boss_hp
		boss_bar.visible = true
		if boss_box != null:
			boss_box.visible = true
	else:
		boss_label.text = ""
		boss_bar.visible = false
		if boss_box != null:
			boss_box.visible = false


## Bakes static maze walls once into a GPU ImageTexture so minimap redraws
## issue a single texture blit + 2 dynamic dots instead of hundreds of rects.
func bake_minimap_texture(grid: Array) -> ImageTexture:
	if grid.is_empty():
		minimap_wall_texture = null
		return null
	var h := grid.size()
	var w: int = (grid[0] as Array).size() if h > 0 else 0
	if w <= 0:
		minimap_wall_texture = null
		return null
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var wall_col := Color(0.18, 0.28, 0.52, 0.92) if colorblind_enabled else Color(0.55, 0.10, 0.05, 0.92)
	var floor_col := Color(0.10, 0.12, 0.16, 0.80)
	for y in range(h):
		for x in range(w):
			img.set_pixel(x, y, wall_col if int(grid[y][x]) == 1 else floor_col)
	minimap_wall_texture = ImageTexture.create_from_image(img)
	return minimap_wall_texture


func set_minimap_data(grid: Array, player_cell: Vector2i, boss_cell: Vector2i, exit_cell: Vector2i = Vector2i(-1, -1), checkpoint_cell: Vector2i = Vector2i(-1, -1)) -> void:
	var grid_changed := minimap_grid != grid or minimap_wall_texture == null
	var marker_changed := minimap_player_cell != player_cell or minimap_boss_cell != boss_cell or minimap_exit_cell != exit_cell or minimap_checkpoint_cell != checkpoint_cell
	minimap_grid = grid
	minimap_player_cell = player_cell
	minimap_boss_cell = boss_cell
	minimap_exit_cell = exit_cell
	minimap_checkpoint_cell = checkpoint_cell
	if grid_changed:
		bake_minimap_texture(grid)
	if (grid_changed or marker_changed) and minimap_panel != null:
		minimap_panel.queue_redraw()


func show_banner(message: String, duration: float = 4.0) -> void:
	if banner_label != null:
		banner_label.text = message
		banner_label.visible = message.strip_edges() != ""
	banner_timer = maxf(0.1, duration)


func show_boss_dialogue(speaker: String, line: String, duration: float = 4.5) -> void:
	if dialogue_panel == null or dialogue_label == null or line.strip_edges() == "":
		return
	dialogue_label.text = "%s: \"%s\"" % [speaker, line]
	dialogue_panel.visible = true
	dialogue_timer = maxf(0.5, duration)


func show_vision_flashback(memory_text: String, duration: float = 5.5) -> void:
	if vision_panel == null or vision_label == null or memory_text.strip_edges() == "":
		return
	vision_label.text = "VISION FLASHBACK\n%s" % memory_text
	vision_panel.visible = true
	vision_timer = maxf(0.5, duration)


func trigger_damage_flash(strength: float = 0.85) -> void:
	damage_flash_alpha = clampf(strength, 0.0, 1.0)
	if haze_mat != null:
		haze_mat.set_shader_parameter("damage_flash", damage_flash_alpha)


## Makes a health gain unmistakable: green heal flash on the heat-haze
## overlay, a floating "+N HP" label under the crosshair, and a refreshed
## protagonist portrait. Non-positive amounts are ignored.
func trigger_heal_feedback(amount: float) -> void:
	if amount <= 0.0:
		return
	heal_amount_shown = amount
	heal_flash_alpha = clampf(0.55 + amount / 100.0, 0.55, 1.0)
	heal_timer = 1.6
	if haze_mat != null:
		haze_mat.set_shader_parameter("heal_flash", heal_flash_alpha)
	if heal_label != null:
		heal_label.text = "+%d HP" % int(round(amount))
		var col := Color(1.0, 0.82, 0.20) if colorblind_enabled else Color(0.35, 1.0, 0.45)
		heal_label.add_theme_color_override("font_color", col)
		heal_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
		heal_label.visible = true
	refresh_portrait()


## Flashes a brief hitmarker over the crosshair when a player hit lands.
func trigger_hitmarker() -> void:
	hitmarker_timer = 0.35
	if hitmarker_label != null:
		hitmarker_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
		hitmarker_label.visible = true


func _sync_modal_backdrop() -> void:
	if modal_backdrop == null:
		return
	var any_visible := false
	for panel in [pause_panel, settings_panel, codex_panel, shrine_panel, death_panel, victory_panel]:
		if panel != null and panel.visible:
			any_visible = true
			break
	modal_backdrop.visible = any_visible
	if touch_controls != null:
		touch_controls.visible = touch_controls_enabled and not any_visible


func hide_all_modals() -> void:
	_return_to_pause = false
	for panel in [pause_panel, settings_panel, codex_panel, shrine_panel, death_panel, victory_panel]:
		if panel != null:
			panel.visible = false
	_sync_modal_backdrop()


func toggle_pause(show_panel: bool) -> void:
	hide_all_modals()
	if pause_panel != null:
		pause_panel.visible = show_panel
	_sync_modal_backdrop()


func toggle_settings(show_panel: bool) -> void:
	if settings_panel == null:
		return
	if show_panel:
		var from_pause := pause_panel != null and pause_panel.visible
		hide_all_modals()
		_return_to_pause = from_pause
		settings_panel.visible = true
	else:
		settings_panel.visible = false
		if _return_to_pause and pause_panel != null:
			_return_to_pause = false
			pause_panel.visible = true
	_sync_modal_backdrop()


func toggle_codex(show_panel: bool) -> void:
	if codex_panel == null:
		return
	if show_panel:
		var from_pause := pause_panel != null and pause_panel.visible
		hide_all_modals()
		_return_to_pause = from_pause
		if codex_text != null:
			var lines: Array[String] = []
			if gm_ref != null and "relics" in gm_ref and gm_ref.relics != null:
				var dossier: Array[String] = gm_ref.relics.identity_dossier()
				if not dossier.is_empty():
					lines.append("=== PAST-LIFE IDENTITY DOSSIER (%d/6 RELICS) ===" % dossier.size())
					for entry in dossier:
						lines.append("- %s" % entry)
					lines.append("=== MEMORY & CLUE JOURNAL ===")
			if gm_ref != null and not gm_ref.clues.is_empty():
				for i in range(gm_ref.clues.size()):
					lines.append("%d. %s" % [i + 1, gm_ref.clues[i]])
			elif lines.is_empty():
				lines.append("No memories recovered yet. Explore the maze and defeat its warden.")
			codex_text.text = "\n\n".join(lines)
		codex_panel.visible = true
	else:
		codex_panel.visible = false
		if _return_to_pause and pause_panel != null:
			_return_to_pause = false
			pause_panel.visible = true
	_sync_modal_backdrop()


func toggle_shrine(show_panel: bool) -> void:
	if shrine_panel == null:
		return
	if show_panel:
		hide_all_modals()
		shrine_panel.visible = true
	else:
		shrine_panel.visible = false
	_sync_modal_backdrop()


func show_death_screen() -> void:
	hide_all_modals()
	if death_panel != null:
		death_panel.visible = true
	_sync_modal_backdrop()


func show_victory_screen(summary: String = "") -> void:
	hide_all_modals()
	victory_ascent_progress = 0.0
	if victory_progress_bar != null:
		victory_progress_bar.value = 0.0
	if victory_text != null:
		var body := summary.strip_edges()
		if body == "":
			body = victory_text.text
		if gm_ref != null and "relics" in gm_ref and gm_ref.relics != null:
			var dossier: Array[String] = gm_ref.relics.identity_dossier()
			if not dossier.is_empty():
				body += "\n\n=== PAST-LIFE RELICS RECOVERED (%d/6) ===\n%s" % [
					dossier.size(),
					"\n".join(dossier),
				]
		victory_text.text = body
	if victory_panel != null:
		victory_panel.visible = true
	_sync_modal_backdrop()


## Applies audio and accessibility settings (colorblind palette + HUD text scale).
func apply_settings(settings: Dictionary) -> void:
	if settings.has("colorblind"):
		colorblind_enabled = bool(settings["colorblind"])
		if colorblind_check != null and colorblind_check.button_pressed != colorblind_enabled:
			colorblind_check.set_pressed_no_signal(colorblind_enabled)
		if haze_mat != null:
			haze_mat.set_shader_parameter("colorblind_mode", colorblind_enabled)
		if not minimap_grid.is_empty():
			bake_minimap_texture(minimap_grid)
		if minimap_panel != null:
			minimap_panel.queue_redraw()
	var ts: Variant = settings.get("text_scale")
	if ts is int or ts is float:
		text_scale_factor = clampf(float(ts), 0.85, 1.5)
		var font_px := int(round(18.0 * text_scale_factor))
		for lbl in [level_label, status_label, weapon_label, coin_label, parts_label, equipment_label, relics_label, boss_label, banner_label, portrait_label, dialogue_label, vision_label]:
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
	if settings.has("fullscreen"):
		fullscreen_enabled = bool(settings["fullscreen"])
		if fullscreen_check != null and fullscreen_check.button_pressed != fullscreen_enabled:
			fullscreen_check.set_pressed_no_signal(fullscreen_enabled)
		SettingsStore.apply_fullscreen(fullscreen_enabled)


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


func _on_fullscreen_toggled(enabled: bool) -> void:
	if gm_ref != null and "settings_store" in gm_ref and gm_ref.settings_store != null:
		gm_ref.settings_store.set_setting("fullscreen", enabled)
		apply_settings(gm_ref.settings_store.to_dict())
	else:
		apply_settings({"fullscreen": enabled})


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_F11:
		_on_fullscreen_toggled(not fullscreen_enabled)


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
	var w: int = (minimap_grid[0] as Array).size() if h > 0 else 0
	if w <= 0:
		return
	var cell_px := minf(200.0 / float(w), 200.0 / float(h))
	var board_rect := Rect2(0.0, 0.0, float(w) * cell_px, float(h) * cell_px)
	if minimap_wall_texture != null:
		minimap_panel.draw_texture_rect(minimap_wall_texture, board_rect, false)
	var player_col := Color(0.95, 0.85, 0.12) if colorblind_enabled else Color(0.25, 0.95, 0.45)
	var boss_col := Color(0.95, 0.45, 0.05) if colorblind_enabled else Color(1.0, 0.15, 0.15)
	if minimap_boss_cell.x >= 0:
		minimap_panel.draw_rect(Rect2(minimap_boss_cell.x * cell_px, minimap_boss_cell.y * cell_px, cell_px, cell_px), boss_col)
	if minimap_exit_cell.x >= 0:
		var exit_rect := Rect2(minimap_exit_cell.x * cell_px, minimap_exit_cell.y * cell_px, cell_px, cell_px)
		minimap_panel.draw_rect(exit_rect, Color(0.85, 0.12, 0.92) if not colorblind_enabled else Color(0.70, 0.30, 1.0))
	if minimap_checkpoint_cell.x >= 0:
		var inset := cell_px * 0.25
		var cp_rect := Rect2(minimap_checkpoint_cell.x * cell_px + inset, minimap_checkpoint_cell.y * cell_px + inset, cell_px - inset * 2.0, cell_px - inset * 2.0)
		minimap_panel.draw_rect(cp_rect, Color(0.25, 0.78, 1.0) if not colorblind_enabled else Color(0.95, 0.85, 0.12))
	minimap_panel.draw_rect(Rect2(minimap_player_cell.x * cell_px, minimap_player_cell.y * cell_px, cell_px, cell_px), player_col)


func _process(delta: float) -> void:
	if damage_flash_alpha > 0.0:
		damage_flash_alpha = maxf(0.0, damage_flash_alpha - delta * 2.2)
		if haze_mat != null:
			haze_mat.set_shader_parameter("damage_flash", damage_flash_alpha)
	if low_health_warning:
		_low_hp_time += delta
		if damage_flash_alpha <= 0.0 and haze_mat != null:
			haze_mat.set_shader_parameter("damage_flash", 0.16 + 0.12 * sin(_low_hp_time * 6.0))
	elif _low_hp_time > 0.0:
		_low_hp_time = 0.0
		if damage_flash_alpha <= 0.0 and haze_mat != null:
			haze_mat.set_shader_parameter("damage_flash", 0.0)
	if heal_flash_alpha > 0.0:
		heal_flash_alpha = maxf(0.0, heal_flash_alpha - delta * 1.4)
		if haze_mat != null:
			haze_mat.set_shader_parameter("heal_flash", heal_flash_alpha)
	if heal_timer > 0.0:
		heal_timer -= delta
		if heal_label != null:
			heal_label.modulate.a = clampf(heal_timer, 0.0, 1.0)
			if heal_timer <= 0.0:
				heal_label.visible = false
				heal_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if hitmarker_timer > 0.0:
		hitmarker_timer -= delta
		if hitmarker_label != null:
			hitmarker_label.modulate.a = clampf(hitmarker_timer / 0.35, 0.0, 1.0)
			if hitmarker_timer <= 0.0:
				hitmarker_label.visible = false
				hitmarker_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0 and banner_label != null:
			banner_label.text = ""
			banner_label.visible = false
	if dialogue_timer > 0.0:
		dialogue_timer -= delta
		if dialogue_timer <= 0.0 and dialogue_panel != null:
			dialogue_panel.visible = false
	if vision_timer > 0.0:
		vision_timer -= delta
		if vision_timer <= 0.0 and vision_panel != null:
			vision_panel.visible = false
	if victory_panel != null and victory_panel.visible and victory_ascent_progress < 100.0:
		victory_ascent_progress = minf(100.0, victory_ascent_progress + delta * 18.0)
		if victory_progress_bar != null:
			victory_progress_bar.value = victory_ascent_progress
