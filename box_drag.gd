class_name CarryBox
extends "res://resettable_box.gd"

const GRAVITY := 28.0
const CHARGE_TIME := 0.85
const HOLD_OFFSET := Vector3(0, 1.04, 0)
const PICKUP_RANGE := 1.65
const DOT_COUNT := 12
@onready var platform_y := global_position.y

@onready var prompt: Label3D = $Prompt
var carrier: CharacterBody3D
var held := false
var flying := false
var charge := 0.0
var aim := Vector3.RIGHT
var flight := Vector3.ZERO
var dots: Array[MeshInstance3D] = []
var paused := false
var flight_height := 0.0


func _ready() -> void:
	add_to_group("carry_boxes")
	# O corpo congelado é movido por varreduras de colisão, sem gravidade global.
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.034
	dot_mesh.height = 0.068
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#d7ff8e")
	dot_mesh.material = material
	for i in DOT_COUNT:
		var dot := MeshInstance3D.new()
		dot.mesh = dot_mesh
		dot.visible = false
		add_child(dot)
		dots.append(dot)


func reset_to_start() -> void:
	if is_instance_valid(carrier) and not paused:
		remove_collision_exception_with(carrier)
	carrier = null
	flying = false
	paused = false
	flight = Vector3.ZERO
	flight_height = 0.0
	super.reset_to_start()


func pickup(player: CharacterBody3D, right: bool) -> void:
	held = true
	aim = Vector3.RIGHT if right else Vector3.LEFT
	carrier = player
	$CollisionShape3D.disabled = true
	global_position = player.global_position + HOLD_OFFSET
	prompt.position.y = -1.65
	prompt.text = "[E] Soltar    [X] Arremessar"


func carry(player: CharacterBody3D, direction: Vector2, delta: float) -> void:
	global_position = player.global_position + HOLD_OFFSET
	if direction != Vector2.ZERO:
		aim = Vector3(direction.x, 0, direction.y).normalized()
	if Input.is_action_just_pressed("interact"):
		var target := player.global_position + aim * 1.1
		target.y = global_position.y
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = $CollisionShape3D.shape
		query.transform = Transform3D(Basis.IDENTITY, Vector3(target.x, platform_y + 0.02, target.z))
		query.exclude = [get_rid(), player.get_rid()]
		if _wall_fraction(aim * 1.1) < 1.0 or not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			prompt.text = "Sem espaço"
			return
		global_position = target
		_release(Vector3.ZERO)
		return
	if Input.is_action_pressed("dash"):
		charge = minf(charge + delta / CHARGE_TIME, 1.0)
		prompt.text = "Força %d%%" % roundi(charge * 100)
		var launch := _launch_velocity()
		for i in DOT_COUNT:
			var t := (i + 1) * 0.055
			dots[i].position = launch * t + Vector3.DOWN * GRAVITY * t * t * 0.5
			dots[i].visible = dots[i].position.y >= -HOLD_OFFSET.y
	elif Input.is_action_just_released("dash"):
		_release(_launch_velocity())
	else:
		prompt.text = "[E] Soltar    [X] Arremessar"


func _launch_velocity() -> Vector3:
	return aim * lerpf(3.0, 8.0, charge) + Vector3.UP * lerpf(2.0, 5.0, charge)


func _wall_fraction(motion: Vector3) -> float:
	# As paredes invisíveis são baixas. Verifica o percurso no plano do piso.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = $CollisionShape3D.shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(global_position.x, platform_y + 0.02, global_position.z))
	query.motion = motion
	query.collision_mask = 1
	query.exclude = [get_rid(), carrier.get_rid()]
	return get_world_3d().direct_space_state.cast_motion(query)[0]


func _release(initial_velocity: Vector3) -> void:
	held = false
	flying = true
	add_collision_exception_with(carrier)
	flight = initial_velocity
	charge = 0.0
	$CollisionShape3D.disabled = false
	prompt.visible = false
	prompt.position.y = 0.72
	prompt.text = "[E] Pegar"
	for dot in dots:
		dot.visible = false


func _physics_process(delta: float) -> void:
	if not flying:
		return
	if View.top_view:
		if not paused:
			remove_collision_exception_with(carrier)
			flight_height = global_position.y
			global_position.y = platform_y
			paused = true
		return
	if paused:
		add_collision_exception_with(carrier)
		global_position.y = flight_height
		paused = false
	var motion := flight * delta + Vector3.DOWN * GRAVITY * delta * delta * 0.5
	var horizontal := Vector3(motion.x, 0, motion.z)
	if not horizontal.is_zero_approx():
		var fraction := _wall_fraction(horizontal)
		if fraction < 1.0:
			motion -= horizontal * (1.0 - fraction)
			flight.x = 0.0
			flight.z = 0.0
	flight.y -= GRAVITY * delta
	var hit := move_and_collide(motion)
	if hit:
		var normal := hit.get_normal()
		if normal.y > 0.7:
			remove_collision_exception_with(carrier)
			carrier = null
			flying = false
			flight = Vector3.ZERO
		else:
			flight = flight.slide(normal)
