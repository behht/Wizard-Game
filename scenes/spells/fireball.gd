extends Area3D
## A fireball. Flies straight, bonks the first thing it touches, goes poof.
## To make new spells, copy this scene + script and change the numbers/looks.

@export var speed := 24.0
@export var base_damage := 1
@export var lifetime := 3.0

var _direction := Vector3.FORWARD
var _caster: Node
var _done := false

@onready var mesh: MeshInstance3D = $Mesh
@onready var light: OmniLight3D = $Light


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func launch(direction: Vector3, caster: Node) -> void:
	_direction = direction
	_caster = caster


func _physics_process(delta: float) -> void:
	if _done:
		return
	global_position += _direction * speed * delta
	light.light_energy = randf_range(1.6, 2.4) # spooky flicker
	lifetime -= delta
	if lifetime <= 0.0:
		_explode()


func _on_body_entered(body: Node3D) -> void:
	if _done or body == _caster:
		return
	if body.has_method("take_damage"):
		# Quests can hand out "fireball_damage" upgrades to make this hit harder.
		body.take_damage(base_damage + GameState.get_upgrade(&"fireball_damage"), global_position)
	_explode()


func _explode() -> void:
	_done = true
	set_deferred("monitoring", false)
	Sfx.play_at("fireball_hit", global_position, -4.0, 0.2)
	var tween := create_tween()
	tween.tween_property(mesh, "scale", Vector3.ONE * 3.0, 0.12)
	tween.parallel().tween_property(light, "light_energy", 6.0, 0.06)
	tween.tween_property(mesh, "scale", Vector3.ZERO, 0.1)
	tween.parallel().tween_property(light, "light_energy", 0.0, 0.1)
	tween.tween_callback(queue_free)
