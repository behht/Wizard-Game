@tool
class_name Interactable
extends Area3D
## Anything the player can use with E. Put this on an Area3D with a
## CollisionShape3D around the object. When the player walks in, the HUD shows
## "[E] <prompt>". Extend this script and override interact() to make it do stuff.

signal interacted(player: Node3D)

@export var prompt := "Use"


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 2 # player
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("register_interactable"):
		body.register_interactable(self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("unregister_interactable"):
		body.unregister_interactable(self)


func interact(player: Node3D) -> void:
	interacted.emit(player)
