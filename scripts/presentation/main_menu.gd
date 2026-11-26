extends Control

@onready var start_button: Button = $StartButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)


func _on_start_pressed() -> void:
	# Entry point into the first level of the first set.
	SceneManager.go_to("res://scenes/level_1.tscn")