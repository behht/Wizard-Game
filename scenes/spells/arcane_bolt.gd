extends Node3D
## Arcane Bolt: a super fast green sniper shot. Hold click to charge it up,
## more charge = more damage. It bounces off walls/rocks up to 2 times, so go
## hit some trick shots.

var direction := Vector3.FORWARD
var speed := 150.0
var damage := 2
var bounces_left := 2
var caster: CollisionObject3D

var _life := 3.0
var _done := false
var _core: MeshInstance3D


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.4, 1.0, 0.55)
	material.emission_enabled = true
	material.emission = Color(0.2, 1.0, 0.4)
	material.emission_energy_multiplier = 6.0
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.06
	capsule.height = 0.9
	capsule.material = material
	_core = MeshInstance3D.new()
	_core.mesh = capsule
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	var light := OmniLight3D.new()
	light.light_color = Color(0.3, 1.0, 0.5)
	light.light_energy = 2.0
	light.omni_range = 4.0
	add_child(light)

	var trail := CPUParticles3D.new()
	var spark := QuadMesh.new()
	spark.size = Vector2(0.06, 0.06)
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spark_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_material.albedo_color = Color(0.5, 2.0, 0.8)
	spark.material = spark_material
	trail.mesh = spark
	trail.amount = 60
	trail.lifetime = 0.35
	trail.local_coords = false
	trail.spread = 180.0
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.8
	trail.gravity = Vector3.ZERO
	trail.scale_amount_min = 0.5
	trail.scale_amount_max = 1.5
	add_child(trail)
	_orient()


func _orient() -> void:
	if direction.length() > 0.01:
		_core.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))


func _physics_process(delta: float) -> void:
	if _done:
		return
	var space := get_world_3d().direct_space_state
	var remaining := speed * delta
	for step in 4: # a few ray checks per frame so it never skips through stuff
		var from := global_position
		var to := from + direction * remaining
		var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4)
		if caster:
			query.exclude = [caster.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			global_position = to
			break
		var collider: Object = hit.collider
		if collider.has_method("take_damage"):
			collider.take_damage(damage, hit.position)
			_impact(hit.position)
			return
		if bounces_left <= 0:
			_impact(hit.position)
			return
		bounces_left -= 1
		remaining -= from.distance_to(hit.position)
		direction = direction.bounce(hit.normal).normalized()
		global_position = hit.position + hit.normal * 0.05
		_orient()
		Sfx.play_at("bolt_fire", hit.position, -8.0, 0.2)
	_life -= delta
	if _life <= 0.0:
		queue_free()


func _impact(at: Vector3) -> void:
	_done = true
	global_position = at
	Sfx.play_at("fireball_hit", at, -3.0, 0.3)
	var tween := create_tween()
	tween.tween_property(_core, "scale", Vector3(4, 0.3, 4), 0.1)
	tween.tween_property(_core, "scale", Vector3.ZERO, 0.12)
	tween.tween_callback(queue_free)
