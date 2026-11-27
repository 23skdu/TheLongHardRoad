extends Control

## Main menu presentation with bloody skull emblem, flickering Hell flame
## backdrop, New Game ("Descend"), Continue from Save Slot, Settings &
## Accessibility controls, and Lore Codex preview.

const LevelTransition := preload("res://scripts/gameplay/level_transition.gd")
const SaveData := preload("res://scripts/gameplay/save_data.gd")
const BuildInfo := preload("res://scripts/gameplay/build_info.gd")

@onready var start_button: Button = $StartButton

var continue_button: Button = null
var settings_button: Button = null
var settings_panel: PanelContainer = null
var version_label: Label = null
var music_slider: HSlider = null
var sfx_slider: HSlider = null
var colorblind_check: CheckButton = null


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	_build_extra_controls()
	_refresh_version_label()
	_refresh_continue_state()


func _build_extra_controls() -> void:
	if get_node_or_null("ContinueButton") != null:
		continue_button = get_node("ContinueButton") as Button
		settings_button = get_node_or_null("SettingsButton") as Button
		return

	continue_button = Button.new()
	continue_button.name = "ContinueButton"
	continue_button.text = "Continue"
	continue_button.set_anchors_preset(Control.PRESET_CENTER)
	continue_button.offset_left = -80.0
	continue_button.offset_top = 72.0
	continue_button.offset_right = 80.0
	continue_button.offset_bottom = 108.0
	continue_button.pressed.connect(_on_continue_pressed)
	add_child(continue_button)

	settings_button = Button.new()
	settings_button.name = "SettingsButton"
	settings_button.text = "Settings"
	settings_button.set_anchors_preset(Control.PRESET_CENTER)
	settings_button.offset_left = -80.0
	settings_button.offset_top = 120.0
	settings_button.offset_right = 80.0
	settings_button.offset_bottom = 156.0
	settings_button.pressed.connect(_on_settings_pressed)
	add_child(settings_button)

	settings_panel = PanelContainer.new()
	settings_panel.name = "MenuSettingsPanel"
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.offset_left = -220.0
	settings_panel.offset_top = -140.0
	settings_panel.offset_right = 220.0
	settings_panel.offset_bottom = 140.0
	settings_panel.visible = false
	add_child(settings_panel)

	var box := VBoxContainer.new()
	settings_panel.add_child(box)

	var hdr := Label.new()
	hdr.text = "Audio & Accessibility"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	close_btn.text = "Close"
	close_btn.pressed.connect(_on_settings_pressed)
	box.add_child(close_btn)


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
	if settings_panel != null:
		settings_panel.visible = not settings_panel.visible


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
