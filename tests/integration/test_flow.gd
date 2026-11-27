extends GutTest

## Smoke tests that the shipped scenes load, wire up, and stay connected.


func test_main_menu_scene_loads_with_start_button() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(menu)
	assert_eq(String(menu.name), "MainMenu")
	var btn = menu.get_node_or_null("StartButton")
	assert_not_null(btn)
	assert_eq(btn.text, "Descend")


func test_main_menu_start_button_is_connected() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(menu)
	var btn = menu.get_node("StartButton")
	assert_true(btn.pressed.is_connected(menu._on_start_pressed))


func test_level_1_scene_loads() -> void:
	var level = load("res://scenes/level_1.tscn").instantiate()
	add_child_autofree(level)
	assert_true(level is Node3D)
	assert_gt(level.get_child_count(), 0)
