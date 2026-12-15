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
var gravity_top : float = 1.0
const JUMP_VELOCITY := -20.0
var jumping: bool = false

const DASH_SPEED := 15.0
const DIAGONAL_DASHES := {
	&"dash_up_left": Vector2(-1, -1),
	&"dash_up_right": Vector2(1, -1),
	&"dash_down_left": Vector2(-1, 1),
	&"dash_down_right": Vector2(1, 1),
}
const DASH_DURATION := 0.2
const TRAIL_INTERVAL := 0.03
var dash_direction := Vector2.ZERO
var dash_remaining := 0.0
var can_dash := true
var trail_timer := 0.0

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
	if can_dash:
		_dash_logic(input_dir)

	var dashing := dash_remaining > 0.0
	if dashing:
		input_dir = dash_direction
		velocity = Vector3(dash_direction.x, 0.0, dash_direction.y) * DASH_SPEED
	else:
		velocity.x = input_dir.x * speed
		if View.top_view:
			velocity.y = 0.0
			velocity.z += gravity_top
			if Input.is_action_just_pressed("jump") and is_on_floor():
				velocity.z += JUMP_VELOCITY
		else:
			velocity.y -= gravity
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
	#print(face_right)
	if not View.top_view:
		if face_right:
			sprite.rotation_degrees.y = move_toward(sprite.rotation_degrees.y, 180.0, flip_speed)
		else:
			sprite.rotation_degrees.y = move_toward(sprite.rotation_degrees.y, 0.0, flip_speed)
	else:
		sprite.flip_h = face_right
	sprite.play(new_animation + new_suffix)
	if dashing:
		if trail_timer <= 0.0:
			gerar_rastro()
			trail_timer += TRAIL_INTERVAL
		trail_timer -= delta
		dash_remaining -= delta
		if dash_remaining < 0.00001:
			dash_remaining = 0.0
	
	move_and_slide()
	if dash_remaining <= 0.0:
		if dashing:
			velocity = Vector3.ZERO
		if is_on_floor() and not can_dash:
			can_dash = true
	jumping = View.top_view and not is_on_floor()


func _dash_logic(direction: Vector2) -> void:
	if View.top_view:
		for action in DIAGONAL_DASHES:
			if Input.is_action_just_pressed(action):
				_start_dash(DIAGONAL_DASHES[action])
				return
	if Input.is_action_just_pressed("dash"):
		_start_dash(direction)


func _start_dash(direction: Vector2) -> void:
	dash_direction = direction
	if dash_direction.is_zero_approx():
		dash_direction = Vector2.RIGHT if face_right else Vector2.LEFT
	dash_direction = dash_direction.normalized()
	dash_remaining = DASH_DURATION
	can_dash = false
	trail_timer = 0.0


func gerar_rastro() -> void:
	var rastro := Sprite3D.new()
	rastro.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	rastro.pixel_size = sprite.pixel_size
	rastro.flip_h = sprite.flip_h
	rastro.modulate = Color(0.2, 0.8, 1.0, 0.7)
	rastro.render_priority = sprite.render_priority - 1
	get_parent().add_child(rastro)
	rastro.global_transform = sprite.global_transform
	var tween := rastro.create_tween()
	tween.tween_property(rastro, "modulate:a", 0.0, 0.25)
	tween.tween_callback(rastro.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera"):
		#face_right=false
		toggle_camera()


func toggle_camera() -> void:
	dash_remaining = 0.0
	if not View.top_view:
		velocity.z = 0.0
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
