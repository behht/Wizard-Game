extends CharacterRig
## Animates the wizard model. The player script sets the state fields and
## calls cast(), throw(), hurt() and land(); everything else (walk cycle,
## breathing, beard and hat physics, robe swish) happens here every frame.

const SKIN := "res://shaders/characters/character_skin.gdshader"
const CLOTH := "res://shaders/characters/character_cloth.gdshader"
const HAIR := "res://shaders/characters/character_hair.gdshader"
const PROP := "res://shaders/characters/character_prop.gdshader"
## Where the crystal sits relative to the right hand bone (from the sculpt).
const CRYSTAL_OFFSET := Vector3(0.018, 1.03, -0.072)

var grounded := true
var vertical_speed := 0.0
var sprinting := false
var charging := 0.0 # 0..1 while charging the Arcane Bolt
var lying := false
var drunk := 0.0 # 0..1, how wobbly we are

var staff_tip: Marker3D
var throw_hand: Marker3D
var crystal_light: OmniLight3D

var _phase := 0.0
var _gait := 0.0
var _run := 0.0
var _air := 0.0
var _charge_w := 0.0
var _cast_t := 1.0
var _throw_t := 1.0
var _hurt_t := 1.0
var _land := 0.0
var _land_vel := 0.0
var _idle_time := 0.0
var _fidget_t := 1.0
var _crystal_material: ShaderMaterial


func setup_materials() -> void:
	materials["Robe"] = make_shader_material(CLOTH, {"sheen_color": Color(0.55, 0.42, 1.0), "sheen": 0.4})
	materials["Hat"] = make_shader_material(CLOTH, {"use_trim": false, "sheen": 0.35})
	materials["Skin"] = make_shader_material(SKIN, {"pore_scale": 300.0})
	materials["Hair"] = make_shader_material(HAIR)
	materials["Eyes"] = make_shader_material(PROP, {"roughness": 0.05, "specular": 0.9, "detail_strength": 0.0})
	materials["Gear"] = make_shader_material(PROP, {"mask_metallic": 1.0, "roughness": 0.65})
	materials["Staff"] = make_shader_material(PROP, {"detail_scale": 50.0, "detail_strength": 0.9, "roughness": 0.85})
	_crystal_material = make_shader_material(PROP, {"glow": 2.2, "roughness": 0.05, "specular": 1.0,
		"detail_strength": 0.0})
	materials["Crystal"] = _crystal_material


func _ready() -> void:
	super._ready()
	var hand := BoneAttachment3D.new()
	hand.bone_name = "Hand_R"
	skeleton.add_child(hand)
	staff_tip = Marker3D.new()
	staff_tip.name = "StaffTip"
	staff_tip.position = CRYSTAL_OFFSET + Vector3(0, 0.03, 0)
	hand.add_child(staff_tip)
	crystal_light = OmniLight3D.new()
	crystal_light.light_color = Color(0.4, 0.7, 1.0)
	crystal_light.light_energy = 1.0
	crystal_light.omni_range = 4.0
	crystal_light.position = CRYSTAL_OFFSET
	hand.add_child(crystal_light)
	var left := BoneAttachment3D.new()
	left.bone_name = "Hand_L"
	skeleton.add_child(left)
	throw_hand = Marker3D.new()
	throw_hand.position = Vector3(-0.01, -0.08, -0.03)
	left.add_child(throw_hand)
	_add_sparkles(hand)


## Purple magic sparkles drifting off the wizard and his crystal.
func _add_sparkles(hand: Node3D) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.03, 0.03)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(0.8, 0.6, 1.0, 0.0), Color(0.85, 0.6, 1.0, 1.0), Color(0.5, 0.4, 1.0, 0.0)])
	for i in 2:
		var p := CPUParticles3D.new()
		p.mesh = quad
		p.color_ramp = fade
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.direction = Vector3.UP
		p.spread = 180.0
		p.gravity = Vector3(0, 0.15, 0)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.4
		if i == 0: # around the crystal
			p.amount = 16
			p.lifetime = 1.2
			p.emission_sphere_radius = 0.08
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.25
			p.position = CRYSTAL_OFFSET
			hand.add_child(p)
		else: # lazily around the whole wizard
			p.amount = 14
			p.lifetime = 2.2
			p.emission_sphere_radius = 0.6
			p.initial_velocity_min = 0.02
			p.initial_velocity_max = 0.12
			p.position = Vector3(0, 1.0, 0)
			add_child(p)


func cast() -> void:
	_cast_t = 0.0


