@tool
extends Node3D
## Builds the whole landscape from code: rolling hills around the play area,
## a big snowy mountain, grass, rocks, glowing mushrooms, flowers and a pine
## forest on the hills. It runs in the editor too (that's what @tool does), so
## you can see it while placing stuff.
##
## Tweak the numbers in the Inspector, then click "Regenerate" to rebuild.
## Same seed = same world every time. Change the seed for a different one.

@export_tool_button("Regenerate") var regenerate_button = generate

@export_group("Shape")
@export var world_seed := 1337
## Total width of the land in meters.
@export var size := 240.0
## Distance between ground points. Smaller = smoother but heavier.
@export var cell_size := 2.0
## How far from the middle the ground stays flat (that's where you fight).
@export var play_radius := 40.0
@export var hill_height := 26.0
@export var mountain_height := 62.0

@export_group("Stuff on the ground")
## Grass only grows inside this square (half width), where the player can go.
@export var grass_area := 37.0
## Lower = more grass = prettier but heavier.
@export var grass_spacing := 0.7
@export var rock_count := 70
@export var mushroom_clusters := 28
@export var mushroom_lights := 7
@export var flower_count := 700
@export var magic_flower_count := 160
@export var forest_tree_count := 380

@export_group("Wizard tower site")
## (x, z, radius, height): a flat ledge cut into the mountain for the tower.
@export var tower_site := Vector4(60, -52, 14, 18)
## The road down from the tower: points of (x, z, height), top to bottom.
@export var path_points: Array[Vector3] = [
	Vector3(52, -43, 18), Vector3(60, -33, 13.5), Vector3(54, -20, 7.5), Vector3(44, -28, 3), Vector3(35, -26, 0)]
@export var path_width := 3.2
## Big gnarled hero trees: (x, z, scale).
@export var gnarled_trees: Array[Vector3] = []

## Circles (x, z, radius) where no grass/flowers/rocks spawn, like inside the tower.
@export var keep_clear: Array[Vector3] = [
	Vector3(-14, -14, 3.8), # ruined tower
	Vector3(12, -8, 1.8), # altar
	Vector3(0, 12, 2.5), # player spawn
]

const CHUNK_CELLS := 20
const GRASS_CHUNK := 12.0

var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	generate()


func generate() -> void:
	for child in get_children():
		child.queue_free()
	_noise.seed = world_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.012
	_noise.fractal_octaves = 4
	_detail.seed = world_seed + 1
	_detail.frequency = 0.15
	_rng.seed = world_seed

	_build_ground()
	_scatter_grass()
	_scatter_rocks()
	_scatter_mushrooms()
	_scatter_flowers()
	_scatter_forest()


## Height of the ground at any spot. Other scripts can call this too.
func height_at(x: float, z: float) -> float:
	var h := _base_height(x, z)
	# the road down from the tower
	var road := _road(x, z)
	h = lerpf(h, road.y, road.x)
	# the flat ledge the tower stands on, cut into the mountain
	var d := Vector2(x - tower_site.x, z - tower_site.y).length()
	var ledge := 1.0 - smoothstep(tower_site.z, tower_site.z + 9.0, d)
	h = lerpf(h, tower_site.w, ledge)
	return h


## 0..1 how much of the road is at this spot (for the ground colour, and to
## keep rocks and trees off it).
func path_mask(x: float, z: float) -> float:
	var d := Vector2(x - tower_site.x, z - tower_site.y).length()
	if d < tower_site.z - 1.0:
		return 0.0
	return _road(x, z).x


## Returns (blend, height) of the road at this spot.
func _road(x: float, z: float) -> Vector2:
	var best := 1e9
	var best_h := 0.0
	var p := Vector2(x, z)
	for i in path_points.size() - 1:
		var a := Vector2(path_points[i].x, path_points[i].y)
		var b := Vector2(path_points[i + 1].x, path_points[i + 1].y)
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var dist := p.distance_to(a + ab * t)
		if dist < best:
			best = dist
			best_h = lerpf(path_points[i].z, path_points[i + 1].z, t)
	return Vector2(1.0 - smoothstep(path_width * 0.5, path_width * 0.5 + 3.0, best), best_h)


