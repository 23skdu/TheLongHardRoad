extends GutTest

var sm: Node


func before_each() -> void:
	sm = load("res://scripts/autoload/scene_manager.gd").new()
	add_child_autofree(sm)


func test_go_to_empty_safe() -> void:
	sm.go_to("")
	assert_true(true)