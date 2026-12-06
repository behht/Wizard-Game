extends CanvasLayer
## On-screen stuff: health, goblin bonk counter, crosshair, trash talk,
## the "[E] ..." prompt, inventory, spells, potion timers and the charge bar.
## The brewing menu and the geeked screen effect get added here too.

const KILL_LINES := [
	"GOBLIN GOT COOKED",
	"BONK.",
	"crispy lil guy",
	"goblin.exe has stopped working",
	"WELL DONE (literally)",
	"he had a family (he did not)",
	"skill issue (his)",
]
const DEATH_LINES := [
	"you got jumped by goblins lmao",
	"bro lost to a goblin",
	"respawning... try not being slapped",
]

@onready var health_label: Label = $Root/HealthLabel
@onready var bonk_label: Label = $Root/BonkLabel
@onready var popup_label: Label = $Root/PopupLabel

var _popup_tween: Tween
var _player # the wizard (untyped on purpose so we can read his custom stuff)
var _prompt_label: Label
var _inventory_label: Label
var _spell_label: Label
var _effects_label: Label
var _charge_bar: ProgressBar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keep showing messages while brewing
	_build_extra_ui()
	add_child(preload("res://scenes/ui/brewing_menu.gd").new())
	add_child(preload("res://scenes/ui/geeked_overlay.gd").new())
	add_child(preload("res://scenes/ui/drunk_overlay.gd").new())
	GameState.inventory_changed.connect(_refresh_inventory)
	GameState.drunk_changed.connect(func(_level: int) -> void: _refresh_inventory())
	GameState.spell_learned.connect(func(_spell): _refresh_spells())
	_refresh_inventory()
	popup_label.modulate.a = 0.0
	GameState.goblin_bonked.connect(_on_goblin_bonked)
	GameState.announcement.connect(_popup)
	bonk_label.text = "Goblins bonked: %d" % GameState.goblins_bonked
	# Wait a frame so the player definitely exists.
	await get_tree().process_frame
	var player = get_tree().get_first_node_in_group("player")
	if player:
		_player = player
		player.spell_changed.connect(func(_spell): _refresh_spells())
		_refresh_spells()
		player.health_changed.connect(_on_health_changed)
		player.died.connect(func(): _popup(DEATH_LINES.pick_random()))
		_on_health_changed(player.health, player.max_health)


func _on_health_changed(current: int, maximum: int) -> void:
	health_label.text = "HP: %d / %d" % [current, maximum]


func _on_goblin_bonked(total: int) -> void:
	bonk_label.text = "Goblins bonked: %d" % total
	_popup("nice." if total == 69 else KILL_LINES.pick_random())


func _popup(text: String) -> void:
	popup_label.text = text
	if _popup_tween:
		_popup_tween.kill()
	popup_label.modulate.a = 1.0
	_popup_tween = create_tween()
	_popup_tween.tween_interval(1.0 + text.length() / 30.0)
	_popup_tween.tween_property(popup_label, "modulate:a", 0.0, 0.5)


func _make_label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Root.add_child(label)
	return label


func _build_extra_ui() -> void:
	_prompt_label = _make_label(24, Color(1.0, 0.9, 0.6))
	_prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.offset_top = -110
	_prompt_label.offset_bottom = -76
	_prompt_label.offset_left = -300
	_prompt_label.offset_right = 300
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_inventory_label = _make_label(17, Color(0.85, 0.85, 1.0))
	_inventory_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_inventory_label.offset_left = -420
	_inventory_label.offset_right = -20
	_inventory_label.offset_top = 16
	_inventory_label.offset_bottom = 300
	_inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_spell_label = _make_label(18, Color(0.9, 0.8, 1.0))
	_spell_label.position = Vector2(20, 80)
	_spell_label.size = Vector2(500, 30)

	_effects_label = _make_label(18, Color(0.7, 1.0, 0.8))
	_effects_label.position = Vector2(20, 110)
	_effects_label.size = Vector2(500, 90)

	_charge_bar = ProgressBar.new()
	_charge_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_charge_bar.offset_left = -60
	_charge_bar.offset_right = 60
	_charge_bar.offset_top = 26
	_charge_bar.offset_bottom = 36
	_charge_bar.max_value = 1.0
	_charge_bar.show_percentage = false
	_charge_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 1.0, 0.5)
	_charge_bar.add_theme_stylebox_override("fill", fill)
	$Root.add_child(_charge_bar)
	_charge_bar.visible = false


func _process(_delta: float) -> void:
	if _player == null:
		return
	_prompt_label.text = _player.get_interact_prompt()
	_charge_bar.visible = _player.bolt_charge > 0.0
	_charge_bar.value = _player.bolt_charge
	var lines := PackedStringArray()
	for effect in GameState.effects:
		var left: float = GameState.effects[effect]
		var effect_name: String = "GEEKED" if effect == &"weed" else Items.POTIONS[effect]["name"]
		lines.append("%s  %d:%02d" % [effect_name, int(left) / 60, int(left) % 60])
	_effects_label.text = "\n".join(lines)


func _refresh_spells() -> void:
	if _player == null:
		return
	var parts := PackedStringArray()
	for i in GameState.spells.size():
		var spell: StringName = GameState.spells[i]
		var spell_name := "Fireball" if spell == &"fireball" else "Arcane Bolt"
		var text := "[%d] %s" % [i + 1, spell_name]
		if spell == _player.current_spell:
			text = "> " + text + " <"
		parts.append(text)
	_spell_label.text = "   ".join(parts)


func _refresh_inventory() -> void:
	var lines := PackedStringArray()
	lines.append("Bottles: %d / %d   [RMB] throw" % [GameState.bottles, GameState.MAX_BOTTLES])
	if GameState.drunk > 0:
		lines.append("DRUNK %s  (drink water [8])" % "*".repeat(GameState.drunk))
	for id in Items.POTIONS:
		var count: int = GameState.potions.get(id, 0)
		if count > 0:
			lines.append("[%s] %s x%d" % [Items.POTIONS[id]["key"], Items.POTIONS[id]["name"], count])
	for id in Items.INGREDIENTS:
		var count: int = GameState.ingredients.get(id, 0)
		if count > 0:
			lines.append("%s x%d" % [Items.INGREDIENTS[id]["name"], count])
	_inventory_label.text = "\n".join(lines)