func _base_height(x: float, z: float) -> float:
	var dist := Vector2(x, z).length()
	var hills := smoothstep(play_radius + 4.0, play_radius + 35.0, dist)
	# A valley behind the boss gate (north), for where the story goes next.
	var valley := (1.0 - smoothstep(5.0, 14.0, absf(x))) * smoothstep(-36.0, -50.0, z)
	var n := _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var h := hills * (5.0 + n * hill_height) * (1.0 - valley * 0.8)
	# The big mountain (north-east) and a smaller one (north-west).
	var m1 := Vector2(x - 75.0, z + 85.0).length()
	h += pow(maxf(0.0, 1.0 - m1 / 60.0), 1.5) * mountain_height * (0.8 + 0.4 * n)
	var m2 := Vector2(x + 85.0, z + 60.0).length()
	h += pow(maxf(0.0, 1.0 - m2 / 45.0), 1.5) * mountain_height * 0.6 * (0.8 + 0.4 * n)
	# Tiny bumps in the play area. They only ever go up, so props never float.
	h += (1.0 - hills) * maxf(0.0, _detail.get_noise_2d(x, z)) * 0.3
	return h


func _normal_at(x: float, z: float) -> Vector3:
	var e := cell_size
	return Vector3(height_at(x - e, z) - height_at(x + e, z), 2.0 * e,
		height_at(x, z - e) - height_at(x, z + e)).normalized()


func _near_tower(x: float, z: float, extra: float) -> bool:
	return Vector2(x - tower_site.x, z - tower_site.y).length() < tower_site.z + extra


func _is_clear(x: float, z: float) -> bool:
	for c in keep_clear:
		if Vector2(x - c.x, z - c.y).length() < c.z:
			return false
	return path_mask(x, z) < 0.3


# ---------------------------------------------------------------- ground ----

## The ground is cut into chunks so the camera can skip the ones it can't see,
## and so each chunk only gets lit by the lights near it.
func _build_ground() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/terrain.gdshader")
	var chunk_size := CHUNK_CELLS * cell_size
	var chunks := int(ceil(size / chunk_size))
	var start := -chunks * chunk_size * 0.5
	for cx in chunks:
		for cz in chunks:
			var ox := start + cx * chunk_size
			var oz := start + cz * chunk_size
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in CHUNK_CELLS + 1:
				for j in CHUNK_CELLS + 1:
					var x := ox + i * cell_size
					var z := oz + j * cell_size
					st.set_normal(_normal_at(x, z))
					st.set_color(Color(path_mask(x, z), 0.0, 0.0))
					st.set_uv(Vector2(x, z) * 0.1)
					st.add_vertex(Vector3(x, height_at(x, z), z))
			var row := CHUNK_CELLS + 1
			for i in CHUNK_CELLS:
				for j in CHUNK_CELLS:
					var a := i * row + j # (x, z)
					var b := (i + 1) * row + j # (x+1, z)
					var c := i * row + j + 1 # (x, z+1)
					var d := (i + 1) * row + j + 1 # (x+1, z+1)
					st.add_index(a)
					st.add_index(b)
					st.add_index(c)
					st.add_index(b)
					st.add_index(d)
					st.add_index(c)
			var mesh := st.commit()

			var body := StaticBody3D.new()
			body.name = "GroundChunk_%d_%d" % [cx, cz]
			add_child(body)
			var mesh_instance := MeshInstance3D.new()
			mesh_instance.mesh = mesh
			mesh_instance.material_override = material
			body.add_child(mesh_instance)
			var shape := mesh.create_trimesh_shape()
			shape.backface_collision = true
			var collision := CollisionShape3D.new()
			collision.shape = shape
			body.add_child(collision)


