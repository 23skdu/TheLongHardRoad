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