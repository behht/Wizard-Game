extends Interactable
## The brewing cauldron. Press E next to it to open the brewing menu.

@export var liquid: MeshInstance3D
@export var bubble_sound: AudioStreamPlayer3D

var _liquid_material: ShaderMaterial
var _base_color := Color(0.25, 1.0, 0.45)


func _ready() -> void:
	super._ready()
	prompt = "Brew potions"
	if liquid:
		_liquid_material = liquid.get_active_material(0) as ShaderMaterial
	if bubble_sound:
		bubble_sound.finished.connect(bubble_sound.play) # loop forever
		bubble_sound.play()


func interact(player: Node3D) -> void:
	super.interact(player)
	var menu := get_tree().get_first_node_in_group("brewing_menu")
	if menu:
		menu.open(self)


## Called by the brewing menu when a potion is made: flash the soup that color.
func show_brew(color: Color) -> void:
	if _liquid_material == null:
		return
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(_set_liquid_color, _base_color, color, 0.3)
	tween.tween_interval(1.2)
	tween.tween_method(_set_liquid_color, color, _base_color, 1.0)


func _set_liquid_color(color: Color) -> void:
	_liquid_material.set_shader_parameter("liquid_color", Vector3(color.r, color.g, color.b))
