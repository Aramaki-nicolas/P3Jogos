extends RigidBody3D

@onready var initial_transform := global_transform


func reset_to_start() -> void:
	global_transform = initial_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	sleeping = false
	reset_physics_interpolation()
