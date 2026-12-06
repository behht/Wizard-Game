extends Node3D
## Makes a magic artifact float, bob and slowly spin. Put it on any Node3D.

@export var bob_height := 0.12
@export var bob_speed := 1.5
@export var spin_speed := 0.6

var _start: Vector3
var _time := randf() * 10.0


func _ready() -> void:
	_start = position


func _process(delta: float) -> void:
	_time += delta
	position = _start + Vector3(0, sin(_time * bob_speed) * bob_height, 0)
	rotation.y += spin_speed * delta
