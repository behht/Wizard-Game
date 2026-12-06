extends CharacterBody3D
## A goblin. Not smart. Sees you, waddles at you, slaps you. Dies funny.
## It runs straight at the player (no pathfinding yet), so it can get stuck on
## walls. Swapping in a NavigationAgent3D later fixes that.

signal died(goblin: Node3D)

enum State { IDLE, CHASE, ATTACK, DEAD }

@export var max_health := 3
@export var move_speed := 3.2
@export var aggro_range := 14.0
@export var attack_range := 1.5
@export var attack_damage := 1
@export var attack_cooldown := 1.0

var health: int
var state := State.IDLE
var _angry := false # getting hit makes it chase you from anywhere
var _attack_timer := 0.0
var _knockback := Vector3.ZERO
var _waddle_time := randf() * 10.0
var _player: Node3D
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

static var _flash_material: StandardMaterial3D

@onready var model: Node3D = $Model
@onready var body: Node3D = $Model/Body
@onready var arm_left: Node3D = $Model/Body/ArmL
@onready var arm_right: Node3D = $Model/Body/ArmR
@onready var head: Node3D = $Model/Body/Head
@onready var helmet: Node3D = $Model/Body/Head/Helmet
@onready var collision: CollisionShape3D = $CollisionShape3D

var _meshes: Array[MeshInstance3D] = []
var _arm_rest_l: Vector3
var _arm_rest_r: Vector3


func _ready() -> void:
	health = max_health
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.albedo_color = Color(1, 0.6, 0.4)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
	_arm_rest_l = arm_left.rotation
	_arm_rest_r = arm_right.rotation
	_randomize_look()


## Every goblin is a little different: size, skin tone, maybe a pot on its head.
func _randomize_look() -> void:
	model.scale = Vector3.ONE * randf_range(0.85, 1.2)
	helmet.visible = randf() < 0.3
	var skin_mesh := ($Model/Body/Belly as MeshInstance3D).mesh as PrimitiveMesh
	var skin := skin_mesh.material as StandardMaterial3D
	var my_skin := skin.duplicate() as StandardMaterial3D
	my_skin.albedo_color = Color.from_hsv(randf_range(0.2, 0.33), randf_range(0.5, 0.75), randf_range(0.4, 0.55))
	for mesh_instance in _meshes:
		var primitive := mesh_instance.mesh as PrimitiveMesh
		if primitive and primitive.material == skin:
			mesh_instance.set_surface_override_material(0, my_skin)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return

	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var distance := to_player.length()
	var dir := to_player.normalized()

	if distance <= attack_range:
		state = State.ATTACK
	elif distance <= aggro_range or _angry:
		state = State.CHASE
	else:
		state = State.IDLE

	var target_velocity := Vector3.ZERO
	match state:
		State.CHASE:
			target_velocity = dir * move_speed
			_waddle_time += delta * 14.0
			_face(dir, delta)
		State.ATTACK:
			_face(dir, delta)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack()
		State.IDLE:
			_waddle_time += delta * 2.0

	velocity.x = target_velocity.x + _knockback.x
	velocity.z = target_velocity.z + _knockback.z
	_knockback = _knockback.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	# The waddle: rock side to side, swing the arms, bob the head.
	var walking := 1.0 if state == State.CHASE else 0.25
	body.rotation.z = sin(_waddle_time) * 0.18 * walking
	body.position.y = absf(sin(_waddle_time)) * 0.05 * walking
	arm_left.rotation.x = _arm_rest_l.x + sin(_waddle_time) * 0.7 * walking
	head.rotation.x = sin(_waddle_time * 2.0) * 0.06
	move_and_slide()


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() > 0.01:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-10.0 * delta))


func _attack() -> void:
	_attack_timer = attack_cooldown
	# Wind up and bonk with the club so you can see it coming.
	var tween := create_tween()
	tween.tween_property(arm_right, "rotation:x", _arm_rest_r.x - 1.0, 0.14)
	tween.tween_property(arm_right, "rotation:x", _arm_rest_r.x + 1.2, 0.07)
	tween.tween_property(arm_right, "rotation:x", _arm_rest_r.x, 0.2)
	if _player.has_method("take_damage"):
		_player.take_damage(attack_damage, global_position)


func take_damage(amount: int, from_position := global_position) -> void:
	if state == State.DEAD:
		return
	health -= amount
	_angry = true
	var push := global_position - from_position
	push.y = 0.0
	_knockback = push.normalized() * 7.0
	_flash()
	if health <= 0:
		_die()


func _flash() -> void:
	for mesh_instance in _meshes:
		mesh_instance.material_overlay = _flash_material
	await get_tree().create_timer(0.08).timeout
	if not is_instance_valid(self):
		return
	for mesh_instance in _meshes:
		mesh_instance.material_overlay = null


func _die() -> void:
	state = State.DEAD
	collision.set_deferred("disabled", true)
	GameState.bonk_goblin()
	died.emit(self)
	# Goofy death: yeets into the sky spinning and shrinks out of existence.
	var tween := create_tween().set_parallel()
	tween.tween_property(model, "position:y", 4.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(model, "rotation:y", model.rotation.y + TAU * 3.0, 0.7)
	tween.tween_property(model, "scale", Vector3.ZERO, 0.7).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
