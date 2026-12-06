extends CharacterBody3D
## The wizard.
##   WASD move, mouse look, Shift sprint, Space jump
##   Left click: cast the selected spell (1 = Fireball, 2 = Arcane Bolt once learned)
##   Right click: throw an empty bottle
##   E: use things (cauldron, bottle crate, hammock)
##   4 / 5 / 6: drink potions, 7: Witch's Brew, 8: water
## Esc frees the mouse, click to grab it again.

signal health_changed(current: int, maximum: int)
signal died
signal spell_changed(spell: StringName)

@export var walk_speed := 5.0
@export var sprint_speed := 8.5
@export var jump_velocity := 5.5
## The big second jump you get from the Moon Hop Tonic.
@export var moon_hop_velocity := 13.0
## How snappy movement feels. Higher = less slidey.
@export var acceleration := 12.0
@export var mouse_sensitivity := 0.0025
@export var max_health := 10
## Which way the camera faces when the game starts (0 = north, 90 = west...).
@export var start_yaw_degrees := 0.0
@export var fireball_scene: PackedScene = preload("res://scenes/spells/fireball.tscn")
@export var fireball_cooldown := 0.3
@export var bottle_cooldown := 0.4
@export var bolt_charge_time := 1.2

const BottleScript := preload("res://scenes/spells/bottle.gd")
const ArcaneBoltScript := preload("res://scenes/spells/arcane_bolt.gd")

var health: int
var current_spell: StringName = &"fireball"
## 0..1 while holding click with Arcane Bolt selected.
var bolt_charge := 0.0

var _cooldown_left := 0.0
var _bottle_cooldown_left := 0.0
var _knockback := Vector3.ZERO
var _spawn_position: Vector3
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _anim_time := 0.0
var _huff_timer := 0.0
var _huff_flip := false
var _was_on_floor := true
var _air_jump_used := false
var _charging := false
var _charge_sound: AudioStreamPlayer
var _interactables: Array[Node] = []
var _hammock: Node3D # set while lying in the hammock

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
## The sculpted wizard model and its animation rig (wizard_rig.gd).
@onready var model: Node3D = $Model
@onready var rig = $Model
var staff_tip: Marker3D


func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	spring_arm.add_excluded_object(get_rid())
	staff_tip = rig.staff_tip
	camera_pivot.rotation.y = deg_to_rad(start_yaw_degrees)
	model.rotation.y = camera_pivot.rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		# Left/right turns the whole camera rig, up/down tilts the arm.
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		spring_arm.rotation.x = clampf(
			spring_arm.rotation.x - event.relative.y * mouse_sensitivity,
			deg_to_rad(-70.0), deg_to_rad(35.0))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_cooldown_left = 0.2 # so the click that grabs the mouse doesn't also shoot
		get_viewport().set_input_as_handled()
	elif not captured:
		return
	elif event.is_action_pressed("interact"):
		if _hammock:
			_leave_hammock()
		elif not _interactables.is_empty():
			_interactables.back().interact(self)
	elif event.is_action_pressed("spell_1"):
		_select_spell(&"fireball")
	elif event.is_action_pressed("spell_2"):
		_select_spell(&"arcane_bolt")
	elif event.is_action_pressed("drink_weed"):
		_drink(&"weed")
	elif event.is_action_pressed("drink_arcane_bolt"):
		_drink(&"arcane_bolt")
	elif event.is_action_pressed("drink_moon_hop"):
		_drink(&"moon_hop")
	elif event.is_action_pressed("drink_witches_brew"):
		_drink(&"witches_brew")
	elif event.is_action_pressed("drink_water"):
		_drink(&"water")


