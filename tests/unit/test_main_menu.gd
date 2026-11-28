extends GutTest


func after_each() -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").stop_all()


func test_main_menu_loads() -> void:
	var scene = load("res://scenes/main_menu.tscn")
	assert_not_null(scene)


func test_main_menu_script_loads() -> void:
	var script = load("res://scripts/presentation/main_menu.gd")
	assert_not_null(script)


func test_start_button_and_extra_controls_are_wired() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(menu)
	var script = load("res://scripts/presentation/main_menu.gd")
	assert_eq(menu.get_script(), script)
	var btn = menu.get_node("StartButton")
	assert_true(btn.pressed.is_connected(menu._on_start_pressed))
	assert_has_method(menu, "_on_start_pressed")
	assert_has_method(menu, "_on_continue_pressed")
	assert_not_null(menu.get_node_or_null("SkullEmblem"))
	assert_not_null(menu.left_column)
	assert_not_null(menu.right_column)
	assert_not_null(menu.left_column.texture)
	assert_true(menu.right_column.flip_h)
	# Roman marble columns flank menu buttons cleanly with zero overlap.
	assert_lt(menu.left_column.offset_right, btn.offset_left)
	assert_gt(menu.right_column.offset_left, btn.offset_right)
	assert_not_null(script.build_roman_column_texture(64, 192))
	menu._build_marble_columns()
	assert_not_null(menu.continue_button)
	assert_not_null(menu.settings_panel)
	assert_not_null(menu.version_label)
	assert_true(menu.version_label.text.begins_with("v"))
	assert_true(menu.version_label.text.contains("("))
	assert_true(menu.version_label.text.ends_with(")"))

	# Exercise settings toggle and verify primary buttons hide to prevent overlap.
	menu._build_extra_controls()
	menu._refresh_version_label()
	menu._refresh_continue_state()
	assert_not_null(menu._make_panel_style())
	assert_false(menu.settings_panel.visible)
	assert_true(btn.visible)
	assert_lt(btn.offset_bottom, menu.continue_button.offset_top)
	assert_lt(menu.continue_button.offset_bottom, menu.settings_button.offset_top)
	menu._on_settings_pressed()
	assert_true(menu.settings_panel.visible)
	assert_true(menu.settings_backdrop.visible)
	assert_false(btn.visible)
	assert_false(menu.continue_button.visible)
	assert_false(menu.settings_button.visible)
	menu._on_music_changed(0.8)
	menu._on_sfx_changed(0.7)
	menu._on_colorblind_changed(true)
	menu._on_colorblind_changed(false)
	assert_not_null(menu.fullscreen_check)
	menu._on_fullscreen_changed(true)
	assert_true(menu.fullscreen_check.button_pressed)
	menu._on_fullscreen_changed(false)
	assert_false(menu.fullscreen_check.button_pressed)
	menu._on_settings_pressed()
	assert_false(menu.settings_panel.visible)
	assert_false(menu.settings_backdrop.visible)
	assert_true(btn.visible)
	menu._set_primary_menu_visible(true)
	assert_not_null(menu.theme_bar)
	assert_not_null(menu.prev_theme_button)
	assert_not_null(menu.next_theme_button)
	assert_not_null(menu.theme_label)
	var first_theme: String = menu.active_theme_id
	menu._init_menu_theme()
	menu._refresh_theme_label()
	assert_true(menu.theme_label.text.contains("1/8"))
	var second_theme: String = menu.switch_theme_song(1)
	assert_ne(second_theme, first_theme)
	assert_true(menu.theme_label.text.contains("2/8"))
	menu._on_next_theme_pressed()
	assert_true(menu.theme_label.text.contains("3/8"))
	menu._on_prev_theme_pressed()
	assert_true(menu.theme_label.text.contains("2/8"))
	var shot_res: Dictionary = menu.capture_menu_screenshot("user://test_mm_shots")
	assert_true(shot_res.has("ok"))
