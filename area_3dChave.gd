extends Area3D

@export var follow_speed: float = 8.0
@export var side_distance: float = 0.9
@export var back_distance: float = 0.3
@export var height: float = 0.2
@export var bob_amount: float = 0.08

@onready var sprite: Sprite3D = $Sprite3D
var last_top_view: bool = false
var target: Node3D = null
var tilt_tween: Tween
var bob_time: float = 0.0

func _ready() -> void:
	last_top_view = View.top_view


func _physics_process(delta: float) -> void:
	# sprite.visible = View.top_view or target != null
	if View.top_view != last_top_view:
		last_top_view = View.top_view

	if target:
		_follow(delta)
		return
	if View.top_view:
		for body: Node3D in get_overlapping_bodies():
			if body.is_in_group("player") and not body.get("camera_transitioning"):
				_pickup(body)
				return

func _pickup(body: Node3D) -> void:
	body.add_key()
	target = body
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 0
func _follow(delta: float) -> void:
	bob_time += delta * 3.0
	var side: float = -1.0 if target.face_right else 1.0
	var offset: Vector3
	if View.top_view:
		offset = Vector3(side * side_distance, 0.0, -back_distance)
	else:
		offset = Vector3(side * side_distance, height + sin(bob_time) * bob_amount, 0.0)
	var goal: Vector3 = target.global_position + offset
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	var yaw: float = 180.0 if target.face_right else 0.0
	sprite.rotation_degrees.y = lerpf(sprite.rotation_degrees.y, yaw, 1.0 - exp(-12.0 * delta))
