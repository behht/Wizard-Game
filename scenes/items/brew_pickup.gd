extends Area3D
## A bottle of Witch's Brew dropped from a broom. Falls with a purple trail,
## lands, bobs around, and flies to you when you get close.

const FALL_GRAVITY := 9.0

var _vel := Vector3(0, 1.5, 0)
var _landed := false
var _ground_y := 0.0
var _time := 0.0
var _bottle: Node3D
var _trail: CPUParticles3D
var _player: Node3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # player
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	var col := CollisionShape3D.new()
	col.shape = shape
	add_child(col)
	_bottle = Node3D.new()
	add_child(_bottle)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.6, 0.9, 0.35)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	var brew := StandardMaterial3D.new()
	brew.albedo_color = Color(0.45, 0.1, 0.7)
	brew.emission_enabled = true
	brew.emission = Color(0.6, 0.2, 1.0)
	brew.emission_energy_multiplier = 2.5
	_add_mesh(_sphere(0.16, 0.3, glass), Vector3(0, 0.15, 0))
	_add_mesh(_sphere(0.14, 0.24, brew), Vector3(0, 0.13, 0))
	_add_mesh(_cyl(0.05, 0.06, 0.16, glass), Vector3(0, 0.36, 0))
	var cork := StandardMaterial3D.new()
	cork.albedo_color = Color(0.4, 0.25, 0.12)
	_add_mesh(_cyl(0.045, 0.04, 0.06, cork), Vector3(0, 0.46, 0))
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.3, 1.0)
	light.light_energy = 1.6
	light.omni_range = 3.5
	light.position = Vector3(0, 0.2, 0)
	add_child(light)
	var label := Label3D.new()
	label.text = "Witch's Brew"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 0.8, 0)
	label.font_size = 28
	label.pixel_size = 0.004
	label.modulate = Color(0.85, 0.65, 1.0)
	label.outline_size = 6
	add_child(label)
	_trail = CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark.albedo_color = Color(1.0, 0.5, 2.0)
	quad.material = spark
	_trail.mesh = quad
	_trail.amount = 30
	_trail.lifetime = 0.8
	_trail.local_coords = false
	_trail.direction = Vector3.UP
	_trail.spread = 60.0
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.6
	add_child(_trail)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_time += delta
	if not _landed:
		_vel.y -= FALL_GRAVITY * delta
		var from := global_position
		var to := from + _vel * delta
		var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to - Vector3(0, 0.3, 0), 1))
		_bottle.rotation.z += delta * 6.0
		if hit.is_empty():
			global_position = to
		else:
			_landed = true
			_ground_y = hit.position.y + 0.5
			global_position = hit.position + Vector3(0, 0.5, 0)
			_bottle.rotation = Vector3.ZERO
			_trail.emitting = false
			Sfx.play_at("land", global_position, -4.0)
		if global_position.y < -50.0:
			queue_free()
		return
	_bottle.rotation.y += delta * 2.0
	_bottle.position.y = sin(_time * 2.5) * 0.08
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		return
	var to_player := _player.global_position + Vector3(0, 1, 0) - global_position
	if to_player.length() < 4.0:
		global_position += to_player.normalized() * minf(to_player.length(), delta * 9.0)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	GameState.add_potion(&"witches_brew")
	Sfx.play("pickup")
	GameState.announce("caught a Witch's Brew! press 7 to drink... if you dare")
	queue_free()


func _add_mesh(mesh: Mesh, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	_bottle.add_child(mi)


func _sphere(r: float, h: float, mat: Material) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.material = mat
	return m


func _cyl(top: float, bottom: float, h: float, mat: Material) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.material = mat
	return m
