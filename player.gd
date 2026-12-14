extends CharacterBody3D
@onready var camera = $Camera3D 
@onready var sprite = $Sprite
var flip_speed : float = 15.0
var face_right : bool = true
var face_up : bool = false
var face_right_toggle: bool = false
var top_view : bool = false
var normal_cam_transform : Transform3D
var top_cam_transform : Transform3D
var gravity : float = 5.0


func _ready() -> void:
	sprite.play("idle")
	normal_cam_transform = camera.transform
	
	# posição de cima: 10 unidades acima, olhando pra baixo
	top_cam_transform = Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-90), 0, 0)),
		Vector3(0, 10, 0)
	)
func _physics_process(delta):
	# more than 2 directions
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var speed =5
	
	# 2 directions left/right
	#var input_dir = Input.get_axis("ui_left", "ui_right")
	
	velocity.y -= gravity
	velocity.x = input_dir.x * speed
	velocity.z = input_dir.y * speed
	var new_animation : String = "idle"
	var new_suffix : String = ""
	
	if input_dir.x > 0.0:
		face_right = true
	elif input_dir.x < 0.0:
		face_right = false
	
	if abs(input_dir.x) > abs(input_dir.y):
		face_up = false
	else:
		if input_dir.y < 0.0:
			face_up = true
		elif input_dir.y > 0.0:
			face_up = false
	
	if is_on_floor():
		if input_dir != Vector2.ZERO:
			new_animation = "run"
		else:
			new_animation = "idle"
	
	if face_up:
		new_suffix = "_up"
	if not top_view:
		if face_right:
			sprite.rotation_degrees.y = move_toward(sprite.rotation_degrees.y, 180.0, flip_speed)
		else:
			sprite.rotation_degrees.y = move_toward(sprite.rotation_degrees.y, 0.0, flip_speed)
	else:
		if face_right_toggle:
			sprite.rotation_degrees.z = move_toward(sprite.rotation_degrees.z, 180.0, flip_speed)
		else:
			sprite.rotation_degrees.z = move_toward(sprite.rotation_degrees.z, 0.0, flip_speed)
	
	sprite.play(new_animation + new_suffix)
	
	move_and_slide()
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera"):
		face_right=false
		toggle_camera()


func toggle_camera() -> void:
	top_view = not top_view
	
	var cam_target : Transform3D = top_cam_transform if top_view else normal_cam_transform
	var sprite_tilt : float = -90.0 if top_view else 0.0
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "transform", cam_target, 0.5)
	tween.tween_property(sprite, "rotation_degrees:x", sprite_tilt, 0.5)
