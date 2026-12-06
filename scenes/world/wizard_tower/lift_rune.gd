@tool
extends Interactable
## A glowing rune on the floor. Press E on it and you float up (or down) the
## tower in a puff of sparkles. `target` is in the tower's own space.

@export var target := Vector3.ZERO


func interact(player: Node3D) -> void:
	super.interact(player)
	var tower: Node3D = owner as Node3D if owner is Node3D else get_parent() as Node3D
	var dest: Vector3 = tower.global_transform * target
	Sfx.play("double_jump", -2.0)
	if player.has_method("_puff"):
		player._puff(Color(0.5, 0.65, 1.0))
	player.global_position = dest
	if "velocity" in player:
		player.velocity = Vector3.ZERO
	if player.has_method("_puff"):
		player._puff(Color(0.5, 0.65, 1.0))
	GameState.announce("whoosh")
