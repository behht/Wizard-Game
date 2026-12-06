extends AnimatableBody3D
## A witch on a broom. She swoops across the sky, cackles, drops a bottle of
## Witch's Brew near you, and leaves. Shoot her (3 hits, Arcane Bolt is
## perfect) and she spirals off screaming and drops a bottle right away.
## Spawned by witch_spawner.gd; flies from `start` to `end` along a curve.

const WitchRig := preload("res://scenes/enemies/witch_rig.gd")
const WitchModel := preload("res://models/characters/witch.glb")
const BrewPickup := preload("res://scenes/items/brew_pickup.gd")

var start := Vector3.ZERO
var end := Vector3.ZERO
## Where she tries to drop the bottle (near the player).
var drop_at := Vector3.ZERO
var speed := 11.0
var health := 3

var _t := 0.0
var _length := 1.0
var _dropped := false
var _dead := false
var _fall_vel := Vector3.ZERO
var _rig: Node3D
var _cackled := false


func _ready() -> void:
	collision_layer = 4 # enemies, so spells hit her
	collision_mask = 0
	sync_to_physics = false
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 1.6
	var col := CollisionShape3D.new()
	col.shape = shape
	col.rotation.x = PI / 2.0
	col.position = Vector3(0, 0.75, 0)
	add_child(col)
	_rig = WitchRig.new()
	_rig.add_child(WitchModel.instantiate())
	_rig.scale = Vector3.ONE * 1.25
	add_child(_rig)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.6, 0.3, 1.0)
	glow.light_energy = 1.2
	glow.omni_range = 5.0
	glow.position = Vector3(0, 1.0, 0)
	add_child(glow)
	_length = maxf(start.distance_to(end), 1.0)
	global_position = start
	Sfx.play_at("broom_whoosh", global_position, 2.0, 0.1)


func _physics_process(delta: float) -> void:
	if _dead:
		_fall_vel.y -= 9.0 * delta
		global_position += _fall_vel * delta
		rotate_y(delta * 9.0)
		if global_position.y < drop_at.y - 5.0:
			queue_free()
		return
	_t += delta * speed / _length
	if _t >= 1.0:
		queue_free()
		return
	# a lazy S-curve with a dip in the middle so she swoops low over you
	var pos := start.lerp(end, _t)
	var side := (end - start).cross(Vector3.UP).normalized()
	pos += side * sin(_t * TAU) * 6.0
	pos.y -= sin(_t * PI) * 5.0
	var next := start.lerp(end, minf(_t + 0.01, 1.0))
	next += side * sin((_t + 0.01) * TAU) * 6.0
	next.y -= sin((_t + 0.01) * PI) * 5.0
	var dir := next - pos
	if dir.length() > 0.001:
		look_at(global_position + dir, Vector3.UP)
		rotate_object_local(Vector3.FORWARD, -sin(_t * TAU) * 0.3) # bank into the turns
	global_position = pos
	var flat := Vector2(pos.x - drop_at.x, pos.z - drop_at.z).length()
	if not _cackled and flat < 30.0:
		_cackled = true
		_rig.cackle()
		Sfx.play_at("witch_cackle", global_position, 4.0, 0.1)
	if not _dropped and flat < 7.0:
		_drop()


func _drop() -> void:
	_dropped = true
	_rig.toss()
	var brew: Node3D = BrewPickup.new()
	get_tree().current_scene.add_child(brew)
	brew.global_position = global_position + Vector3(0, 0.6, 0)


func _unflash() -> void:
	if is_instance_valid(_rig):
		_rig.flash(false)


func take_damage(_amount: int, _from_position := Vector3.ZERO) -> void:
	if _dead:
		return
	health -= 1
	_rig.hurt()
	_rig.flash(true)
	get_tree().create_timer(0.08).timeout.connect(_unflash)
	Sfx.play_at("witch_hit", global_position, 4.0, 0.15)
	if health <= 0:
		_dead = true
		_rig.dead = true
		collision_layer = 0
		if not _dropped:
			_drop()
		_fall_vel = -global_basis.z * 6.0 + Vector3(0, 4.0, 0)
		GameState.announce("you bonked a witch out of the sky. rude.")
