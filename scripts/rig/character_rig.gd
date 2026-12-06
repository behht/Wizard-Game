class_name CharacterRig
extends Node3D
## Base for the procedural character rigs (wizard, goblin, witch).
##
## The models are sculpted .glb files with a skeleton whose bones all rest
## with no rotation, so a bone's rotation is just "how far it bends" in the
## model's own axes:
##   +X swings a hanging limb forward / tilts an upright bone backward
##   +Z swings a hanging limb toward +X (the character's right)
##   +Y turns left
## Every frame the rig works out a pose from springs and sine waves, so the
## motion stays smooth and reacts to what the character is actually doing.

## Keeps one mesh name -> material. Filled by the subclass.
var materials := {}
var skeleton: Skeleton3D
var meshes := {} # name -> MeshInstance3D
var time := 0.0

var _bones := {}
var _springs := {}
var _last_velocity := Vector3.ZERO
## Smoothed model-space acceleration, used to swing hair, hats and capes.
var accel_local := Vector3.ZERO


func _ready() -> void:
	skeleton = find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	for node in find_children("*", "MeshInstance3D", true, false):
		meshes[String(node.name)] = node
		# The sculpts are dense and skinned: they move every frame anyway, so
		# skip the shadow pass on tiny bits.
		(node as MeshInstance3D).extra_cull_margin = 0.5
	setup_materials()
	for mesh_name in materials:
		if meshes.has(mesh_name):
			(meshes[mesh_name] as MeshInstance3D).material_override = materials[mesh_name]


## Subclasses fill `materials` here.
func setup_materials() -> void:
	pass


func bone(bone_name: StringName) -> int:
	if not _bones.has(bone_name):
		_bones[bone_name] = skeleton.find_bone(bone_name) if skeleton else -1
	return _bones[bone_name]


func rot(bone_name: StringName, euler: Vector3) -> void:
	var i := bone(bone_name)
	if i >= 0:
		skeleton.set_bone_pose_rotation(i, Quaternion.from_euler(euler))


func offset(bone_name: StringName, delta_pos: Vector3) -> void:
	var i := bone(bone_name)
	if i >= 0:
		skeleton.set_bone_pose_position(i, skeleton.get_bone_rest(i).origin + delta_pos)


func bone_global(bone_name: StringName) -> Transform3D:
	var i := bone(bone_name)
	if i < 0:
		return global_transform
	return skeleton.global_transform * skeleton.get_bone_global_pose(i)


## Tracks how the character's velocity is changing, in the model's own axes.
func feed_velocity(velocity: Vector3, delta: float) -> void:
	if delta <= 0.0:
		return
	var acc := (velocity - _last_velocity) / delta
	_last_velocity = velocity
	var local := global_basis.inverse() * acc
	accel_local = accel_local.lerp(local.limit_length(40.0), 1.0 - exp(-10.0 * delta))


## A damped spring on a 2D bend (x, z). Returns the current bend.
## stiffness: how hard it pulls back, damping: how fast it settles.
func spring(key: StringName, target: Vector2, delta: float, stiffness := 60.0, damping := 8.0) -> Vector2:
	var s: Array = _springs.get(key, [target, Vector2.ZERO])
	var pos: Vector2 = s[0]
	var vel: Vector2 = s[1]
	# Two half steps keep it stable at low frame rates.
	for i in 2:
		var dt := delta * 0.5
		var force := (target - pos) * stiffness - vel * damping
		vel += force * dt
		pos += vel * dt
	pos = pos.clamp(Vector2(-1.4, -1.4), Vector2(1.4, 1.4))
	_springs[key] = [pos, vel]
	return pos


func kick_spring(key: StringName, impulse: Vector2) -> void:
	var s: Array = _springs.get(key, [Vector2.ZERO, Vector2.ZERO])
	s[1] = (s[1] as Vector2) + impulse
	_springs[key] = s


## Hanging bits (hair, beard, hat tips, capes) bend against the acceleration.
## Forward acceleration (-Z) should swing them backward (+Z side), which is a
## negative X bend for a hanging bone.
func sway_target(weight: float, extra := Vector2.ZERO) -> Vector2:
	return Vector2(accel_local.z, -accel_local.x) * weight * 0.04 + extra


static func smooth01(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Quick-out, slow-return curve for actions like casting: t goes 0..1.
static func strike_curve(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	if t < 0.15:
		return smooth01(t / 0.15)
	return 1.0 - smooth01((t - 0.15) / 0.85)


static func make_shader_material(path: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for key in params:
		m.set_shader_parameter(key, params[key])
	return m