# ----------------------------------------------------------------- grass ----

## A clump of curved, tapered grass blades. UV.y goes 0 (root) to 1 (tip).
func _make_grass_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 9:
		var angle := rng.randf() * TAU
		var base := Vector3(cos(angle), 0.0, sin(angle)) * rng.randf() * 0.2
		var facing := rng.randf() * TAU
		var side := Vector3(cos(facing), 0.0, sin(facing))
		var width := 0.022 + rng.randf() * 0.018
		var height := 0.28 + rng.randf() * 0.45
		var lean_dir := Vector3(cos(angle), 0.0, sin(angle))
		var lean := 0.2 + rng.randf() * 0.35
		var segs := 3
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for k in segs + 1:
			var t := float(k) / segs
			# bends over more toward the tip
			var center := base + lean_dir * height * lean * t * t + Vector3(0.0, height * t, 0.0)
			var w := width * (1.0 - t * 0.92)
			var l := center - side * w
			var r := center + side * w
			if k > 0:
				var t0 := float(k - 1) / segs
				for v in [[prev_l, t0], [prev_r, t0], [r, t], [prev_l, t0], [r, t], [l, t]]:
					st.set_uv(Vector2(0.0, v[1]))
					st.add_vertex(v[0])
			prev_l = l
			prev_r = r
	return st.commit()


func _scatter_grass() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/grass.gdshader")
	var mesh := _make_grass_mesh()
	var areas := [Vector3(0.0, 0.0, grass_area), Vector3(tower_site.x, tower_site.y, tower_site.z + 4.0)]
	for area in areas:
		_grass_area(mesh, material, area)


## Fills a square (centre x, centre z, half width) with grass chunks.
func _grass_area(mesh: Mesh, material: Material, area: Vector3) -> void:
	var half := area.z
	var chunks := int(ceil(half * 2.0 / GRASS_CHUNK))
	for cx in chunks:
		for cz in chunks:
			var xforms: Array[Transform3D] = []
			var colors: Array[Color] = []
			var x0 := area.x - half + cx * GRASS_CHUNK
			var z0 := area.y - half + cz * GRASS_CHUNK
			var x := x0
			while x < x0 + GRASS_CHUNK:
				var z := z0
				while z < z0 + GRASS_CHUNK:
					var px := x + _rng.randf_range(-0.45, 0.45) * grass_spacing
					var pz := z + _rng.randf_range(-0.45, 0.45) * grass_spacing
					# Patchy: skip some spots so it's not a perfect carpet.
					if _is_clear(px, pz) and _detail.get_noise_2d(px * 0.4, pz * 0.4) > -0.45:
						var s := _rng.randf_range(0.7, 1.4)
						var xf_basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.3), s))
						xforms.append(Transform3D(xf_basis, Vector3(px, height_at(px, pz), pz)))
						var shade := _rng.randf_range(0.75, 1.15)
						colors.append(Color(shade, shade * _rng.randf_range(0.95, 1.1), shade))
					z += grass_spacing
				x += grass_spacing
			if xforms.is_empty():
				continue
			var mmi := _make_multimesh(mesh, xforms, colors, "Grass_%d_%d_%d" % [int(area.x), cx, cz])
			mmi.material_override = material
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 55.0
			mmi.visibility_range_end_margin = 5.0


