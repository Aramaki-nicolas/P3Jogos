extends RigidBody3D

@export var use_player_gravity := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mass = 240         
	linear_damp = 20   
	angular_damp = 3.0        

	var mat := PhysicsMaterial.new()
	mat.friction = 1.0          
	mat.bounce = 0.0
	physics_material_override = mat


func _physics_process(_delta: float) -> void:
	freeze = View.top_view and not use_player_gravity
	var special_gravity := View.top_view and use_player_gravity
	if custom_integrator != special_gravity:
		custom_integrator = special_gravity
		can_sleep = not special_gravity
		sleeping = false
		# Não transfere a velocidade da queda para o movimento na outra câmera.
		linear_velocity = Vector3.ZERO


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not custom_integrator or not View.top_view:
		return
	var damping := maxf(0.0, 1.0 - linear_damp * state.step)
	var motion := state.linear_velocity
	motion.x *= damping
	motion.y = 0.0
	state.linear_velocity = motion + View.gravity_step()
