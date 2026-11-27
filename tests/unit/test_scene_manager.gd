extends GutTest

var sm: Node


func before_each() -> void:
	sm = load("res://scripts/autoload/scene_manager.gd").new()
	add_child_autofree(sm)


func test_go_to_empty_safe() -> void:
	var scene_tree := sm.get_tree()
	var before := scene_tree.current_scene
	sm.go_to("")
	# An empty path must be ignored, not attempted as a scene load.
	assert_eq(scene_tree.current_scene, before)


func test_scene_path_allowlist_rejects_traversal_and_non_scene_paths() -> void:
	var script = load("res://scripts/autoload/scene_manager.gd")
	assert_true(script.is_allowed_scene_path("res://scenes/main_menu.tscn"))
	assert_true(script.is_allowed_scene_path("res://scenes/set3_level6.tscn"))
	assert_false(script.is_allowed_scene_path(""))
	assert_false(script.is_allowed_scene_path("user://evil.tscn"))
	assert_false(script.is_allowed_scene_path("res://scenes/../project.godot"))
	assert_false(script.is_allowed_scene_path("res://scripts/autoload/game_manager.gd"))
	assert_false(script.is_allowed_scene_path("/etc/passwd"))

	var before := sm.get_tree().current_scene
	sm.go_to("res://scenes/../../etc/passwd.tscn")
	assert_eq(sm.get_tree().current_scene, before)
	assert_push_error_count(1, "Unsafe scene path must be rejected")
	for error in get_errors():
		error.handled = true