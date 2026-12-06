@tool
extends Interactable
## A hammock between two posts. Press E to lie in it. Builds its own saggy
## cloth so you can change the length/sag in the Inspector.

@export var length := 3.2:
	set(v):
		length = v
		_rebuild()
@export var sag := 0.35:
	set(v):
		sag = v
		_rebuild()
@export var cloth_material: Material

var _time := 0.0
var _cloth: MeshInstance3D


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		prompt = "Chill in the hammock"
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _cloth == null:
		_cloth = MeshInstance3D.new()
		add_child(_cloth)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 16
	var width := 0.9
	for i in segments:
		var t0 := float(i) / segments
		var t1 := float(i + 1) / segments
		var p0 := _cloth_point(t0)
		var p1 := _cloth_point(t1)
		# Narrow at the ends, wide in the middle.
		var w0 := width * (0.25 + 0.75 * sin(t0 * PI))
		var w1 := width * (0.25 + 0.75 * sin(t1 * PI))
		var a := p0 + Vector3(-w0 * 0.5, 0, 0)
		var b := p0 + Vector3(w0 * 0.5, 0, 0)
		var c := p1 + Vector3(-w1 * 0.5, 0, 0)
		var d := p1 + Vector3(w1 * 0.5, 0, 0)
		for v in [[a, Vector2(0, t0)], [b, Vector2(1, t0)], [c, Vector2(0, t1)], [b, Vector2(1, t0)], [d, Vector2(1, t1)], [c, Vector2(0, t1)]]:
			st.set_uv(v[1])
			st.add_vertex(v[0])
	st.generate_normals()
	_cloth.mesh = st.commit()
	if cloth_material:
		_cloth.material_override = cloth_material


## A point along the cloth, t from 0 (one post) to 1 (the other). It hangs
## along Z between z = -length/2 and z = +length/2.
func _cloth_point(t: float) -> Vector3:
	return Vector3(0, 1.0 - sin(t * PI) * sag, lerpf(-length * 0.5, length * 0.5, t))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _cloth == null:
		return
	_time += delta
	_cloth.rotation.z = sin(_time * 0.9) * 0.05 # lazy sway


func interact(player: Node3D) -> void:
	super.interact(player)
	if player.has_method("enter_hammock"):
		player.enter_hammock(self, $LiePoint)
