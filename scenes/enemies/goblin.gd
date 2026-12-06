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
## Leave empty for a normal goblin. Set to one of the VARIANTS keys
## (shroom, bog, frost, shadow, ember, golden) for a special goblin that drops
## a rare brewing ingredient.
@export var variant: StringName = &""

## Special goblins: tougher, glowy, dressed up, and they drop an ingredient.
const VARIANTS := {
	&"shroom": {"ingredient": &"glowcap_spore", "skin": Color(0.62, 0.35, 0.55), "glow": Color(1.0, 0.3, 0.8)},
	&"bog": {"ingredient": &"bog_slime", "skin": Color(0.2, 0.36, 0.12), "glow": Color(0.4, 1.0, 0.2)},
	&"frost": {"ingredient": &"frost_fang", "skin": Color(0.45, 0.62, 0.75), "glow": Color(0.5, 0.85, 1.0)},
	&"shadow": {"ingredient": &"shadow_ear", "skin": Color(0.2, 0.13, 0.3), "glow": Color(0.6, 0.3, 1.0)},
	&"ember": {"ingredient": &"ember_heart", "skin": Color(0.6, 0.25, 0.12), "glow": Color(1.0, 0.45, 0.1)},
	&"golden": {"ingredient": &"gold_tooth", "skin": Color(0.85, 0.65, 0.2), "glow": Color(1.0, 0.85, 0.3)},
}
const PickupScript := preload("res://scenes/items/ingredient_pickup.gd")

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
	if VARIANTS.has(variant):
		my_skin.albedo_color = VARIANTS[variant]["skin"]
		if variant == &"golden":
			my_skin.metallic = 0.8
			my_skin.roughness = 0.3
	for mesh_instance in _meshes:
		var primitive := mesh_instance.mesh as PrimitiveMesh
		if primitive and primitive.material == skin:
			mesh_instance.set_surface_override_material(0, my_skin)
	if VARIANTS.has(variant):
		_dress_up()


## Builds the special goblin's outfit and glow out of simple shapes.
func _dress_up() -> void:
	var glow: Color = VARIANTS[variant]["glow"]
	max_health = 6
	health = max_health
	helmet.visible = false
	model.scale = Vector3.ONE * 1.2
	var light := OmniLight3D.new()
	light.light_color = glow
	light.light_energy = 1.4
	light.omni_range = 3.5
	light.position = Vector3(0, 1.2, 0)
	add_child(light)
	var aura := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.07, 0.07)
	quad.material = _glow_material(Color(glow.r * 2.0, glow.g * 2.0, glow.b * 2.0), true)
	aura.mesh = quad
	aura.amount = 24
	aura.lifetime = 1.4
	aura.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	aura.emission_sphere_radius = 0.6
	aura.direction = Vector3.UP
	aura.initial_velocity_min = 0.2
	aura.initial_velocity_max = 0.6
	aura.gravity = Vector3(0, 0.3, 0)
	aura.position = Vector3(0, 0.8, 0)
	add_child(aura)

	var glowing := _glow_material(glow, false)
	match variant:
		&"shroom": # big spotted mushroom cap hat
			_part(head, _sphere(0.42, 0.34, glowing), Vector3(0, 0.3, 0))
			var dot := _glow_material(Color(1, 1, 1), false)
			for i in 6:
				var a := i * TAU / 6.0
				_part(head, _sphere(0.05, 0.05, dot), Vector3(cos(a) * 0.26, 0.4, sin(a) * 0.26))
		&"bog": # lily pad hat with a lil flower + slime drips
			_part(head, _cylinder(0.36, 0.36, 0.03, _plain_material(Color(0.2, 0.5, 0.15))), Vector3(0, 0.28, 0))
			_part(head, _sphere(0.07, 0.07, _glow_material(Color(1, 0.6, 0.9), false)), Vector3(0.12, 0.33, 0.05))
			for i in 4:
				_part(body, _sphere(0.06, 0.12, glowing), Vector3(randf_range(-0.3, 0.3), randf_range(0.4, 0.8), -0.36))
		&"frost": # ice crown
			for i in 6:
				var a := i * TAU / 6.0
				_part(head, _cylinder(0.0, 0.05, 0.25, glowing), Vector3(cos(a) * 0.2, 0.38, sin(a) * 0.2))
		&"shadow": # tall dark hood
			_part(head, _cylinder(0.02, 0.36, 0.6, _plain_material(Color(0.08, 0.05, 0.12))), Vector3(0, 0.3, 0.04))
		&"ember": # flame hair
			for i in 3:
				var flame := _part(head, _cylinder(0.0, 0.12, 0.4, glowing), Vector3((i - 1) * 0.13, 0.4, 0.0))
				flame.set_meta("flame", true)
		&"golden": # crown with a gem
			var gold := _plain_material(Color(1.0, 0.8, 0.25))
			gold.metallic = 1.0
			gold.roughness = 0.25
			_part(head, _cylinder(0.2, 0.22, 0.12, gold), Vector3(0, 0.33, 0))
			for i in 5:
				var a := i * TAU / 5.0
				_part(head, _cylinder(0.0, 0.04, 0.12, gold), Vector3(cos(a) * 0.19, 0.45, sin(a) * 0.19))
			_part(head, _sphere(0.04, 0.04, _glow_material(Color(1, 0.2, 0.3), false)), Vector3(0, 0.33, -0.22))


func _part(parent: Node3D, mesh: Mesh, offset: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	parent.add_child(mi)
	_meshes.append(mi)
	return mi


func _sphere(radius: float, height: float, material: Material) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = height
	m.radial_segments = 12
	m.rings = 6
	m.material = material
	return m


func _cylinder(top: float, bottom: float, height: float, material: Material) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = 8
	m.rings = 1
	m.material = material
	return m


func _plain_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


func _glow_material(color: Color, particle: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if particle:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	else:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 2.5
	return m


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
	if variant == &"ember":
		for part in head.get_children():
			if part.has_meta("flame"):
				part.scale.y = 1.0 + sin(_waddle_time * 6.0 + part.position.x * 20.0) * 0.25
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
	else:
		Sfx.play_at("goblin_hurt", global_position + Vector3(0, 1, 0), -3.0, 0.2)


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
	Sfx.play_at("goblin_die", global_position + Vector3(0, 1, 0), -2.0, 0.15)
	if VARIANTS.has(variant):
		var pickup: Area3D = PickupScript.new()
		pickup.ingredient = VARIANTS[variant]["ingredient"]
		pickup.position = global_position + Vector3(0, 0.3, 0)
		get_tree().current_scene.add_child(pickup)
	# Goofy death: yeets into the sky spinning and shrinks out of existence.
	var tween := create_tween().set_parallel()
	tween.tween_property(model, "position:y", 4.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(model, "rotation:y", model.rotation.y + TAU * 3.0, 0.7)
	tween.tween_property(model, "scale", Vector3.ZERO, 0.7).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
