extends CharacterRig
## Animates a witch on her broom: bobbing flight, legs dangling, hair and
## cloak streaming in the wind, a head-thrown-back cackle, and a toss when
## she drops a bottle.

const SKIN := "res://shaders/characters/character_skin.gdshader"
const CLOTH := "res://shaders/characters/character_cloth.gdshader"
const HAIR := "res://shaders/characters/character_hair.gdshader"
const PROP := "res://shaders/characters/character_prop.gdshader"

var dead := false
var _cackle_t := 1.0
var _toss_t := 1.0
var _hurt_t := 1.0
var _flash_materials: Array[ShaderMaterial] = []


func setup_materials() -> void:
	materials["Skin"] = make_shader_material(SKIN, {"translucency": Color(0.2, 0.3, 0.1), "pore_strength": 0.5})
	materials["Eyes"] = make_shader_material(PROP, {"roughness": 0.05, "specular": 0.9, "glow": 0.35,
		"detail_strength": 0.0})
	materials["Hair"] = make_shader_material(HAIR, {"rim_amount": 0.8})
	materials["Hat"] = make_shader_material(CLOTH, {"use_trim": false, "sheen": 0.5,
		"sheen_color": Color(0.6, 0.3, 1.0)})
	materials["Dress"] = make_shader_material(CLOTH, {"use_trim": false, "sheen": 0.6,
		"sheen_color": Color(0.5, 0.35, 0.9)})
	materials["Boots"] = make_shader_material(PROP, {"roughness": 0.45})
	materials["Broom"] = make_shader_material(PROP, {"detail_scale": 60.0, "detail_strength": 0.8})
	for key in materials:
		_flash_materials.append(materials[key])


func cackle() -> void:
	_cackle_t = 0.0


func toss() -> void:
	_toss_t = 0.0


func hurt() -> void:
	_hurt_t = 0.0
	kick_spring(&"hat", Vector2(5.0, 0))


func flash(on: bool) -> void:
	for m in _flash_materials:
		m.set_shader_parameter("flash", 1.0 if on else 0.0)


func _process(delta: float) -> void:
	if skeleton == null:
		return
	time += delta
	_cackle_t = minf(_cackle_t + delta / 1.4, 1.0)
	_toss_t = minf(_toss_t + delta / 0.6, 1.0)
	_hurt_t = minf(_hurt_t + delta / 0.4, 1.0)
	var cack := 0.0
	if _cackle_t < 1.0:
		cack = smooth01(_cackle_t / 0.15) * (1.0 - smooth01((_cackle_t - 0.8) / 0.2))
	var toss_c := strike_curve(_toss_t)
	var hurt_c := strike_curve(_hurt_t)
	var flail := 1.0 if dead else 0.0
	var f := sin(time * 25.0)

	offset(&"Root", Vector3(0, sin(time * 1.7) * 0.05, 0))
	rot(&"Broom", Vector3(sin(time * 1.7 + 0.6) * 0.04, 0, sin(time * 1.1) * 0.05))
	rot(&"Hips", Vector3(0, 0, sin(time * 1.1) * 0.04))
	rot(&"Spine", Vector3(sin(time * 1.7) * 0.03 + cack * 0.25 + hurt_c * 0.3, 0, 0))
	rot(&"Chest", Vector3(cack * 0.15 + sin(time * 22.0) * 0.04 * cack, toss_c * -0.3, 0))
	rot(&"Neck", Vector3(cack * 0.35, sin(time * 0.5) * 0.3 * (1.0 - cack), 0))
	rot(&"Head", Vector3(cack * 0.3 + sin(time * 20.0) * 0.05 * cack + hurt_c * 0.4, sin(time * 0.5) * 0.25, 0))
	# legs dangle and kick a little
	rot(&"Thigh_L", Vector3(sin(time * 2.1) * 0.1 + flail * f * 0.8, 0, 0))
	rot(&"Thigh_R", Vector3(sin(time * 2.1 + 1.3) * 0.1 - flail * f * 0.8, 0, 0))
	rot(&"Shin_L", Vector3(sin(time * 2.1 + 0.6) * 0.2, 0, 0))
	rot(&"Shin_R", Vector3(sin(time * 2.1 + 1.9) * 0.2, 0, 0))
	# hands on the broom; the right one lets go to toss a bottle
	rot(&"UpperArm_R", Vector3(toss_c * -0.8 + flail * 2.4, 0, toss_c * 0.9 + flail * 0.5))
	rot(&"Forearm_R", Vector3(toss_c * -0.6, 0, 0))
	rot(&"UpperArm_L", Vector3(flail * 2.4, 0, -flail * 0.5))
	# everything loose streams back in the wind, fluttering
	var wind := Vector2(-0.15 + sin(time * 7.0) * 0.06, sin(time * 5.3) * 0.05)
	var h1 := spring(&"hair1", wind + sway_target(0.5), delta, 50.0, 5.0)
	var h2 := spring(&"hair2", wind * 1.5 + Vector2(0, sin(time * 6.1) * 0.08) + sway_target(0.7), delta, 30.0, 4.0)
	rot(&"Hair1", Vector3(h1.x, 0, h1.y))
	rot(&"Hair2", Vector3(h2.x, 0, h2.y))
	var cl := spring(&"cloak_l", Vector2(sin(time * 8.0) * 0.12, -0.05 + sin(time * 6.0) * 0.08), delta, 40.0, 4.0)
	var cr := spring(&"cloak_r", Vector2(sin(time * 8.0 + 1.0) * 0.12, 0.05 - sin(time * 6.4) * 0.08), delta, 40.0, 4.0)
	rot(&"Cloak_L", Vector3(cl.x, 0, cl.y))
	rot(&"Cloak_R", Vector3(cr.x, 0, cr.y))
	rot(&"Skirt_L", Vector3(sin(time * 9.0) * 0.08, 0, -0.05))
	rot(&"Skirt_R", Vector3(sin(time * 9.0 + 2.0) * 0.08, 0, 0.05))
	var hat := spring(&"hat", Vector2(-0.1 + sin(time * 6.0) * 0.08, sin(time * 4.0) * 0.05) * -1.0, delta, 45.0, 4.0)
	rot(&"HatTip", Vector3(hat.x, 0, hat.y))