func _make_multimesh(mesh: Mesh, xforms: Array[Transform3D], colors: Array[Color], node_name: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	add_child(mmi)
	return mmi


# ----------------------------------------------------------------- rocks ----

## Loads the meshes out of one of the sculpted .glb files in res://models/nature.
func _glb_meshes(path: String) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("missing " + path)
		return out
	var root := scene.instantiate()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		out.append((node as MeshInstance3D).mesh)
	root.free()
	return out


func _scatter_rocks() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/rock.gdshader")
	var meshes := _glb_meshes("res://models/nature/rocks.glb")
	if meshes.is_empty():
		return
	var all_xforms: Array[Transform3D] = []
	var all_colors: Array[Color] = []
	var placed := 0
	var tries := 0
	while placed < rock_count and tries < rock_count * 12:
		tries += 1
		var x: float
		var z: float
		if placed % 3 == 2:
			# some out on the hills and mountainside, bigger
			var a := _rng.randf() * TAU
			var dist := _rng.randf_range(play_radius + 4.0, size * 0.42)
			x = cos(a) * dist
			z = sin(a) * dist
		else:
			x = _rng.randf_range(-36.0, 36.0)
			z = _rng.randf_range(-36.0, 36.0)
		if not _is_clear(x, z) or (placed % 3 == 2 and _near_tower(x, z, 2.0)):
			continue
		var s := _rng.randf_range(0.3, 1.0)
		s = s * s * 1.6 + 0.15 # mostly small rocks, a few chonky ones
		if placed % 3 == 2:
			s *= 2.2
		var n := _normal_at(x, z)
		var up := n.lerp(Vector3.UP, 0.5).normalized()
		var xf_basis := Basis(Vector3.UP, _rng.randf() * TAU)
		xf_basis = Basis(Quaternion(Vector3.UP, up)) * xf_basis
		xf_basis = xf_basis.scaled(Vector3(s, s * _rng.randf_range(0.7, 1.2), s))
		var pos := Vector3(x, height_at(x, z) - s * 0.12, z)
		all_xforms.append(Transform3D(xf_basis, pos))
		all_colors.append(Color.from_hsv(0.7, 0.05, _rng.randf_range(0.85, 1.1)))
		if s > 0.9:
			# Big rocks are solid.
			var body := StaticBody3D.new()
			body.position = pos + Vector3(0, s * 0.4, 0)
			var collision := CollisionShape3D.new()
			var shape := SphereShape3D.new()
			shape.radius = s * 0.75
			collision.shape = shape
			body.add_child(collision)
			add_child(body)
		placed += 1
	for k in meshes.size():
		var xs: Array[Transform3D] = []
		var cs: Array[Color] = []
		for i in range(k, all_xforms.size(), meshes.size()):
			xs.append(all_xforms[i])
			cs.append(all_colors[i])
		var mmi := _make_multimesh(meshes[k], xs, cs, "Rocks%d" % k)
		mmi.material_override = material
		mmi.visibility_range_end = 140.0


# ------------------------------------------------------------- mushrooms ----

func _make_mushroom_mesh() -> ArrayMesh:
	var stem_material := StandardMaterial3D.new()
	stem_material.albedo_color = Color(0.85, 0.82, 0.9)
	stem_material.emission_enabled = true
	stem_material.emission = Color(0.5, 0.45, 0.7)
	stem_material.emission_energy_multiplier = 0.4
	var cap_material := ShaderMaterial.new()
	cap_material.shader = preload("res://shaders/mushroom_cap.gdshader")

	var stem := CylinderMesh.new()
	stem.top_radius = 0.045
	stem.bottom_radius = 0.065
	stem.height = 0.32
	stem.radial_segments = 8
	stem.rings = 1
	var cap := SphereMesh.new()
	cap.radius = 0.17
	cap.height = 0.2
	cap.radial_segments = 14
	cap.rings = 7

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _offset_arrays(stem.get_mesh_arrays(), Vector3(0.0, 0.16, 0.0)))
	mesh.surface_set_material(0, stem_material)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _offset_arrays(cap.get_mesh_arrays(), Vector3(0.0, 0.33, 0.0)))
	mesh.surface_set_material(1, cap_material)
	return mesh


func _offset_arrays(arrays: Array, offset: Vector3) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] += offset
	arrays[Mesh.ARRAY_VERTEX] = verts
	return arrays


