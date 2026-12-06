extends CharacterRig
## Animates a goblin: bow-legged waddle, flailing arms, floppy ears, a big
## telegraphed overhead club smash, flinches, and a panicked death flail.
## goblin.gd sets `chasing` / `dead` and calls attack(), hurt(), flash().

const SKIN := "res://shaders/characters/character_skin.gdshader"
const PROP := "res://shaders/characters/character_prop.gdshader"
const ACCESSORIES := ["pot", "shroom", "bog", "frost", "shadow", "ember", "golden"]

var chasing := false
var dead := false

var _phase := randf() * TAU
var _gait := 0.0
var _attack_t := 1.0
var _hurt_t := 1.0
var _scratch_t := 1.0
var _skin_material: ShaderMaterial
var _flash_materials: Array[ShaderMaterial] = []
var _seed := randf() * 100.0


func setup_materials() -> void:
	_skin_material = make_shader_material(SKIN, {"pore_scale": 200.0, "pore_strength": 0.5,
		"translucency": Color(0.5, 0.15, 0.08), "roughness": 0.55})
	materials["Skin"] = _skin_material
	materials["Bits"] = make_shader_material(PROP, {"roughness": 0.1, "specular": 0.8, "mask_glow": 1.2,
		"detail_strength": 0.0})
	materials["Cloth"] = make_shader_material(PROP, {"roughness": 0.95, "detail_scale": 180.0, "detail_strength": 0.7})
	materials["Club"] = make_shader_material(PROP, {"mask_metallic": 1.0, "mask_roughness": 0.45,
		"detail_scale": 60.0, "detail_strength": 0.9})
	materials["Acc_pot"] = make_shader_material(PROP, {"metallic": 0.7, "roughness": 0.5})
	materials["Acc_shroom"] = make_shader_material(PROP, {"glow": 0.25, "mask_glow": 2.0, "roughness": 0.5})
	materials["Acc_bog"] = make_shader_material(PROP, {"glow": 0.2, "roughness": 0.35})
	materials["Acc_frost"] = make_shader_material(PROP, {"glow": 0.8, "roughness": 0.05, "specular": 1.0})
	materials["Acc_shadow"] = make_shader_material(PROP, {"roughness": 0.95})
	materials["Acc_ember"] = make_shader_material(PROP, {"glow": 3.0})
	materials["Acc_golden"] = make_shader_material(PROP, {"metallic": 1.0, "roughness": 0.22})
	for key in materials:
		_flash_materials.append(materials[key])


func _ready() -> void:
	super._ready()
	for acc in ACCESSORIES:
		if meshes.has("Acc_" + acc):
			(meshes["Acc_" + acc] as Node3D).visible = false


## Each goblin gets its own copy of the skin material so it can have its own colour.
func set_skin(color: Color, metallic := 0.0) -> void:
	_skin_material = _skin_material.duplicate() as ShaderMaterial
	_flash_materials[0] = _skin_material
	_skin_material.set_shader_parameter("tint", color)
	_skin_material.set_shader_parameter("metallic_amount", metallic)
	if metallic > 0.0:
		_skin_material.set_shader_parameter("roughness", 0.3)
	(meshes["Skin"] as MeshInstance3D).material_override = _skin_material


func show_accessory(acc: String) -> void:
	if meshes.has("Acc_" + acc):
		(meshes["Acc_" + acc] as Node3D).visible = true


func attack() -> void:
	_attack_t = 0.0


func hurt() -> void:
	_hurt_t = 0.0
	kick_spring(&"ear_l", Vector2(0, -6.0))
	kick_spring(&"ear_r", Vector2(0, 6.0))


func flash(on: bool) -> void:
	for m in _flash_materials:
		m.set_shader_parameter("flash", 1.0 if on else 0.0)


