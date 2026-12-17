extends StaticBody3D

@export_file("*.tscn") var next_level: String = "fase_2"
@export var consume_key: bool = true

@onready var trigger: Area3D = $Area3D

var changing: bool = false

func _ready() -> void:
	trigger.body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if changing or not body.is_in_group("player"):
		return
	if not body.has_key:
		return
	if next_level == "":
		push_error("Defina next_level na porta!")
		return
	changing = true
	if consume_key:
		body.use_key()
	View.top_view = false
	get_tree().change_scene_to_file.call_deferred(next_level)
