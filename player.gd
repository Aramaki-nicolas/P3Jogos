extends CharacterBody3D
const BoxType = preload("res://box_drag.gd")
var carried_box: BoxType
@onready var camera = $Camera3D 
@onready var sprite: AnimatedSprite3D = $Sprite
@onready var spriteRastro: AnimatedSprite3D = $Rastro
@onready var colisao: CollisionShape3D = $Colisao
var flip_speed : float = 15.0
var face_right : bool = true
var face_up : bool = false
var face_right_toggle: bool = false
var normal_cam_transform : Transform3D
var top_cam_transform : Transform3D
var camera_floor_z := 0.0
var camera_pose: Transform3D
var camera_transition: Tween
const JUMP_VELOCITY := -15.0
@export_range(0.0, 0.3, 0.01) var coyote_time := 0.10
var coyote_remaining := 0.0
var jumping: bool = false
@export var sun: DirectionalLight3D
@export var world_env: WorldEnvironment
const SUN_DAY_X: float = -10   # seu valor de dia
const SUN_NIGHT_X: float =-60  # seu valor de noite
const DAY_NIGHT_TIME: float = 1.5
var has_key: bool = false
var sun_tween: Tween
var saveX2D : float=INF
var saveY2D: float=INF
var saveZ2D : float=INF
var saveX3D : float=INF
var saveY3D: float=INF
var saveZ3D : float=INF
var firstTopview : bool = false
signal keys_changed(count: int)

var keys_collected: int = 0
var key_nodes: Array[Node3D] = []
var camera_transitioning: bool = false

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
	spriteRastro.top_level = true
	spriteRastro.visible = false
	const HUD_PATH := "res://direction_hud.gd"
	if ResourceLoader.exists(HUD_PATH):
		$HUD/Directions.set_script(load(HUD_PATH))
		$HUD/Directions.set_process(true)
	platform_on_leave = PLATFORM_ON_LEAVE_ADD_UPWARD_VELOCITY
	print("Filhos: ", get_children())
	sprite.play("idle")
	normal_cam_transform = camera.transform
	camera_pose = normal_cam_transform
	
	# posição de cima: 5 unidades acima, olhando pra baixo
	top_cam_transform = Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-90), 0, 0)),
		Vector3(0, 5, -3)
	)
	if sun == null:
		sun = get_tree().root.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
func _physics_process(delta):
	# more than 2 directions
	var input_dir = Input.get_vector("left", "right", "up", "down")
	var speed =5
	if carried_box and Input.is_action_pressed("dash"):
		speed = 0
	if can_dash and not carried_box and (View.top_view or not Input.is_action_just_pressed("interact")):
		_dash_logic(input_dir)

	var dashing := dash_remaining > 0.0
	if dashing:
		input_dir = dash_direction
		velocity = Vector3(dash_direction.x, 0.0, dash_direction.y) * DASH_SPEED
	else:
		velocity.x = input_dir.x * speed
		if View.top_view:
			velocity.y = 0.0
			var on_floor_now := _has_jump_support()
			if Input.is_action_just_pressed("jump") and (on_floor_now or coyote_remaining > 0.0):
				velocity.z = JUMP_VELOCITY + View.gravity_step().z
				coyote_remaining = 0.0
			elif not on_floor_now and coyote_remaining > 0.0:
				# Mantém a altura por alguns instantes ao sair da borda.
				velocity.z = 0.0
				coyote_remaining = move_toward(coyote_remaining, 0.0, delta)
				if is_zero_approx(coyote_remaining):
					coyote_remaining = 0.0
			else:
				velocity += View.gravity_step()
		else:	
			velocity += View.gravity_step()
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
	if carried_box:
		carried_box.carry(self, input_dir, delta)
		if not carried_box.held:
			carried_box = null
	elif not View.top_view and not dashing:
		_check_pickup()
	var supported := _has_jump_support()
	if View.top_view:
		if supported:
			camera_floor_z = lerpf(camera_floor_z, global_position.z, 1.0 - exp(-8.0 * delta))
		elif global_position.z > camera_floor_z:
			camera_floor_z = global_position.z
		_apply_camera_pose(camera_pose)
	if View.top_view and supported:
		coyote_remaining = coyote_time
	if dash_remaining <= 0.0:
		if dashing:
			velocity = Vector3.ZERO
		if supported and not can_dash:
			can_dash = true
	jumping = View.top_view and not supported


func _check_pickup() -> void:
	var nearest: BoxType
	var distance := BoxType.PICKUP_RANGE
	for box: BoxType in get_tree().get_nodes_in_group("carry_boxes"):
		box.prompt.visible = false
		var gap := global_position.distance_to(box.global_position)
		if not box.flying and gap < distance:
			nearest = box
			distance = gap
	if nearest:
		nearest.prompt.visible = true
		if Input.is_action_just_pressed("interact"):
			carried_box = nearest
			carried_box.pickup(self, face_right)


