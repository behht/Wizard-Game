extends RigidBody3D
## An empty glass bottle you throw (right click). Flies in an arc like a
## basketball and shatters on whatever it hits. Bonks goblins for 1 damage.

const DAMAGE := 1

var thrower: Node
var _shattered := false
var _glass_material: StandardMaterial3D


func _ready() -> void:
	mass = 0.4
	collision_layer = 8
	collision_mask = 5 # world + enemies
	contact_monitor = true
	max_contacts_reported = 2
	continuous_cd = true
	body_entered.connect(_on_body_entered)

	_glass_material = StandardMaterial3D.new()
	_glass_material.albedo_color = Color(0.6, 0.85, 1.0, 0.45)
	_glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_material.roughness = 0.05
	_glass_material.metallic_specular = 1.0
	_glass_material.rim_enabled = true

	var body := CylinderMesh.new()
	body.top_radius = 0.065
	body.bottom_radius = 0.075
	body.height = 0.16
	body.radial_segments = 12
	body.material = _glass_material
	_add_mesh(body, Vector3.ZERO)
	var neck := CylinderMesh.new()
	neck.top_radius = 0.022
	neck.bottom_radius = 0.035
	neck.height = 0.08
	neck.radial_segments = 10
	neck.material = _glass_material
	_add_mesh(neck, Vector3(0, 0.12, 0))

	var shape := CapsuleShape3D.new()
	shape.radius = 0.075
	shape.height = 0.3
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)

	angular_velocity = Vector3(randf_range(-8, 8), randf_range(-3, 3), randf_range(-8, 8))
	get_tree().create_timer(6.0).timeout.connect(_shatter)


func _add_mesh(mesh: Mesh, offset: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	add_child(mi)


func _on_body_entered(body: Node) -> void:
	if _shattered or body == thrower:
		return
	if body.has_method("take_damage"):
		body.take_damage(DAMAGE, global_position)
	_shatter()


func _shatter() -> void:
	if _shattered or not is_inside_tree():
		return
	_shattered = true
	Sfx.play_at("glass_shatter", global_position, -2.0)
	var shards := CPUParticles3D.new()
	var shard_mesh := BoxMesh.new()
	shard_mesh.size = Vector3(0.04, 0.01, 0.03)
	shard_mesh.material = _glass_material
	shards.mesh = shard_mesh
	shards.amount = 24
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.lifetime = 0.9
	shards.direction = Vector3.UP
	shards.spread = 180.0
	shards.initial_velocity_min = 2.0
	shards.initial_velocity_max = 5.0
	shards.angular_velocity_min = -720.0
	shards.angular_velocity_max = 720.0
	get_tree().current_scene.add_child(shards)
	shards.global_position = global_position
	shards.emitting = true
	get_tree().create_timer(1.5).timeout.connect(shards.queue_free)
	queue_free()
