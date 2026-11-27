extends GutTest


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
	menu._on_settings_pressed()
	assert_false(menu.settings_panel.visible)
	assert_false(menu.settings_backdrop.visible)
	assert_true(btn.visible)
	menu._set_primary_menu_visible(true)
	var shot_res: Dictionary = menu.capture_menu_screenshot("user://test_mm_shots")
	assert_true(shot_res.has("ok"))