func _scatter_mushrooms() -> void:
	var palette := [
		Color(1.0, 0.25, 0.75), # pink
		Color(0.3, 1.0, 0.4), # green
		Color(0.3, 0.6, 1.0), # blue
		Color(0.7, 0.3, 1.0), # purple
	]
	var xforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var lights_left := mushroom_lights
	for cluster in mushroom_clusters:
		var cx := _rng.randf_range(-35.0, 35.0)
		var cz := _rng.randf_range(-35.0, 35.0)
		if not _is_clear(cx, cz):
			continue
		var color: Color = palette[_rng.randi() % palette.size()]
		var count := _rng.randi_range(3, 8)
		for i in count:
			var x := cx + _rng.randf_range(-1.2, 1.2)
			var z := cz + _rng.randf_range(-1.2, 1.2)
			var s := _rng.randf_range(0.6, 1.8)
			if i == 0 and _rng.randf() < 0.35:
				s = _rng.randf_range(3.0, 5.0) # a big boi
			var tilt_axis := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)) + Vector3(0.01, 0.0, 0.0)
			var tilt := Basis(tilt_axis.normalized(), _rng.randf_range(0.0, 0.2))
			var xf_basis := (tilt * Basis(Vector3.UP, _rng.randf() * TAU)).scaled(Vector3.ONE * s)
			xforms.append(Transform3D(xf_basis, Vector3(x, height_at(x, z), z)))
			var shift := _rng.randf_range(0.85, 1.15)
			colors.append(Color(color.r * shift, color.g * shift, color.b * shift))
		if lights_left > 0:
			lights_left -= 1
			var light := OmniLight3D.new()
			light.name = "MushroomGlow%d" % lights_left
			light.light_color = color
			light.light_energy = 1.3
			light.omni_range = 5.0
			light.position = Vector3(cx, height_at(cx, cz) + 0.8, cz)
			add_child(light)
	var mmi := _make_multimesh(_make_mushroom_mesh(), xforms, colors, "Mushrooms")
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --------------------------------------------------------------- flowers ----

func _make_flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := 0.25
	# Stem: two crossed thin triangles. UV.x = 0 means "stem".
	for side in [Vector3(0.012, 0, 0), Vector3(0, 0, 0.012)]:
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(-side)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(side)
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(Vector3(0, top, 0))
	# Petals: five little diamonds around the top. UV.x = 1 means "petal".
	var center := Vector3(0, top, 0)
	for p in 5:
		var a := p * TAU / 5.0
		var tip := center + Vector3(cos(a) * 0.085, 0.02, sin(a) * 0.085)
		var left := center + Vector3(cos(a - 0.45) * 0.045, 0.012, sin(a - 0.45) * 0.045)
		var right := center + Vector3(cos(a + 0.45) * 0.045, 0.012, sin(a + 0.45) * 0.045)
		for v in [center, left, tip, center, tip, right]:
			st.set_uv(Vector2(1.0, 1.0))
			st.add_vertex(v)
	# Middle bit. UV.x = 0.5 means "center".
	for p in 5:
		var a := p * TAU / 5.0
		var b := (p + 1) * TAU / 5.0
		for v in [center + Vector3(0, 0.02, 0), center + Vector3(cos(a) * 0.022, 0.018, sin(a) * 0.022), center + Vector3(cos(b) * 0.022, 0.018, sin(b) * 0.022)]:
			st.set_uv(Vector2(0.5, 1.0))
			st.add_vertex(v)
	return st.commit()


func _scatter_flowers() -> void:
	var mesh := _make_flower_mesh()
	var regular := [Color(0.95, 0.95, 1.0), Color(1.0, 0.85, 0.3), Color(0.85, 0.25, 0.3), Color(0.5, 0.65, 1.0)]
	var magic := [Color(0.3, 1.0, 1.0), Color(0.8, 0.4, 1.0), Color(1.0, 0.8, 0.3), Color(1.0, 0.35, 0.8)]
	_flower_field(mesh, flower_count, regular, 0.0, 1.0, "Flowers")
	_flower_field(mesh, magic_flower_count, magic, 3.0, 1.7, "MagicFlowers")


