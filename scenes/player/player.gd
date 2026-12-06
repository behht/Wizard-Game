extends CharacterBody3D
## The wizard. WASD to move, mouse to look, Shift to sprint, Space to jump,
## left click to yeet fireballs. Esc frees the mouse, click to grab it again.

signal health_changed(current: int, maximum: int)
signal died

@export var walk_speed := 5.0
@export var sprint_speed := 8.5
@export var jump_velocity := 5.5
## How snappy movement feels. Higher = less slidey.
@export var acceleration := 12.0
@export var mouse_sensitivity := 0.0025
@export var max_health := 10
@export var fireball_scene: PackedScene = preload("res://scenes/spells/fireball.tscn")
@export var fireball_cooldown := 0.3

var health: int
var _cooldown_left := 0.0
var _knockback := Vector3.ZERO
var _spawn_position: Vector3
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var model: Node3D = $Model
@onready var staff_tip: Marker3D = $Model/StaffTip


func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	spring_arm.add_excluded_object(get_rid())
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


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	# Movement is relative to where the camera is facing.
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (Basis(Vector3.UP, camera_pivot.rotation.y) * Vector3(input.x, 0.0, input.y)).normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var blend := 1.0 - exp(-acceleration * delta)
	velocity.x = lerpf(velocity.x, dir.x * speed, blend) + _knockback.x
	velocity.z = lerpf(velocity.z, dir.z * speed, blend) + _knockback.z
	_knockback = _knockback.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))

	# Turn the wizard to face where he's walking. (Model's front is -Z.)
	if dir.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-12.0 * delta))

	move_and_slide()

	_cooldown_left -= delta
	if Input.is_action_pressed("cast") and _cooldown_left <= 0.0 \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_cast_fireball()

	if global_position.y < -20.0: # fell off the world lol
		_respawn()


func _cast_fireball() -> void:
	_cooldown_left = fireball_cooldown
	# Face where the camera looks so the fireball comes out the front.
	model.rotation.y = camera_pivot.rotation.y
	var fireball: Node3D = fireball_scene.instantiate()
	get_tree().current_scene.add_child(fireball)
	fireball.global_position = staff_tip.global_position
	fireball.launch((_get_aim_point() - staff_tip.global_position).normalized(), self)


## Shoots an invisible ray from the middle of the screen to find what the
## crosshair is pointing at, so fireballs go where you aim.
func _get_aim_point() -> Vector3:
	var from := camera.global_position
	var to := from - camera.global_basis.z * 100.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4) # world + enemies
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	return hit.position


func take_damage(amount: int, from_position := global_position) -> void:
	health = maxi(health - amount, 0)
	var push := global_position - from_position
	push.y = 0.0
	_knockback = push.normalized() * 6.0
	velocity.y = 3.0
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
