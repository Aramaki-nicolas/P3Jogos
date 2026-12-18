
extends Control

@export_file("*.tscn") var first_level: String = "res://node_3d.tscn"

func _ready() -> void:
	View.top_view = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Button.pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
	get_tree().change_scene_to_file(first_level)
func _on_texture_button_pressed() -> void:
	pass # Replace with function body.
