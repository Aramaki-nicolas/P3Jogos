extends RigidBody3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mass = 240         
	linear_damp = 20   
	angular_damp = 3.0        

	var mat := PhysicsMaterial.new()
	mat.friction = 1.0          
	mat.bounce = 0.0
	physics_material_override = mat
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if(View.top_view):
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	else:
		freeze = false