func _physics_process(delta: float) -> void:
	if _hammock:
		_hammock_physics(delta)
		return

	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y -= _gravity * delta
	if Input.is_action_just_pressed("jump"):
		if on_floor:
			velocity.y = jump_velocity
			_air_jump_used = false
			Sfx.play("jump", -6.0, 0.15)
		elif GameState.has_effect(&"moon_hop") and not _air_jump_used:
			_air_jump_used = true
			velocity.y = moon_hop_velocity
			Sfx.play("double_jump", -2.0)
			_puff(Color(0.6, 0.65, 1.0))

	# Movement is relative to where the camera is facing.
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (Basis(Vector3.UP, camera_pivot.rotation.y) * Vector3(input.x, 0.0, input.y)).normalized()
	if GameState.drunk > 0 and dir.length() > 0.1:
		# Witch's Brew: you can't walk straight
		var wobble := float(GameState.drunk) / GameState.MAX_DRUNK
		_anim_time += delta
		dir = dir.rotated(Vector3.UP, sin(_anim_time * 1.7) * 0.6 * wobble + sin(_anim_time * 4.3) * 0.15 * wobble)
	var sprinting := Input.is_action_pressed("sprint") and dir.length() > 0.1
	var speed := sprint_speed if sprinting else walk_speed
	var blend := 1.0 - exp(-acceleration * delta)
	velocity.x = lerpf(velocity.x, dir.x * speed, blend) + _knockback.x
	velocity.z = lerpf(velocity.z, dir.z * speed, blend) + _knockback.z
	_knockback = _knockback.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))

	# Turn the wizard to face where he's walking. (Model's front is -Z.)
	if dir.length() > 0.1 and not _charging:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-12.0 * delta))
	elif _charging:
		model.rotation.y = lerp_angle(model.rotation.y, camera_pivot.rotation.y, 1.0 - exp(-15.0 * delta))

	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not _was_on_floor:
		Sfx.play("land", -10.0, 0.15)
		rig.land(clampf(fall_speed / 12.0, 0.15, 1.0))
	_was_on_floor = is_on_floor()
	_animate(delta)
	_sprint_huffs(delta, sprinting and is_on_floor())

	_cooldown_left -= delta
	_bottle_cooldown_left -= delta
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if captured:
		_handle_casting(delta)
		if Input.is_action_pressed("throw_bottle") and _bottle_cooldown_left <= 0.0:
			_throw_bottle()

	if global_position.y < -20.0: # fell off the world lol
		_respawn()


# ---------------------------------------------------------------- spells ----

func _select_spell(spell: StringName) -> void:
	if not GameState.spells.has(spell):
		GameState.announce("you don't know that spell yet... (brew an Eagle Eye Elixir)")
		return
	if current_spell == spell:
		return
	current_spell = spell
	_stop_charging()
	Sfx.play("ui_click", -6.0)
	spell_changed.emit(spell)


func _handle_casting(delta: float) -> void:
	if current_spell == &"fireball":
		if Input.is_action_pressed("cast") and _cooldown_left <= 0.0:
			_cast_fireball()
		return
	# Arcane Bolt: hold to charge, let go to fire.
	if Input.is_action_pressed("cast") and _cooldown_left <= 0.0:
		if not _charging:
			_charging = true
			bolt_charge = 0.0
			_charge_sound = Sfx.play("bolt_charge", -8.0, 0.0)
		bolt_charge = minf(bolt_charge + delta / bolt_charge_time, 1.0)
		rig.set_crystal(1.0 + bolt_charge * 3.0, Color(0.4, 0.7, 1.0).lerp(Color(0.3, 1.0, 0.5), bolt_charge))
	elif _charging:
		_fire_bolt()


func _cast_fireball() -> void:
	_cooldown_left = fireball_cooldown
	_face_camera()
	rig.cast() # jab the staff forward
	var fireball: Node3D = fireball_scene.instantiate()
	get_tree().current_scene.add_child(fireball)
	fireball.global_position = staff_tip.global_position
	fireball.launch((_get_aim_point() - staff_tip.global_position).normalized(), self)
	Sfx.play_at("fireball_cast", staff_tip.global_position, -4.0)


func _fire_bolt() -> void:
	var charge := bolt_charge
	_stop_charging()
	_cooldown_left = 0.5
	_face_camera()
	rig.cast()
	var bolt: Node3D = ArcaneBoltScript.new()
	bolt.direction = (_get_aim_point() - staff_tip.global_position).normalized()
	bolt.damage = 1 + int(round(charge * 5.0)) + GameState.get_upgrade(&"fireball_damage")
	bolt.caster = self
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = staff_tip.global_position
	Sfx.play_at("bolt_fire", staff_tip.global_position, -2.0 + charge * 3.0)


func _stop_charging() -> void:
	_charging = false
	bolt_charge = 0.0
	if is_instance_valid(_charge_sound):
		_charge_sound.queue_free()
	_charge_sound = null
	rig.set_crystal(1.0, Color(0.4, 0.7, 1.0))


func _throw_bottle() -> void:
	if not GameState.use_bottle():
		GameState.announce("out of bottles. grab more from the crate in your tower")
		_bottle_cooldown_left = 1.5
		return
	_bottle_cooldown_left = maxf(bottle_cooldown, 0.45)
	_face_camera()
	rig.throw() # big overhand throw, the bottle leaves the hand mid swing
	await get_tree().create_timer(0.22).timeout
	if _hammock:
		return
	var bottle: RigidBody3D = BottleScript.new()
	bottle.thrower = self
	get_tree().current_scene.add_child(bottle)
	var hand: Vector3 = rig.throw_hand.global_position
	bottle.global_position = hand
	var aim_dir := (_get_aim_point() - hand).normalized()
	bottle.linear_velocity = aim_dir * 15.0 + Vector3.UP * 4.5 + Vector3(velocity.x, 0, velocity.z) * 0.5
	Sfx.play_at("bottle_throw", hand, -6.0)


