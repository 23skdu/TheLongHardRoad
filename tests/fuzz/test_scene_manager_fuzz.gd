extends GutTest

## Fuzz: scene routing must never change scene on an unusable path.


func test_fuzz_blank_paths_are_ignored() -> void:
	var sm: Node = load("res://scripts/autoload/scene_manager.gd").new()
	add_child_autofree(sm)
	var scene_tree := sm.get_tree()
	var before := scene_tree.current_scene
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in range(200):
		var junk := ""
		for j in range(rng.randi() % 8):
			junk += " "
		sm.go_to(junk)
		assert_eq(scene_tree.current_scene, before)


func test_missing_scene_does_not_change_scene() -> void:
	# One deliberately missing path: SceneManager must report the failure with
	# push_error and leave the current scene untouched.
	var sm: Node = load("res://scripts/autoload/scene_manager.gd").new()
	add_child_autofree(sm)
	var scene_tree := sm.get_tree()
	var before := scene_tree.current_scene
	sm.go_to("res://scenes/definitely_missing_level.tscn")
	assert_eq(scene_tree.current_scene, before)
	assert_push_error_count(1, "SceneManager must report the failed scene load")
	# The resource loader also logs engine errors for the missing file; those
	# are the same intentional failure, so mark them handled.
	for error in get_errors():
		error.handled = true
