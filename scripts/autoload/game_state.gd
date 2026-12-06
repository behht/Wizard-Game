extends Node
## Global game state. This node is an "autoload": Godot creates it once when the
## game starts and it sticks around forever, even when scenes change.
##
## This is where long-term progress lives:
##   - flags:    story facts, e.g. "boss_swamp_king_defeated". Bosses set a flag
##               when they die, and gates/areas check flags to unlock.
##   - upgrades: numbers that quests hand out, e.g. "fireball_damage" = 2.
## Later this is also the thing you save/load to a file.

signal goblin_bonked(total: int)
signal flag_changed(flag: StringName, value: bool)
signal upgrade_changed(upgrade: StringName, value: int)
## Anything can call GameState.announce("text") to pop a message on screen.
signal announcement(text: String)

var goblins_bonked := 0
var flags: Dictionary = {}
var upgrades: Dictionary = {}


func _ready() -> void:
	_setup_controls()


func bonk_goblin() -> void:
	goblins_bonked += 1
	goblin_bonked.emit(goblins_bonked)


func announce(text: String) -> void:
	announcement.emit(text)


func set_flag(flag: StringName, value := true) -> void:
	flags[flag] = value
	flag_changed.emit(flag, value)


func has_flag(flag: StringName) -> bool:
	return flags.get(flag, false)


func add_upgrade(upgrade: StringName, amount := 1) -> void:
	upgrades[upgrade] = get_upgrade(upgrade) + amount
	upgrade_changed.emit(upgrade, upgrades[upgrade])


func get_upgrade(upgrade: StringName) -> int:
	return upgrades.get(upgrade, 0)


## Controls are registered in code so there's one obvious place to change them.
## Add a line here to add a new action, then use Input.is_action_pressed("name").
func _setup_controls() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("sprint", KEY_SHIFT)
	_add_mouse_action("cast", MOUSE_BUTTON_LEFT)


func _add_key_action(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)


func _add_mouse_action(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)
