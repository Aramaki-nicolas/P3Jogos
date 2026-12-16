extends Node3D


var top_view : bool = false

# Variação da velocidade por atualização de física.
const GRAVITY := 2.0
const GRAVITY_TOP := 1.0

func gravity_step() -> Vector3:
	return Vector3.BACK * GRAVITY_TOP if top_view else Vector3.DOWN * GRAVITY
