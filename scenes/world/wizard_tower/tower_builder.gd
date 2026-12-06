@tool
extends Node3D
## Builds the curvy parts of the wizard tower from code: the spiral ramps up
## the inside wall and the floors (each with a hole where a ramp comes up).
## Everything else in the tower is regular nodes you can move around in the editor.
##
## Angles go around the tower: 0 = the front door, 90 = the tower's right side.

@export var inner_radius := 4.2
@export var floor_thickness := 0.3
## Each ramp: (start angle, end angle, start height, end height). Angles are in
## degrees and can go past 360 for ramps that wrap around more than once.
@export var ramps: Array[Vector4] = [Vector4(40, 295, 0.6, 5.2)]
## Each floor: (height, hole start angle, hole end angle). The hole is the
## gap in the outer ring where a ramp comes up through the floor.
@export var floors: Array[Vector3] = [Vector3(5.2, 150, 295)]
@export var ramp_inner_radius := 2.75
@export var ramp_thickness := 0.25
@export var wood_material: Material
@export var flicker_lights: Array[OmniLight3D] = []

var _time := 0.0
var _flicker_base: Array[float] = []


func _ready() -> void:
	_build()
	for light in flicker_lights:
		_flicker_base.append(light.light_energy if light else 0.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	for i in flicker_lights.size():
		var light := flicker_lights[i]
		if light:
			light.light_energy = _flicker_base[i] * (0.85 + 0.15 * sin(_time * 9.0 + i * 3.0) * sin(_time * 5.3 + i))


func _point(angle_deg: float, radius: float, y: float) -> Vector3:
	var a := deg_to_rad(angle_deg)
	return Vector3(sin(a) * radius, y, cos(a) * radius)


func _build() -> void:
	for child in get_children():
		if child.has_meta("generated"):
			child.queue_free()
	for i in ramps.size():
		_add_generated("SpiralRamp%d" % i, _ramp_mesh(ramps[i]))
	for i in floors.size():
		_add_generated("Floor%d" % i, _floor_mesh(floors[i]))


func _add_generated(node_name: String, mesh: ArrayMesh) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.set_meta("generated", true)
	add_child(body)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	if wood_material:
		mesh_instance.material_override = wood_material
	body.add_child(mesh_instance)
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)


## Adds a 4-sided face. Points go around the edge; "outward" says which way the
## face should point so the triangles end up facing the right side.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, uv_a := Vector2.ZERO, uv_c := Vector2.ONE) -> void:
	var tris := [[a, b, c], [a, c, d]]
	var uvs := [[uv_a, Vector2(uv_c.x, uv_a.y), uv_c], [uv_a, uv_c, Vector2(uv_a.x, uv_c.y)]]
	for t in 2:
		var p: Array = tris[t]
		var u: Array = uvs[t]
		var normal: Vector3 = (p[0] - p[2]).cross(p[0] - p[1])
		var order := [0, 1, 2] if normal.dot(outward) >= 0.0 else [0, 2, 1]
		for i in order:
			st.set_uv(u[i])
			st.add_vertex(p[i])


