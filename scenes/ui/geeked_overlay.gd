extends CanvasLayer
## The Weed Potion screen effect. Fades in when the "weed" effect is active,
## wobbles the camera, and makes your wizard say dumb stuff.

const THOUGHTS := [
	"bro the moon is so pretty",
	"do goblins have feelings",
	"i can hear the colors",
	"who put all them stars up there",
	"my staff is lowkey my best friend",
	"what if the goblins are the good guys",
	"why is my hat so tall",
	"i could go for some cauldron soup rn",
	"am i the wizard or is the wizard me",
]

var intensity := 0.0

var _rect: ColorRect
var _material: ShaderMaterial
var _thought_timer := 3.0
var _time := 0.0


func _ready() -> void:
	layer = 0
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/geeked.gdshader")
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_rect.visible = false


func _process(delta: float) -> void:
	var target := 1.0 if GameState.has_effect(&"weed") else 0.0
	intensity = move_toward(intensity, target, delta * 0.35)
	_rect.visible = intensity > 0.001
	_material.set_shader_parameter("intensity", intensity)
	var camera := get_viewport().get_camera_3d()
	if camera:
		_time += delta
		camera.fov = 70.0 + sin(_time * 0.9) * 6.0 * intensity
	if target > 0.0:
		_thought_timer -= delta
		if _thought_timer <= 0.0:
			_thought_timer = randf_range(7.0, 12.0)
			GameState.announce(THOUGHTS.pick_random())