func throw() -> void:
	_throw_t = 0.0


func hurt() -> void:
	_hurt_t = 0.0
	kick_spring(&"beard1", Vector2(-3.0, 0.0))
	kick_spring(&"hat_tip", Vector2(4.0, 0.0))


func land(strength: float) -> void:
	_land_vel -= clampf(strength, 0.0, 1.0) * 6.0
	kick_spring(&"hat_mid", Vector2(0.0, 0.0))
	kick_spring(&"hat_tip", Vector2(-2.5 * strength, 0.0))
	kick_spring(&"beard2", Vector2(2.0 * strength, 0.0))


## Sets how bright the crystal is (1 = normal) and its colour.
func set_crystal(energy: float, color: Color) -> void:
	crystal_light.light_energy = energy
	crystal_light.light_color = color
	_crystal_material.set_shader_parameter("glow", 1.6 + energy * 0.8)
	_crystal_material.set_shader_parameter("tint", Color(color.r * 1.3, color.g * 1.3, color.b * 1.3))


func _process(delta: float) -> void:
	if skeleton == null:
		return
	time += delta
	var body := get_parent() as CharacterBody3D
	var vel := body.velocity if body else Vector3.ZERO
	feed_velocity(vel, delta)
	var hspeed := Vector2(vel.x, vel.z).length()

	# --- blend weights, all smoothed so nothing ever pops ---
	var k := 1.0 - exp(-8.0 * delta)
	_gait = lerpf(_gait, smooth01(hspeed / 2.5), k)
	_run = lerpf(_run, smooth01((hspeed - 5.5) / 3.0), k)
	_air = lerpf(_air, 0.0 if grounded else 1.0, 1.0 - exp(-10.0 * delta))
	_charge_w = lerpf(_charge_w, 1.0 if charging > 0.0 else 0.0, 1.0 - exp(-12.0 * delta))
	var stride := lerpf(1.3, 2.1, _run)
	if grounded:
		_phase = fmod(_phase + hspeed * delta / stride * TAU, TAU * 100.0)
	_cast_t = minf(_cast_t + delta / 0.38, 1.0)
	_throw_t = minf(_throw_t + delta / 0.5, 1.0)
	_hurt_t = minf(_hurt_t + delta / 0.45, 1.0)
	# landing squash is a little spring of its own
	_land_vel += (-_land * 90.0 - _land_vel * 14.0) * delta
	_land += _land_vel * delta
	var squash := clampf(-_land, 0.0, 0.6)
	if hspeed < 0.3 and grounded and charging <= 0.0:
		_idle_time += delta
	else:
		_idle_time = 0.0
	if _idle_time > 9.0 and _fidget_t >= 1.0 and randf() < delta * 0.25:
		_fidget_t = 0.0 # stroke the beard thoughtfully
	_fidget_t = minf(_fidget_t + delta / 3.2, 1.0)

	if lying:
		_pose_lying()
		return

	var s := sin(_phase)
	var c := cos(_phase)
	var g := _gait * (1.0 - _air)
	var amp := lerpf(0.42, 0.72, _run)

	# --- legs ---
	var thigh_l := s * amp * g
	var thigh_r := -s * amp * g
	var knee := lerpf(0.55, 1.1, _run)
	var shin_l := -knee * g * maxf(0.0, c)
	var shin_r := -knee * g * maxf(0.0, -c)
	# in the air: tuck the knees; landing: bend them
	thigh_l += _air * (0.55 + 0.1 * sin(time * 3.0)) + squash * 0.9
	thigh_r += _air * (0.35 - 0.1 * sin(time * 3.0)) + squash * 0.9
	shin_l += -_air * 0.95 - squash * 1.5
	shin_r += -_air * 0.7 - squash * 1.5
	rot(&"Thigh_L", Vector3(thigh_l, 0, -0.03 * g))
	rot(&"Thigh_R", Vector3(thigh_r, 0, 0.03 * g))
	rot(&"Shin_L", Vector3(shin_l, 0, 0))
	rot(&"Shin_R", Vector3(shin_r, 0, 0))
	rot(&"Foot_L", Vector3(-thigh_l * 0.4 - shin_l * 0.5, 0, 0))
	rot(&"Foot_R", Vector3(-thigh_r * 0.4 - shin_r * 0.5, 0, 0))

	# --- hips & spine ---
	var bob := -absf(s) * lerpf(0.03, 0.06, _run) * g + 0.012 * g
	var breathe := sin(time * 1.6)
	var sway_drunk := sin(time * 1.1) * drunk
	offset(&"Hips", Vector3(sway_drunk * 0.05, bob - squash * 0.22 + _air * 0.04, 0))
	rot(&"Hips", Vector3(0, s * 0.12 * g, c * 0.04 * g + sway_drunk * 0.08))
	var lean := -(0.05 * _gait + 0.2 * _run) + clampf(accel_local.z * 0.012, -0.15, 0.15)
	lean += -squash * 0.4 + _air * 0.08
	var cast_c := strike_curve(_cast_t)
	var hurt_c := strike_curve(_hurt_t)
	var tw := _throw_t
	var throw_twist := 0.0
	if tw < 1.0:
		throw_twist = smooth01(tw / 0.4) * 0.4 - smooth01((tw - 0.4) / 0.2) * 0.65 + smooth01((tw - 0.6) / 0.4) * 0.25
	rot(&"Spine", Vector3(lean * 0.5 - cast_c * 0.06 + hurt_c * 0.2, -s * 0.07 * g, sway_drunk * 0.06))
	rot(&"Chest", Vector3(lean * 0.5 + breathe * 0.02 * (1.0 - _gait) + hurt_c * 0.15,
		-s * 0.06 * g + cast_c * 0.25 + _charge_w * 0.22 + throw_twist, sin(time * 1.4 + 1.0) * 0.05 * drunk))
	# head keeps looking ahead, idles by glancing around
	var look := (1.0 - _gait) * (1.0 - _charge_w)
	var head_y := (sin(time * 0.23) * sin(time * 0.37 + 1.0)) * 0.45 * look
	var head_x := -lean * 0.7 + sin(time * 0.31) * 0.06 * look + hurt_c * 0.25 - _fidget_curve() * 0.12
	rot(&"Neck", Vector3(head_x * 0.4, head_y * 0.4, 0))
	rot(&"Head", Vector3(head_x * 0.6, head_y * 0.6, sin(time * 1.7 + 2.0) * 0.12 * drunk))

	# --- arms ---
	var arm_air := _air * 0.5
	# left arm: swing, fidget (beard stroke), throw
	var la := Vector3(-s * 0.55 * g + 0.1 * g, 0, -0.08 - arm_air * 0.9 - hurt_c * 0.4)
	var lf := Vector3(0.25 * g + 0.15 * maxf(0.0, -s) * g + _air * 0.4, 0, 0)
	var fc := _fidget_curve()
	la += Vector3(1.0, 0.0, 0.35) * fc
	lf += Vector3(1.75 + sin(time * 5.0) * 0.12, 0, 0) * fc
	if tw < 1.0:
		var up := smooth01(tw / 0.4)
		var fling := smooth01((tw - 0.4) / 0.18)
		var back := smooth01((tw - 0.62) / 0.38)
		la.x += up * 2.7 - fling * 1.6 - back * 1.1
		la.z += -up * 0.25 + back * 0.25
		lf.x += up * 1.3 - fling * 1.3
	la.z += sin(time * 1.3) * 0.15 * drunk
	rot(&"UpperArm_L", la)
	rot(&"Forearm_L", lf)
	rot(&"Hand_L", Vector3(0.1 * g, 0, 0))
	# right arm: staff. Plants it in rhythm, jabs it forward to cast,
	# raises it while charging.
	var ra := Vector3(s * 0.18 * g - 0.05, 0, arm_air * 0.5 + hurt_c * 0.3)
	var rf := Vector3(-0.05 * g, 0, 0)
	ra.x += cast_c * 1.0 + _charge_w * 1.15
	rf.x += cast_c * 0.35 + _charge_w * 0.25
	ra.z += -cast_c * 0.15
	var tremble := sin(time * 47.0) * 0.025 * charging
	rot(&"UpperArm_R", ra + Vector3(tremble, 0, 0))
	rot(&"Forearm_R", rf)
	rot(&"Hand_R", Vector3(-cast_c * 0.3 - _charge_w * 0.2, 0, 0))

	# --- secondary motion: robe, sleeves, beard, hair, hat ---
	var falling := clampf(-vertical_speed / 8.0, 0.0, 1.0) * _air
	var flare := _run * 0.25 + falling * 0.6
	var front := maxf(thigh_l, thigh_r) * 0.75
	var back_kick := minf(thigh_l, thigh_r) * 0.75
	var sk_f := spring(&"skirt_f", sway_target(0.6, Vector2(front + falling * 0.5, 0)), delta, 90.0, 10.0)
	var sk_b := spring(&"skirt_b", sway_target(0.6, Vector2(back_kick - flare, 0)), delta, 90.0, 10.0)
	var sk_l := spring(&"skirt_l", sway_target(0.6, Vector2(0, -flare * 0.7)), delta, 80.0, 9.0)
	var sk_r := spring(&"skirt_r", sway_target(0.6, Vector2(0, flare * 0.7)), delta, 80.0, 9.0)
	rot(&"SkirtF", Vector3(sk_f.x, 0, sk_f.y))
	rot(&"SkirtB", Vector3(sk_b.x, 0, sk_b.y))
	rot(&"SkirtL", Vector3(sk_l.x, 0, sk_l.y))
	rot(&"SkirtR", Vector3(sk_r.x, 0, sk_r.y))
	var slv_l := spring(&"sleeve_l", sway_target(0.8, Vector2(-la.x * 0.35 - lf.x * 0.3, 0)), delta, 50.0, 6.0)
	var slv_r := spring(&"sleeve_r", sway_target(0.8, Vector2(-ra.x * 0.3 - rf.x * 0.3, 0)), delta, 50.0, 6.0)
	rot(&"Sleeve_L", Vector3(slv_l.x, 0, slv_l.y))
	rot(&"Sleeve_R", Vector3(slv_r.x, 0, slv_r.y))
	var bounce := Vector2(-bob * 6.0, 0)
	var b1 := spring(&"beard1", sway_target(0.5, Vector2(-0.12 * _run, 0) + bounce * 0.3 - Vector2(lean * 0.6, 0)), delta, 70.0, 8.0)
	var b2 := spring(&"beard2", sway_target(0.7, Vector2(-0.15 * _run - falling * 0.4, 0) + bounce * 0.5), delta, 45.0, 6.0)
	var b3 := spring(&"beard3", sway_target(0.9, Vector2(-0.2 * _run - falling * 0.5, 0) + bounce * 0.6), delta, 30.0, 4.5)
	rot(&"Beard1", Vector3(b1.x - fc * 0.15, 0, b1.y))
	rot(&"Beard2", Vector3(b2.x, 0, b2.y))
	rot(&"Beard3", Vector3(b3.x, 0, b3.y + fc * sin(time * 5.0) * 0.08))
	var hb := spring(&"hair_back", sway_target(0.8, Vector2(-0.25 * _run - falling * 0.3, 0)), delta, 40.0, 5.0)
	rot(&"HairBack", Vector3(hb.x, 0, hb.y))
	var hm := spring(&"hat_mid", sway_target(-0.35, Vector2(0.1 * _run, 0)), delta, 60.0, 6.0)
	var ht := spring(&"hat_tip", sway_target(-0.7, Vector2(0.2 * _run + bob * 4.0, 0)), delta, 35.0, 4.0)
	rot(&"HatMid", Vector3(hm.x, 0, hm.y))
	rot(&"HatTip", Vector3(ht.x, 0, ht.y))


