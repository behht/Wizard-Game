extends Area3D
## A rare ingredient dropped by a special goblin. Floats, spins, glows,
## and flies to you when you get close.

var ingredient: StringName = &"glowcap_spore"

var _time := randf() * 10.0
var _gem: MeshInstance3D
var _base_y := 0.0
var _player: Node3D


func _ready() -> void:
	var info: Dictionary = Items.INGREDIENTS[ingredient]
	var color: Color = info["color"]
	collision_layer = 0
	collision_mask = 2 # player
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.0
	var gem_mesh := SphereMesh.new() # 4 sides + 2 rings = a diamond shape
	gem_mesh.radius = 0.18
	gem_mesh.height = 0.5
	gem_mesh.radial_segments = 4
	gem_mesh.rings = 2
	gem_mesh.material = material
	_gem = MeshInstance3D.new()
	_gem.mesh = gem_mesh
	add_child(_gem)

	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 3.0
	add_child(light)

	var label := Label3D.new()
	label.text = info["name"]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 0.55, 0)
	label.font_size = 28
	label.pixel_size = 0.004
	label.modulate = color.lightened(0.3)
	label.outline_size = 6
	add_child(label)

	_base_y = position.y + 0.6
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	_gem.rotation.y += delta * 2.5
	_gem.position.y = sin(_time * 2.5) * 0.1
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		position.y = lerpf(position.y, _base_y, 1.0 - exp(-4.0 * delta))
		return
	var to_player := _player.global_position + Vector3(0, 1, 0) - global_position
	if to_player.length() < 4.0: # magnet
		global_position += to_player.normalized() * minf(to_player.length(), delta * 9.0)
	else:
		position.y = lerpf(position.y, _base_y, 1.0 - exp(-4.0 * delta))


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	GameState.add_ingredient(ingredient)
	Sfx.play("pickup")
	GameState.announce("got %s!" % Items.INGREDIENTS[ingredient]["name"])
	queue_free()
