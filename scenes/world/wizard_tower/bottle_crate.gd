extends Interactable
## A crate of empty bottles that never runs out. Press E to fill up.


func _ready() -> void:
	super._ready()
	prompt = "Grab empty bottles"


func interact(player: Node3D) -> void:
	super.interact(player)
	var added := GameState.refill_bottles()
	if added > 0:
		Sfx.play("pickup")
		GameState.announce("grabbed %d bottles (%d/%d)" % [added, GameState.bottles, GameState.MAX_BOTTLES])
	else:
		GameState.announce("your pockets are full of bottles already lol")