func _ramp_mesh(ramp: Vector4) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ramp_start_angle := ramp.x
	var ramp_end_angle := ramp.y
	var ground_floor_y := ramp.z
	var segments := maxi(8, int(absf(ramp.y - ramp.x) / 4.0))
	var r0 := ramp_inner_radius
	var r1 := inner_radius - 0.02
	var rise := ramp.w - ramp.z
	for i in segments:
		var t0 := float(i) / segments
		var t1 := float(i + 1) / segments
		var a0 := lerpf(ramp_start_angle, ramp_end_angle, t0)
		var a1 := lerpf(ramp_start_angle, ramp_end_angle, t1)
		var y0 := ground_floor_y + rise * t0
		var y1 := ground_floor_y + rise * t1
		var b0 := maxf(y0 - ramp_thickness, ground_floor_y - 0.05)
		var b1 := maxf(y1 - ramp_thickness, ground_floor_y - 0.05)
		var mid := _point((a0 + a1) * 0.5, 1.0, 0.0)
		# top (the part you walk on)
		var u0 := t0 * segments / 8.0
		var u1 := t1 * segments / 8.0
		_quad(st, _point(a0, r0, y0), _point(a0, r1, y0), _point(a1, r1, y1), _point(a1, r0, y1), Vector3.UP, Vector2(u0, 0), Vector2(u1, 1))
		# underside
		_quad(st, _point(a0, r0, b0), _point(a0, r1, b0), _point(a1, r1, b1), _point(a1, r0, b1), Vector3.DOWN, Vector2(u0, 0), Vector2(u1, 1))
		# inner edge (facing the middle of the tower)
		_quad(st, _point(a0, r0, b0), _point(a0, r0, y0), _point(a1, r0, y1), _point(a1, r0, b1), -mid, Vector2(u0, 0), Vector2(u1, 0.1))
	st.generate_normals()
	return st.commit()


var _hole := Vector2(150.0, 295.0)


func _in_hole(angle_deg: float) -> bool:
	var a := fposmod(angle_deg, 360.0)
	var from := fposmod(_hole.x, 360.0)
	var to := from + (_hole.y - _hole.x)
	return (a > from and a < to) or (a + 360.0 > from and a + 360.0 < to)


func _floor_mesh(floor_def: Vector3) -> ArrayMesh:
	_hole = Vector2(floor_def.y, floor_def.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var top := floor_def.x
	var bottom := floor_def.x - floor_thickness
	var hole_r := ramp_inner_radius - 0.15
	var segments := 72
	for i in segments:
		var a0 := i * 360.0 / segments
		var a1 := (i + 1) * 360.0 / segments
		var mid_angle := (a0 + a1) * 0.5
		var outward := _point(mid_angle, 1.0, 0.0)
		# Middle disc (always there).
		for y in [top, bottom]:
			var up := Vector3.UP if y == top else Vector3.DOWN
			var c := Vector3(0, y, 0)
			var p0 := _point(a0, hole_r, y)
			var p1 := _point(a1, hole_r, y)
			var tri := [c, p0, p1]
			var n: Vector3 = (tri[0] - tri[2]).cross(tri[0] - tri[1])
			if n.dot(up) < 0.0:
				tri = [c, p1, p0]
			for v in tri:
				st.set_uv(Vector2(v.x, v.z) * 0.3)
				st.add_vertex(v)
		if _in_hole(mid_angle):
			# Edge of the hole, so it doesn't look paper thin.
			_quad(st, _point(a0, hole_r, bottom), _point(a0, hole_r, top), _point(a1, hole_r, top), _point(a1, hole_r, bottom), outward)
			continue
		# Outer ring.
		var r1 := inner_radius - 0.02
		_quad(st, _point(a0, hole_r, top), _point(a0, r1, top), _point(a1, r1, top), _point(a1, hole_r, top), Vector3.UP)
		_quad(st, _point(a0, hole_r, bottom), _point(a0, r1, bottom), _point(a1, r1, bottom), _point(a1, hole_r, bottom), Vector3.DOWN)
		# Side walls where the hole starts and ends.
		if _in_hole(a1 + 0.01) and not _in_hole(a0 + 0.01):
			_quad(st, _point(a1, hole_r, bottom), _point(a1, hole_r, top), _point(a1, r1, top), _point(a1, r1, bottom), _point(a1 + 90.0, 1.0, 0.0))
		if _in_hole(a0 - 0.01) and not _in_hole(a1 - 0.01):
			_quad(st, _point(a0, hole_r, bottom), _point(a0, hole_r, top), _point(a0, r1, top), _point(a0, r1, bottom), _point(a0 - 90.0, 1.0, 0.0))
	st.generate_normals()
	return st.commit()
