extends GutTest

func test_main_menu_loads() -> void:
	var scene = load("res://scenes/main_menu.tscn")
	assert_not_null(scene)

func test_main_menu_script_loads() -> void:
	var script = load("res://scripts/presentation/main_menu.gd")
	assert_not_null(script)