extends Node
## Every so often (rarely) a witch flies over and drops Witch's Brew near you.
## Added to the map by test_map.gd.

const WitchScript := preload("res://scenes/enemies/witch.gd")

## Seconds between witches (random in this range).
@export var min_wait := 75.0
@export var max_wait := 160.0
## The first one comes a bit sooner so you actually see one.
@export var first_wait := 45.0

var _timer := 0.0


func _ready() -> void:
	_timer = first_wait


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = randf_range(min_wait, max_wait)
	spawn_witch()


func spawn_witch() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var center := player.global_position
	var a := randf() * TAU
	var dir := Vector3(cos(a), 0.0, sin(a))
	var height := randf_range(16.0, 24.0)
	var witch: Node3D = WitchScript.new()
	witch.start = center - dir * 70.0 + Vector3(0, height, 0)
	witch.end = center + dir * 70.0 + Vector3(0, height, 0)
	witch.drop_at = center + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	get_tree().current_scene.add_child(witch)
