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
signal inventory_changed
signal effect_changed(effect: StringName, active: bool)
signal spell_learned(spell: StringName)
signal drunk_changed(level: int)

var goblins_bonked := 0
var flags: Dictionary = {}
var upgrades: Dictionary = {}

# Inventory
const MAX_BOTTLES := 20
var bottles := 0
var ingredients: Dictionary = {} # id -> count
var potions: Dictionary = {} # id -> count
var spells: Array[StringName] = [&"fireball"]
## Potion effects running right now: id -> seconds left.
var effects: Dictionary = {}
## How drunk you are from Witch's Brew. Each brew adds 1, each water takes 1 off.
const MAX_DRUNK := 6
var drunk := 0


func _ready() -> void:
	_setup_controls()


func _process(delta: float) -> void:
	for effect in effects.keys():
		effects[effect] -= delta
		if effects[effect] <= 0.0:
			effects.erase(effect)
			effect_changed.emit(effect, false)


# ------------------------------------------------------------- inventory ----

func add_ingredient(id: StringName, amount := 1) -> void:
	ingredients[id] = ingredients.get(id, 0) + amount
	inventory_changed.emit()


func refill_bottles() -> int:
	var added := MAX_BOTTLES - bottles
	bottles = MAX_BOTTLES
	inventory_changed.emit()
	return added


func use_bottle() -> bool:
	if bottles <= 0:
		return false
	bottles -= 1
	inventory_changed.emit()
	return true


func can_brew(recipe: Dictionary) -> bool:
	if bottles <= 0:
		return false
	for id in recipe["ingredients"]:
		if ingredients.get(id, 0) <= 0:
			return false
	return true


func brew(recipe: Dictionary) -> bool:
	if not can_brew(recipe):
		return false
	bottles -= 1
	for id in recipe["ingredients"]:
		ingredients[id] -= 1
	var potion: StringName = recipe["potion"]
	potions[potion] = potions.get(potion, 0) + 1
	inventory_changed.emit()
	return true


func drink_potion(id: StringName) -> bool:
	if potions.get(id, 0) <= 0:
		return false
	potions[id] -= 1
	inventory_changed.emit()
	var info: Dictionary = Items.POTIONS[id]
	if id == &"witches_brew":
		drunk = mini(drunk + 1, MAX_DRUNK)
		drunk_changed.emit(drunk)
		announce(["ooh that's strong", "the ground is moving. is the ground moving?", "ok one more can't hurt",
			"i can see sounds", "WHO PUT THE MOUNTAIN THERE", "i love you guys"][drunk - 1])
		return true
	if id == &"water":
		if drunk <= 0:
			announce("refreshing. you were already sober tho")
		else:
			drunk -= 1
			drunk_changed.emit(drunk)
			announce("feeling a bit better..." if drunk > 0 else "sober again. what happened last night")
		return true
	if id == &"arcane_bolt":
		if not spells.has(&"arcane_bolt"):
			spells.append(&"arcane_bolt")
			spell_learned.emit(&"arcane_bolt")
			announce("you learned ARCANE BOLT. press 2, hold click, let it rip")
		else:
			announce("you already know Arcane Bolt. tasted good tho")
	else:
		effects[id] = info["duration"]
		effect_changed.emit(id, true)
	return true


func add_potion(id: StringName, amount := 1) -> void:
	potions[id] = potions.get(id, 0) + amount
	inventory_changed.emit()


func has_effect(id: StringName) -> bool:
	return effects.has(id)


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
	_add_mouse_action("throw_bottle", MOUSE_BUTTON_RIGHT)
	_add_key_action("interact", KEY_E)
	_add_key_action("spell_1", KEY_1)
	_add_key_action("spell_2", KEY_2)
	_add_key_action("drink_weed", KEY_4)
	_add_key_action("drink_arcane_bolt", KEY_5)
	_add_key_action("drink_moon_hop", KEY_6)
	_add_key_action("drink_witches_brew", KEY_7)
	_add_key_action("drink_water", KEY_8)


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
