extends GutTest

## Fuzz: repeated menu instantiation must stay structurally identical and
## keep its start button wired to the menu handler.


func after_each() -> void:
	if has_node("/root/AudioManager"):
		get_node("/root/AudioManager").stop_all()


func test_fuzz_menu_instantiation_is_stable() -> void:
	var scene = load("res://scenes/main_menu.tscn")
	var script = load("res://scripts/presentation/main_menu.gd")
	for i in range(50):
		var menu = scene.instantiate()
		# The scene root name is only guaranteed before it joins the tree
		# (sibling collisions make Godot pick a unique name).
		assert_eq(String(menu.name), "MainMenu")
		add_child_autofree(menu)
		assert_eq(menu.get_script(), script)
		var btn = menu.get_node_or_null("StartButton")
		assert_not_null(btn)
		assert_eq(btn.text, "Ascent To Live Again")
		assert_true(btn.pressed.is_connected(menu._on_start_pressed))
		var bg = menu.get_node_or_null("Background")
		assert_not_null(bg)


func test_fuzz_toggle_menu_visibility() -> void:
	var scene = load("res://scenes/main_menu.tscn")
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(50):
		var menu = scene.instantiate()
		add_child_autofree(menu)
		menu.visible = rng.randi() % 2 == 0
		menu.visible = not menu.visible
		assert_true(menu.is_inside_tree())
		assert_true(menu.get_node("StartButton").is_inside_tree())
