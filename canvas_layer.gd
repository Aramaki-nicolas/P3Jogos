extends CanvasLayer

func _ready() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_start_pressed() -> void:
	# Libera o jogo e some com o menu de início
	get_tree().paused = false
	visible = false
	

func _on_sair_pressed() -> void:
	get_tree().quit()
