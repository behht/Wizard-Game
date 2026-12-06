extends Node3D
## A gate that stays shut until a story flag is set (usually by beating a boss).
## This is the basic "bosses gate progress" building block: put one in front of
## any area, set required_flag, and have the boss call
## GameState.set_flag("that_flag") when it dies.

@export var required_flag: StringName = &"boss_swamp_king_defeated"


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	if GameState.has_flag(required_flag):
		_open()


func _on_flag_changed(flag: StringName, value: bool) -> void:
	if flag == required_flag and value:
		_open()


func _open() -> void:
	# Sink into the ground, then disappear.
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 8.0, 1.5)
	tween.tween_callback(queue_free)