func _process(delta: float) -> void:
	if skeleton == null:
		return
	time += delta
	var body := get_parent() as CharacterBody3D
	var vel := body.velocity if body else Vector3.ZERO
	feed_velocity(vel, delta)
	var hspeed := Vector2(vel.x, vel.z).length()
	_gait = lerpf(_gait, smooth01(hspeed / 2.5), 1.0 - exp(-8.0 * delta))
	_phase = fmod(_phase + hspeed * delta / 0.75 * TAU, TAU * 100.0)
	_attack_t = minf(_attack_t + delta / 0.6, 1.0)
	_hurt_t = minf(_hurt_t + delta / 0.35, 1.0)
	if _gait < 0.1 and _scratch_t >= 1.0 and randf() < delta * 0.08:
		_scratch_t = 0.0 # idle butt scratch, very important
	_scratch_t = minf(_scratch_t + delta / 2.5, 1.0)

	if dead:
		_pose_dead()
		return

	var s := sin(_phase)
	var c := cos(_phase)
	var g := _gait
	var hurt_c := strike_curve(_hurt_t)

	# attack: wind the club way up over the head, then SMASH
	var wind := 0.0
	var smash := 0.0
	if _attack_t < 1.0:
		wind = smooth01(_attack_t / 0.42) * (1.0 - smooth01((_attack_t - 0.42) / 0.1))
		smash = smooth01((_attack_t - 0.42) / 0.1) * (1.0 - smooth01((_attack_t - 0.6) / 0.4))

	# waddle: wide steps, rolling hips
	rot(&"Thigh_L", Vector3(s * 0.55 * g + 0.15, 0, -0.12 * g - 0.05))
	rot(&"Thigh_R", Vector3(-s * 0.55 * g + 0.15, 0, 0.12 * g + 0.05))
	rot(&"Shin_L", Vector3(-0.25 - 0.8 * g * maxf(0.0, c), 0, 0))
	rot(&"Shin_R", Vector3(-0.25 - 0.8 * g * maxf(0.0, -c), 0, 0))
	rot(&"Foot_L", Vector3(0.1 - s * 0.2 * g, 0, 0))
	rot(&"Foot_R", Vector3(0.1 + s * 0.2 * g, 0, 0))
	var bob := -absf(s) * 0.04 * g - 0.02 # always a bit crouched
	offset(&"Hips", Vector3(0, bob - smash * 0.05, 0))
	var breathe := sin(time * 2.2 + _seed)
	rot(&"Hips", Vector3(0, s * 0.18 * g, c * 0.16 * g))
	var lean := -0.12 * g - (0.15 if chasing else 0.0) + clampf(accel_local.z * 0.01, -0.12, 0.12)
	rot(&"Spine", Vector3(lean + wind * 0.25 - smash * 0.35 + hurt_c * 0.3, -s * 0.12 * g, -c * 0.08 * g))
	rot(&"Chest", Vector3(breathe * 0.04 + wind * 0.15 - smash * 0.2, -s * 0.1 * g - wind * 0.3 + smash * 0.25, 0))
	var look := (1.0 - g)
	var head_y := sin(time * 0.4 + _seed) * sin(time * 0.27 + _seed * 2.0) * 0.6 * look
	var sniff := maxf(0.0, sin(time * 0.6 + _seed)) * 0.15 * look
	rot(&"Neck", Vector3(-lean * 0.5 + sin(_phase * 2.0) * 0.06 * g, head_y * 0.4, 0))
	rot(&"Head", Vector3(-lean * 0.4 - sniff + hurt_c * 0.4 + wind * 0.2, head_y * 0.6, sin(time * 0.9 + _seed) * 0.08 * look))

	# arms: big swings, club arm does the attack
	var flail := 1.3 if chasing else 1.0
	var scratch := 0.0
	if _scratch_t < 1.0:
		scratch = smooth01(_scratch_t / 0.25) * (1.0 - smooth01((_scratch_t - 0.75) / 0.25))
	rot(&"UpperArm_L", Vector3(-s * 0.7 * g * flail - scratch * 0.9 + hurt_c * 0.6, 0,
		-0.15 - 0.2 * g - hurt_c * 0.5 + scratch * 0.3))
	rot(&"Forearm_L", Vector3(0.3 + 0.4 * g + scratch * (1.2 + sin(time * 18.0) * 0.25), 0, 0))
	rot(&"UpperArm_R", Vector3(s * 0.45 * g + wind * 2.9 - smash * 0.4 + hurt_c * 0.4, 0,
		0.12 + 0.1 * g + wind * 0.15))
	rot(&"Forearm_R", Vector3(0.25 + wind * 1.1 - smash * 0.3, 0, 0))
	rot(&"Hand_R", Vector3(wind * 0.4 - smash * 0.3, 0, 0))

	# floppy ears + loincloth
	var bounce := Vector2(bob * 10.0, 0)
	var el := spring(&"ear_l", sway_target(0.25, Vector2(-0.1 * g, -0.2 * g * absf(s)) + bounce * 0.3), delta, 70.0, 5.0)
	var er := spring(&"ear_r", sway_target(0.25, Vector2(-0.1 * g, 0.2 * g * absf(s)) + bounce * 0.3), delta, 70.0, 5.0)
	rot(&"Ear_L", Vector3(el.x * 0.6, el.y * 0.4, el.y + sin(time * 3.0 + _seed) * 0.04))
	rot(&"Ear_R", Vector3(er.x * 0.6, -er.y * 0.4, er.y - sin(time * 3.3 + _seed) * 0.04))
	var loin := spring(&"loin", sway_target(0.6, Vector2(maxf(s, 0.0) * 0.4 * g, 0)), delta, 60.0, 6.0)
	rot(&"Loin", Vector3(loin.x, 0, loin.y))


func _pose_dead() -> void:
	var f := sin(time * 30.0)
	rot(&"UpperArm_L", Vector3(2.6 + f * 0.3, 0, -0.6))
	rot(&"UpperArm_R", Vector3(2.6 - f * 0.3, 0, 0.6))
	rot(&"Thigh_L", Vector3(0.9 * f, 0, -0.3))
	rot(&"Thigh_R", Vector3(-0.9 * f, 0, 0.3))
	rot(&"Head", Vector3(0.5, 0, 0))
	rot(&"Ear_L", Vector3(0, 0, -0.6 + f * 0.3))
	rot(&"Ear_R", Vector3(0, 0, 0.6 - f * 0.3))
