extends Node3D
## The test map. Keeps the goblin population topped up so there's always
## something to fireball.

const GoblinScript := preload("res://scenes/enemies/goblin.gd")

@export var goblin_scene: PackedScene = preload("res://scenes/enemies/goblin.tscn")
@export var respawn_delay := 4.0
## Chance (0..1) that a respawned goblin is a special glowy one that drops
## a brewing ingredient.
@export var special_chance := 0.25

@onready var goblins: Node3D = $Goblins
@onready var spawn_points: Node3D = $GoblinSpawns


func _ready() -> void:
	for goblin in goblins.get_children():
		goblin.died.connect(_on_goblin_died)
	# rare witches on brooms that drop Witch's Brew
	add_child(preload("res://scenes/enemies/witch_spawner.gd").new())


func _on_goblin_died(_goblin: Node3D) -> void:
	await get_tree().create_timer(respawn_delay).timeout
	_spawn_goblin()


func _spawn_goblin() -> void:
	var points := spawn_points.get_children()
	if points.is_empty():
		return
	var goblin: Node3D = goblin_scene.instantiate()
	if randf() < special_chance:
		goblin.variant = GoblinScript.VARIANTS.keys().pick_random()
	goblin.position = points.pick_random().position
	goblins.add_child(goblin)
	goblin.died.connect(_on_goblin_died)
