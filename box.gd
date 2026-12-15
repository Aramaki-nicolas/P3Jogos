extends RigidBody3D

@export var use_player_gravity := false
var was_top_view := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mass = 240         
	linear_damp = 20   
	angular_damp = 3.0        

	var mat := PhysicsMaterial.new()
	mat.friction = 1.0          
	mat.bounce = 0.0
	physics_material_override = mat
	if use_player_gravity:
		custom_integrator = true
		can_sleep = false
		freeze = false


func _physics_process(_delta: float) -> void:
	if not use_player_gravity:
		freeze = View.top_view


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not use_player_gravity:
		return
	var motion := state.linear_velocity
	if was_top_view != View.top_view:
		motion.z = 0.0
		was_top_view = View.top_view
	var damping := maxf(0.0, 1.0 - linear_damp * state.step)
	motion.x *= damping
	if View.top_view:
		motion.y = 0.0
	else:
		motion.z *= damping
	state.linear_velocity = motion + View.gravity_step()
