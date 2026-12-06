extends CanvasLayer
## Witch's Brew screen effect. Gets stronger with every brew you drink and
## only goes away when you drink water (GameState.drunk goes back to 0).
## The player script handles the wobbly walking.

var intensity := 0.0

var _rect: ColorRect
var _material: ShaderMaterial
var _time := 0.0
var _hic_timer := 6.0


func _ready() -> void:
	layer = 0
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/drunk.gdshader")
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_rect.visible = false


func _process(delta: float) -> void:
	var target := float(GameState.drunk) / float(GameState.MAX_DRUNK)
	intensity = move_toward(intensity, target, delta * 0.25)
	_rect.visible = intensity > 0.001
	_material.set_shader_parameter("intensity", intensity)
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera:
		# the horizon tilts back and forth
		camera.rotation.z = sin(_time * 0.8) * 0.12 * intensity
	if GameState.drunk > 0:
		_hic_timer -= delta
		if _hic_timer <= 0.0:
			_hic_timer = randf_range(5.0, 11.0) / (0.5 + intensity)
			Sfx.play("hiccup", -4.0, 0.15)
