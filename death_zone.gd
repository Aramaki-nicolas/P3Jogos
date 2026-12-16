extends Area3D

const ResettableBox = preload("res://resettable_box.gd")


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_restart_scene.call_deferred()
	elif body is ResettableBox:
		body.reset_to_start.call_deferred()


func _restart_scene() -> void:
	if not is_inside_tree():
		return
	var error := get_tree().reload_current_scene()
	if error == OK:
		# O autoload continua vivo durante a troca de cena.
		View.top_view = false
	else:
		push_error("Falha ao reiniciar a cena: " + error_string(error))
