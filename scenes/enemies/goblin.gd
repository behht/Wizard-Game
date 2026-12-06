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
var _player: Node3D
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

## The sculpted goblin model and its animation rig (goblin_rig.gd).
@onready var model: Node3D = $Model
@onready var rig = $Model
@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	health = max_health
	_randomize_look()


## Every goblin is a little different: size, skin tone, maybe a pot on its head.
func _randomize_look() -> void:
	model.scale = Vector3.ONE * randf_range(0.85, 1.15)
	var skin := Color.from_hsv(randf_range(0.2, 0.33), randf_range(0.45, 0.7), randf_range(0.35, 0.5))
	if VARIANTS.has(variant):
		rig.set_skin(VARIANTS[variant]["skin"], 0.9 if variant == &"golden" else 0.0)
		_dress_up()
	else:
		rig.set_skin(skin)
		if randf() < 0.3:
			rig.show_accessory("pot")


## Special goblins: their hat, a glow, and a little aura of sparkles.
func _dress_up() -> void:
	var glow: Color = VARIANTS[variant]["glow"]
	max_health = 6
	health = max_health
	model.scale = Vector3.ONE * 1.2
	rig.show_accessory(String(variant))
	var light := OmniLight3D.new()
	light.light_color = glow
	light.light_energy = 1.4
	light.omni_range = 3.5
	light.position = Vector3(0, 1.2, 0)
	add_child(light)
	var aura := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	quad.material = _glow_material(Color(glow.r * 2.0, glow.g * 2.0, glow.b * 2.0))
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


func _glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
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
			_face(dir, delta)
		State.ATTACK:
			_face(dir, delta)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_attack()
		State.IDLE:
			pass

	velocity.x = target_velocity.x + _knockback.x
	velocity.z = target_velocity.z + _knockback.z
	_knockback = _knockback.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
	rig.chasing = state == State.CHASE
	move_and_slide()


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() > 0.01:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-10.0 * delta))


func _attack() -> void:
	_attack_timer = attack_cooldown + 0.4
	# Wind up the club over its head so you can see it coming, then smash.
	rig.attack()
	await get_tree().create_timer(0.27).timeout
	if state == State.DEAD or not is_instance_valid(_player):
		return
	var reach := _player.global_position - global_position
	reach.y = 0.0
	if reach.length() <= attack_range + 0.6 and _player.has_method("take_damage"):
		_player.take_damage(attack_damage, global_position)
		Sfx.play_at("goblin_hurt", global_position + Vector3(0, 0.8, 0), -10.0, 0.4)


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
	rig.flash(true)
	rig.hurt()
	await get_tree().create_timer(0.08).timeout
	if is_instance_valid(self):
		rig.flash(false)


func _die() -> void:
	state = State.DEAD
	rig.dead = true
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