func _fidget_curve() -> float:
	if _fidget_t >= 1.0:
		return 0.0
	return smooth01(_fidget_t / 0.2) * (1.0 - smooth01((_fidget_t - 0.8) / 0.2))


func _pose_lying() -> void:
	var breathe := sin(time * 1.2)
	offset(&"Hips", Vector3.ZERO)
	for b in [&"Thigh_L", &"Thigh_R", &"Shin_L", &"Shin_R", &"Foot_L", &"Foot_R", &"Spine",
			&"SkirtF", &"SkirtB", &"SkirtL", &"SkirtR", &"HatMid", &"HatTip", &"HairBack"]:
		rot(b, Vector3.ZERO)
	rot(&"Hips", Vector3.ZERO)
	rot(&"Chest", Vector3(breathe * 0.03, 0, 0))
	rot(&"Neck", Vector3(-0.15, 0, 0))
	rot(&"Head", Vector3(-0.1, 0.25, 0))
	# hands folded on the belly, staff resting on him
	rot(&"UpperArm_L", Vector3(0.35, 0, 0.35))
	rot(&"Forearm_L", Vector3(1.3, -0.5, 0))
	rot(&"UpperArm_R", Vector3(0.2, 0, -0.3))
	rot(&"Forearm_R", Vector3(0.6, 0.4, 0))
	rot(&"Beard1", Vector3(0.6, 0, 0))
	rot(&"Beard2", Vector3(0.5, 0, 0))
	rot(&"Beard3", Vector3(0.3, 0, 0))
