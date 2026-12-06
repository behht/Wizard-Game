extends Area3D
## Stand on the altar in the stone circle for a few seconds and the old stones
## give you a little something. Only works once.

@export var stand_time := 4.0

var _player_on_altar := false
var _timer := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_on_altar = true


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_on_altar = false
		_timer = 0.0


func _process(delta: float) -> void:
	if not _player_on_altar or GameState.has_flag(&"stones_blessing"):
		return
	_timer += delta
	if _timer >= stand_time:
		GameState.set_flag(&"stones_blessing")
		GameState.add_upgrade(&"fireball_damage")
		GameState.announce("the stones approve. fireballs hit harder.")