func _flower_field(mesh: Mesh, count: int, palette: Array, glow: float, flower_scale: float, node_name: String) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/flower.gdshader")
	material.set_shader_parameter("glow", glow)
	var xforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	# Flowers grow in little patches, not evenly everywhere.
	var patches := maxi(int(count / 12.0), 1)
	for p in patches:
		var px := _rng.randf_range(-35.0, 35.0)
		var pz := _rng.randf_range(-35.0, 35.0)
		var color: Color = palette[_rng.randi() % palette.size()]
		for i in 12:
			var x := px + _rng.randf_range(-2.0, 2.0)
			var z := pz + _rng.randf_range(-2.0, 2.0)
			if not _is_clear(x, z):
				continue
			var s := flower_scale * _rng.randf_range(0.7, 1.3)
			var xf_basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s)
			xforms.append(Transform3D(xf_basis, Vector3(x, height_at(x, z), z)))
			colors.append(color)
	var mmi := _make_multimesh(mesh, xforms, colors, node_name)
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 60.0


# ---------------------------------------------------------------- forest ----

func _scatter_forest() -> void:
	var meshes := _glb_meshes("res://models/nature/pines.glb")
	var tree_material := ShaderMaterial.new()
	tree_material.shader = preload("res://shaders/tree.gdshader")
	var xforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var tries := 0
	while xforms.size() < forest_tree_count and tries < forest_tree_count * 8:
		tries += 1
		var angle := _rng.randf() * TAU
		var dist := _rng.randf_range(play_radius + 6.0, size * 0.5 - 8.0)
		var x := cos(angle) * dist
		var z := sin(angle) * dist
		var h := height_at(x, z)
		if h > 34.0 or _normal_at(x, z).y < 0.8:
			continue # no trees on cliffs or up in the snow
		if not _is_clear(x, z) or _near_tower(x, z, 3.0):
			continue
		var s := _rng.randf_range(1.0, 2.0)
		var xf_basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.85, 1.25), s))
		xforms.append(Transform3D(xf_basis, Vector3(x, h - 0.2, z)))
		colors.append(Color.from_hsv(_rng.randf_range(0.38, 0.5), 0.3, _rng.randf_range(0.75, 1.15)))
	if meshes.is_empty():
		return
	# split between the pine variants
	for k in meshes.size():
		var xs: Array[Transform3D] = []
		var cs: Array[Color] = []
		for i in range(k, xforms.size(), meshes.size()):
			xs.append(xforms[i])
			cs.append(colors[i])
		var mmi := _make_multimesh(meshes[k], xs, cs, "Forest%d" % k)
		mmi.material_override = tree_material
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place_gnarled_trees(tree_material)


## The big twisted hero trees, each one solid.
func _place_gnarled_trees(material: Material) -> void:
	var meshes := _glb_meshes("res://models/nature/gnarled_trees.glb")
	if meshes.is_empty():
		return
	for i in gnarled_trees.size():
		var t := gnarled_trees[i]
		var body := StaticBody3D.new()
		body.name = "GnarledTree%d" % i
		body.transform = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * t.z),
			Vector3(t.x, height_at(t.x, t.y) - 0.2, t.y))
		add_child(body)
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[i % meshes.size()]
		mi.material_override = material
		body.add_child(mi)
		var shape := CylinderShape3D.new()
		shape.radius = 0.55
		shape.height = 4.0
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = Vector3(0, 2.0, 0)
		body.add_child(collision)
		# a faint glow from the fungus
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.3, 0.85, 1.0)
		glow.light_energy = 0.6
		glow.omni_range = 4.0
		glow.position = Vector3(0.6, 1.8, 0)
		body.add_child(glow)
