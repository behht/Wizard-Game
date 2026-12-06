extends Node
## Shh. If you stare straight at the moon long enough, it notices you.

@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var stare_time := 6.0

var _stare := 0.0
var _face := 0.0


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or moon == null or world_environment == null:
		return
	var to_moon := moon.global_basis.z # a light shines along -Z, so the moon is at +Z
	var looking := -camera.global_basis.z
	if looking.dot(to_moon) > 0.997:
		_stare += delta
	else:
		_stare = maxf(_stare - delta * 2.0, 0.0)
	var target := 1.0 if _stare > stare_time else 0.0
	_face = move_toward(_face, target, delta * 0.8)
	var sky_material := world_environment.environment.sky.sky_material as ShaderMaterial
	if sky_material:
		sky_material.set_shader_parameter("moon_face", _face)
