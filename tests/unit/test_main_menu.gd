extends GutTest

func test_main_menu_loads() -> void:
	var scene = load("res://scenes/main_menu.tscn")
	assert_not_null(scene)

func test_main_menu_script_loads() -> void:
	var script = load("res://scripts/presentation/main_menu.gd")
	assert_not_null(script)


func test_start_button_is_wired_to_the_menu_handler() -> void:
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(menu)
	var script = load("res://scripts/presentation/main_menu.gd")
	assert_eq(menu.get_script(), script)
	var btn = menu.get_node("StartButton")
	assert_true(btn.pressed.is_connected(menu._on_start_pressed))
	assert_has_method(menu, "_on_start_pressed")