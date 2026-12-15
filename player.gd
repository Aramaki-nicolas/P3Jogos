extends CharacterBody3D
@onready var camera = $Camera3D 
@onready var sprite: AnimatedSprite3D = $Sprite
@onready var colisao: CollisionShape3D = $Colisao
var flip_speed : float = 15.0
var face_right : bool = true
var face_up : bool = false
var face_right_toggle: bool = false
var normal_cam_transform : Transform3D
var top_cam_transform : Transform3D
var gravity : float = 2.0
var gravity_top : float = 2.0
const JUMP_VELOCITY := -30.0
var jumping: bool = false
func _ready() -> void:
	print("Filhos: ", get_children())
	sprite.play("idle")
	normal_cam_transform = camera.transform
	sprite.play("idle")
	normal_cam_transform = camera.transform
	
	# posição de cima: 5 unidades acima, olhando pra baixo
	top_cam_transform = Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-90), 0, 0)),
		Vector3(0, 5, -3)
	)
func _physics_process(delta):
	# more than 2 directions
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var speed =5
	
	# 2 directions left/right
	#var input_dir = Input.get_axis("ui_left", "ui_right")
	
	velocity.y -= gravity
	velocity.x = input_dir.x * speed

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
	#print(face_right)
	if not View.top_view:
		velocity.z = input_dir.y * speed
		jumping= false
		if face_right:
			sprite.rotation_degrees.y = move_toward(sprite.rotation_degrees.y, 180.0, flip_speed)
		else:
			sprite.rotation_degrees.y = move_toward(sprite.rotation_degrees.y, 0.0, flip_speed)
	else:
		velocity.y = 0.0
		velocity.z +=gravity_top
		if Input.is_action_just_pressed("jump") and is_on_floor():
			jumping = true
			velocity.z += JUMP_VELOCITY
		sprite.flip_h = face_right
	sprite.play(new_animation + new_suffix)
	
	move_and_slide()
	jumping = View.top_view and not is_on_floor()
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera"):
		#face_right=false
		toggle_camera()


func toggle_camera() -> void:
	View.top_view = not View.top_view
	print("Toggle camera: ", View.top_view)
	if View.top_view:
		set_collision_mask_value(2, true)
		sprite.rotation_degrees.y = 0.0
	else:
		set_collision_mask_value(2, false)
		sprite.flip_h = false
		sprite.rotation_degrees.y = 180.0 if face_right else 0.0
	up_direction = Vector3(0, 0, -1) if View.top_view else Vector3.UP
	var cam_target : Transform3D = top_cam_transform if View.top_view else normal_cam_transform
	var sprite_tilt : float = -90.0 if View.top_view else 0.0
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera, "transform", cam_target, 0.5)
	tween.tween_property(sprite, "rotation_degrees:x", sprite_tilt, 0.5)
	tween.tween_property(colisao, "rotation_degrees:x", sprite_tilt, 0.5)

func _on_collision_shape_3d_child_entered_tree(node: Node) -> void:
	node.jumping=false