func _has_jump_support() -> bool:
	# A caixa pode manter contato por um quadro mesmo após o início do salto.
	return is_on_floor() and velocity.dot(up_direction) <= 0.0 and up_direction.dot(get_floor_normal()) > 0.0


func _dash_logic(direction: Vector2) -> void:
	if View.top_view:
		for action in DIAGONAL_DASHES:
			if Input.is_action_just_pressed(action):
				_start_dash(DIAGONAL_DASHES[action])
				return
	if Input.is_action_just_pressed("dash"):
		_start_dash(direction)


func _start_dash(direction: Vector2) -> void:
	coyote_remaining = 0.0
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
		var was_top: bool = View.top_view
		var old_xform: Transform3D = sprite.global_transform
		var old_flip: bool = sprite.flip_h
		toggle_camera()
		if View.top_view != was_top:
			if firstTopview ==false:
				firstTopview= true
			_leave_ghost(old_xform, old_flip)
		if not View.top_view:
			saveX3D=position.x
			saveY3D=position.y
			saveZ3D=position.z
			if saveX2D!=INF:
				position.x=saveX2D
				position.y=saveY2D
				position.z=saveZ2D
		else:
			saveX2D=position.x
			saveY2D=position.y
			saveZ2D=position.z
			if saveX3D!=INF:
				position.x=saveX3D
				position.y=saveY3D
				position.z=saveZ3D
	if event.is_action_pressed("restart"):
		restart_level()



func _apply_camera_pose(pose: Transform3D) -> void:
	camera_pose = pose
	camera.transform = pose
	if View.top_view:
		camera.global_position.z = camera_floor_z + pose.origin.z


func toggle_camera() -> void:
	
	if camera_transitioning:
		return
	camera_transitioning = true
	if carried_box:
		return
	for box: BoxType in get_tree().get_nodes_in_group("carry_boxes"):
		box.prompt.visible = false
	coyote_remaining = 0.0
	dash_remaining = 0.0
	if not View.top_view:
		velocity.z = 0.0
	View.top_view = not View.top_view
	set_collision_mask_value(4, View.top_view)
	print("Toggle camera: ", View.top_view)
	if View.top_view:
		camera_floor_z = global_position.z
		set_collision_mask_value(2, true)
		sprite.rotation_degrees.y = 0.0
	else:
		set_collision_mask_value(2, false)
		sprite.flip_h = false
		sprite.rotation_degrees.y = 180.0 if face_right else 0.0
	up_direction = Vector3(0, 0, -1) if View.top_view else Vector3.UP
	var cam_target : Transform3D = top_cam_transform if View.top_view else normal_cam_transform
	var sprite_tilt : float = -90.0 if View.top_view else 0.0
	# A colisão acompanha a gravidade imediatamente, mesmo durante a animação.
	colisao.rotation_degrees.x = sprite_tilt
	
	if camera_transition:
		camera_transition.kill()
	camera_transition = create_tween()
	var tween := camera_transition
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_apply_camera_pose, camera.transform, cam_target, 0.5)
	tween.tween_property(sprite, "rotation_degrees:x", sprite_tilt, 0.5)
	tween.finished.connect(func():
		if camera_transition == tween:
			camera_transitioning = false
	)
	for k: Node in get_tree().get_nodes_in_group("keys"):
		k._apply_view(true)
	set_night(not View.top_view)
func _on_collision_shape_3d_child_entered_tree(node: Node) -> void:
	node.jumping=false

func set_night(night: bool) -> void:
	print("set_night: ", night)
	if sun == null:
		push_error("Sun não está atribuído!")
		return
	if sun_tween and sun_tween.is_valid():
		sun_tween.kill()
	var target: float = SUN_NIGHT_X if night else SUN_DAY_X
	sun_tween = create_tween()
	sun_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sun_tween.tween_property(sun, "rotation_degrees:x", target, DAY_NIGHT_TIME)
func restart_level() -> void:
	View.top_view = false   # volta ao estado inicial (visão normal)
	get_tree().reload_current_scene()

func set_opacity(alpha: float) -> void:
	spriteRastro.modulate.a = clamp(alpha, 0.0, 0.4) 
func _leave_ghost(xform: Transform3D, flip: bool) -> void:
	spriteRastro.sprite_frames = sprite.sprite_frames
	spriteRastro.animation = sprite.animation
	spriteRastro.frame = sprite.frame
	spriteRastro.stop()
	spriteRastro.flip_h = flip
	spriteRastro.global_transform = xform
	spriteRastro.visible = true
	set_opacity(0.4)
func add_key() -> void:
	keys_collected += 1
	has_key = keys_collected > 0
	keys_changed.emit(keys_collected)

func use_key() -> bool:
	if keys_collected <= 0:
		return false
	keys_collected -= 1
	has_key = keys_collected > 0
	keys_changed.emit(keys_collected)
	return true
