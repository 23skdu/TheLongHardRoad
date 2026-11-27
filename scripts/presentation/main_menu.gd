extends Control

## Main menu presentation with bloody skull emblem, flickering Hell flame
## backdrop, New Game ("Ascent To Live Again"), Continue from Save Slot, non-overlapping
## Settings & Accessibility modal, and version/commit SHA display.

const LevelTransition := preload("res://scripts/gameplay/level_transition.gd")
const SaveData := preload("res://scripts/gameplay/save_data.gd")
const BuildInfo := preload("res://scripts/gameplay/build_info.gd")
const ScreenshotCapture := preload("res://scripts/presentation/screenshot_capture.gd")
const SoundBank := preload("res://scripts/audio/sound_bank.gd")

@onready var start_button: Button = $StartButton

var continue_button: Button = null
var settings_button: Button = null
var settings_backdrop: ColorRect = null
var settings_panel: PanelContainer = null
var theme_bar: PanelContainer = null
var prev_theme_button: Button = null
var next_theme_button: Button = null
var theme_label: Label = null
var version_label: Label = null
var music_slider: HSlider = null
var sfx_slider: HSlider = null
var colorblind_check: CheckButton = null
var active_theme_id: String = SoundBank.THEME_ORDER[0]


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	_build_extra_controls()
	_refresh_version_label()
	_refresh_continue_state()
	_init_menu_theme()


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.03, 0.03, 0.97)
	style.border_color = Color(0.75, 0.18, 0.08, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	return style


func _build_extra_controls() -> void:
	if get_node_or_null("ContinueButton") != null:
		continue_button = get_node("ContinueButton") as Button
		settings_button = get_node_or_null("SettingsButton") as Button
		settings_backdrop = get_node_or_null("SettingsBackdrop") as ColorRect
		settings_panel = get_node_or_null("MenuSettingsPanel") as PanelContainer
		theme_bar = get_node_or_null("ThemeBar") as PanelContainer
		return

	var title_lbl := get_node_or_null("Title") as Label
	if title_lbl != null:
		title_lbl.add_theme_font_size_override("font_size", 32)

	continue_button = Button.new()
	continue_button.name = "ContinueButton"
	continue_button.text = "Continue"
	continue_button.set_anchors_preset(Control.PRESET_CENTER)
	continue_button.offset_left = -120.0
	continue_button.offset_top = 68.0
	continue_button.offset_right = 120.0
	continue_button.offset_bottom = 116.0
	continue_button.pressed.connect(_on_continue_pressed)
	add_child(continue_button)

	settings_button = Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = "Settings"
	settings_button.set_anchors_preset(Control.PRESET_CENTER)
	settings_button.offset_left = -120.0
	settings_button.offset_top = 132.0
	settings_button.offset_right = 120.0
	settings_button.offset_bottom = 180.0
	settings_button.pressed.connect(_on_settings_pressed)
	add_child(settings_button)

	# Bottom-left theme song switcher bar (opposite bottom-right VersionLabel).
	theme_bar = PanelContainer.new()
	theme_bar.name = "ThemeBar"
	theme_bar.anchor_left = 0.0
	theme_bar.anchor_right = 0.0
	theme_bar.anchor_top = 1.0
	theme_bar.anchor_bottom = 1.0
	theme_bar.offset_left = 20.0
	theme_bar.offset_top = -62.0
	theme_bar.offset_right = 520.0
	theme_bar.offset_bottom = -12.0
	var bar_style := _make_panel_style()
	bar_style.content_margin_left = 10.0
	bar_style.content_margin_right = 10.0
	bar_style.content_margin_top = 6.0
	bar_style.content_margin_bottom = 6.0
	theme_bar.add_theme_stylebox_override("panel", bar_style)
	add_child(theme_bar)

	var theme_row := HBoxContainer.new()
	theme_row.name = "ThemeRow"
	theme_row.add_theme_constant_override("separation", 10)
	theme_bar.add_child(theme_row)

	prev_theme_button = Button.new()
	prev_theme_button.name = "PrevThemeButton"
	prev_theme_button.text = "<"
	prev_theme_button.custom_minimum_size = Vector2(36.0, 32.0)
	prev_theme_button.pressed.connect(_on_prev_theme_pressed)
	theme_row.add_child(prev_theme_button)

	theme_label = Label.new()
	theme_label.name = "ThemeLabel"
	theme_label.text = "Theme (1/8): Embers of the Nameless"
	theme_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theme_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	theme_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	theme_row.add_child(theme_label)

	next_theme_button = Button.new()
	next_theme_button.name = "NextThemeButton"
	next_theme_button.text = ">"
	next_theme_button.custom_minimum_size = Vector2(36.0, 32.0)
	next_theme_button.pressed.connect(_on_next_theme_pressed)
	theme_row.add_child(next_theme_button)

	settings_backdrop = ColorRect.new()
	settings_backdrop.name = "SettingsBackdrop"
	settings_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_backdrop.color = Color(0.03, 0.01, 0.01, 0.80)
	settings_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_backdrop.visible = false
	add_child(settings_backdrop)

	settings_panel = PanelContainer.new()
	settings_panel.name = "MenuSettingsPanel"
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.offset_left = -260.0
	settings_panel.offset_top = -190.0
	settings_panel.offset_right = 260.0
	settings_panel.offset_bottom = 190.0
	settings_panel.add_theme_stylebox_override("panel", _make_panel_style())
	settings_panel.visible = false
	add_child(settings_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	settings_panel.add_child(box)

	var hdr := Label.new()
	hdr.text = "Audio & Accessibility"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 22)
	box.add_child(hdr)

	var m_lbl := Label.new()
	m_lbl.text = "Music Volume"
	box.add_child(m_lbl)
	music_slider = HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 1.5
	music_slider.step = 0.05
	music_slider.value = 1.0
	music_slider.value_changed.connect(_on_music_changed)
	box.add_child(music_slider)

	var s_lbl := Label.new()
	s_lbl.text = "SFX Volume"
	box.add_child(s_lbl)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.5
	sfx_slider.step = 0.05
	sfx_slider.value = 1.0
	sfx_slider.value_changed.connect(_on_sfx_changed)
	box.add_child(sfx_slider)

	colorblind_check = CheckButton.new()
	colorblind_check.text = "Colorblind Palette"
	colorblind_check.toggled.connect(_on_colorblind_changed)
	box.add_child(colorblind_check)

	var close_btn := Button.new()
	close_btn.text = "Back to Menu"
	close_btn.custom_minimum_size = Vector2(0, 42)
	close_btn.pressed.connect(_on_settings_pressed)
	box.add_child(close_btn)


func _set_primary_menu_visible(show_primary: bool) -> void:
	for node_name in ["SkullEmblem", "Title", "StartButton", "ContinueButton", "SettingsButton", "ThemeBar"]:
		var n := get_node_or_null(node_name) as CanvasItem
		if n != null:
			n.visible = show_primary


func _init_menu_theme() -> void:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm != null and "settings_store" in gm and gm.settings_store != null:
			var saved := str(gm.settings_store.get_setting("theme_song", SoundBank.THEME_ORDER[0]))
			if saved in SoundBank.THEME_ORDER:
				active_theme_id = saved
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if am != null and am.has_method("play_theme"):
			am.play_theme(active_theme_id)
	_refresh_theme_label()


func _refresh_theme_label() -> void:
	if theme_label == null:
		return
	var idx := SoundBank.THEME_ORDER.find(active_theme_id)
	if idx < 0:
		idx = 0
		active_theme_id = SoundBank.THEME_ORDER[0]
	theme_label.text = "Theme (%d/%d): %s" % [
		idx + 1,
		SoundBank.THEME_ORDER.size(),
		SoundBank.get_theme_title(active_theme_id),
	]


func switch_theme_song(step: int) -> String:
	var order := SoundBank.available_theme_ids()
	var idx := order.find(active_theme_id)
	if idx < 0:
		idx = 0
	active_theme_id = order[posmod(idx + step, order.size())]
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm != null and "settings_store" in gm and gm.settings_store != null:
			gm.settings_store.set_setting("theme_song", active_theme_id)
	if has_node("/root/AudioManager"):
		var am = get_node("/root/AudioManager")
		if am != null and am.has_method("play_theme"):
			am.play_theme(active_theme_id)
			am.play_named_sfx("ui_click")
	_refresh_theme_label()
	return active_theme_id


func _on_prev_theme_pressed() -> void:
	switch_theme_song(-1)


func _on_next_theme_pressed() -> void:
	switch_theme_song(1)


func _refresh_version_label() -> void:
	version_label = get_node_or_null("VersionLabel") as Label
	if version_label == null:
		version_label = Label.new()
		version_label.name = "VersionLabel"
		version_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		version_label.offset_left = -360.0
		version_label.offset_top = -44.0
		version_label.offset_right = -20.0
		version_label.offset_bottom = -12.0
		version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(version_label)
	version_label.text = BuildInfo.formatted_label()


func _refresh_continue_state() -> void:
	if continue_button == null:
		return
	var has_save := SaveData.slot_exists(0) or SaveData.slot_exists(1)
	continue_button.disabled = not has_save


func _on_start_pressed() -> void:
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").reset()
	SceneManager.go_to("res://scenes/level_1.tscn")


func _on_continue_pressed() -> void:
	var slot := 1 if SaveData.slot_exists(1) else 0
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		if gm.load_from_slot(slot):
			var target := LevelTransition.scene_path(gm.current_set, gm.current_level)
			if target != "":
				SceneManager.go_to(target)
				return
	SceneManager.go_to("res://scenes/level_1.tscn")


func _on_settings_pressed() -> void:
	if settings_panel == null:
		return
	var opening := not settings_panel.visible
	settings_panel.visible = opening
	if settings_backdrop != null:
		settings_backdrop.visible = opening
	_set_primary_menu_visible(not opening)


func _on_music_changed(val: float) -> void:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		gm.settings_store.set_setting("music_volume", val)
		if has_node("/root/AudioManager"):
			gm.settings_store.apply_to(get_node("/root/AudioManager"))


func _on_sfx_changed(val: float) -> void:
	if has_node("/root/GameManager"):
		var gm = get_node("/root/GameManager")
		gm.settings_store.set_setting("sfx_volume", val)
		if has_node("/root/AudioManager"):
			gm.settings_store.apply_to(get_node("/root/AudioManager"))


func _on_colorblind_changed(enabled: bool) -> void:
	if has_node("/root/GameManager"):
		get_node("/root/GameManager").settings_store.set_setting("colorblind", enabled)


func capture_menu_screenshot(dir_path: String = ScreenshotCapture.DEFAULT_DIR) -> Dictionary:
	return ScreenshotCapture.capture_viewport(get_viewport(), dir_path, "main_menu")


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("screenshot") and event.is_action_pressed("screenshot"):
		capture_menu_screenshot()