func _face_camera() -> void:
	model.rotation.y = camera_pivot.rotation.y


## Shoots an invisible ray from the middle of the screen to find what the
## crosshair is pointing at, so spells go where you aim.
func _get_aim_point() -> Vector3:
	var from := camera.global_position
	var to := from - camera.global_basis.z * 300.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4) # world + enemies
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	return hit.position


# --------------------------------------------------------------- potions ----

func _drink(potion: StringName) -> void:
	if GameState.potions.get(potion, 0) <= 0:
		GameState.announce("no %s. brew one at the cauldron" % Items.POTIONS[potion]["name"])
		return
	GameState.drink_potion(potion)
	Sfx.play("drink")
	_puff(Items.POTIONS[potion]["color"])
	if potion == &"weed":
		Sfx.play("geeked", -4.0, 0.0)


## A little burst of sparkles around the wizard.
func _puff(color: Color) -> void:
	var sparks := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(color.r * 2.0, color.g * 2.0, color.b * 2.0)
	quad.material = material
	sparks.mesh = quad
	sparks.amount = 40
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.lifetime = 0.8
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.5
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 1.0
	sparks.initial_velocity_max = 3.0
	sparks.gravity = Vector3(0, -1, 0)
	get_tree().current_scene.add_child(sparks)
	sparks.global_position = global_position + Vector3(0, 1, 0)
	sparks.emitting = true
	get_tree().create_timer(1.5).timeout.connect(sparks.queue_free)


# ------------------------------------------------------- using things -------

func register_interactable(thing: Node) -> void:
	if not _interactables.has(thing):
		_interactables.append(thing)


func unregister_interactable(thing: Node) -> void:
	_interactables.erase(thing)


## What the HUD shows at the bottom of the screen, like "[E] Brew potions".
func get_interact_prompt() -> String:
	if _hammock:
		return "[E] Get up"
	if _interactables.is_empty():
		return ""
	return "[E] " + str(_interactables.back().prompt)


func enter_hammock(hammock: Node3D, lie_point: Node3D) -> void:
	_hammock = hammock
	_stop_charging()
	velocity = Vector3.ZERO
	global_position = lie_point.global_position
	# lie on his back, head toward the lie point's +Z
	model.rotation = Vector3(PI / 2.0, lie_point.global_rotation.y, 0.0)
	model.position = Vector3(0, 0.28, 0) - (Basis.from_euler(model.rotation) * Vector3(0, 0.9, 0))
	rig.lying = true
	$CollisionShape3D.disabled = true


func _leave_hammock() -> void:
	var exit_point: Node3D = _hammock.get_node("ExitPoint")
	_hammock = null
	rig.lying = false
	model.rotation = Vector3(0, model.rotation.y, 0)
	model.position = Vector3.ZERO
	global_position = exit_point.global_position
	$CollisionShape3D.disabled = false


func _hammock_physics(delta: float) -> void:
	_anim_time += delta
	model.position.y = 0.28 + sin(_anim_time * 1.2) * 0.03 - (Basis.from_euler(model.rotation) * Vector3(0, 0.9, 0)).y
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input.length() > 0.5 or Input.is_action_just_pressed("jump"):
		_leave_hammock()


# ------------------------------------------------------------- animation ----

## Hands the rig what the wizard is doing; wizard_rig.gd does the animating.
func _animate(_delta: float) -> void:
	rig.grounded = is_on_floor()
	rig.vertical_speed = velocity.y
	rig.charging = bolt_charge if _charging else 0.0
	rig.drunk = float(GameState.drunk) / GameState.MAX_DRUNK


## Little out-of-breath huffs while sprinting.
func _sprint_huffs(delta: float, sprinting: bool) -> void:
	if not sprinting:
		_huff_timer = 0.3
		return
	_huff_timer -= delta
	if _huff_timer <= 0.0:
		_huff_timer = 0.5
		_huff_flip = not _huff_flip
		Sfx.play("huff_1" if _huff_flip else "huff_2", -16.0, 0.1)


# ---------------------------------------------------------------- health ----

func take_damage(amount: int, from_position := global_position) -> void:
	if _hammock:
		_leave_hammock()
	health = maxi(health - amount, 0)
	var push := global_position - from_position
	push.y = 0.0
	_knockback = push.normalized() * 6.0
	velocity.y = 3.0
	Sfx.play("player_hurt", -4.0)
	rig.hurt()
	health_changed.emit(health, max_health)
	if health <= 0:
		died.emit()
		_respawn()


func _respawn() -> void:
	global_position = _spawn_position
	velocity = Vector3.ZERO
	_knockback = Vector3.ZERO
	health = max_health
	health_changed.emit(health, max_health)
