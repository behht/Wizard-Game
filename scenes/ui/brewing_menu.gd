extends CanvasLayer
## The cauldron's brewing menu. Built from code so it's all in one place.
## Shows every recipe, what you have, and a Brew button. The game pauses while
## it's open. E or Esc closes it.

var _cauldron: Node
var _panel: PanelContainer
var _bottle_label: Label
var _stash_label: Label
var _rows: Array = [] # [recipe, ingredient label, brew button]


func _ready() -> void:
	add_to_group("brewing_menu")
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false
	GameState.inventory_changed.connect(_refresh)


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(700, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.04, 0.13, 0.94)
	style.border_color = Color(0.8, 0.6, 0.25)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(22)
	style.shadow_color = Color(0.5, 0.2, 1.0, 0.35)
	style.shadow_size = 18
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)

	box.add_child(_label("~ the bubbling cauldron ~", 30, Color(0.85, 0.7, 1.0), true))
	_bottle_label = _label("", 18, Color(0.7, 0.85, 1.0), true)
	box.add_child(_bottle_label)
	box.add_child(HSeparator.new())

	for recipe in Items.RECIPES:
		var info: Dictionary = Items.POTIONS[recipe["potion"]]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var swatch := ColorRect.new()
		swatch.color = info["color"]
		swatch.custom_minimum_size = Vector2(26, 26)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(_label(info["name"], 22, info["color"].lightened(0.25)))
		var desc := _label(info["description"], 14, Color(0.75, 0.72, 0.85))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(desc)
		var needs := _label("", 15, Color.WHITE)
		text.add_child(needs)
		row.add_child(text)
		var button := Button.new()
		button.text = "  Brew  "
		button.custom_minimum_size = Vector2(110, 44)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(_on_brew.bind(recipe))
		row.add_child(button)
		box.add_child(row)
		_rows.append([recipe, needs, button])

	box.add_child(HSeparator.new())
	_stash_label = _label("", 15, Color(0.8, 0.8, 0.9))
	_stash_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_stash_label)
	box.add_child(_label("special glowy goblins drop the ingredients.   [E] or [Esc] to close", 14, Color(0.6, 0.6, 0.7), true))


func _label(text: String, size: int, color: Color, centered := false) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func open(cauldron: Node) -> void:
	_cauldron = cauldron
	_refresh()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("ui_click")


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	if _bottle_label == null:
		return
	_bottle_label.text = "empty bottles: %d / %d" % [GameState.bottles, GameState.MAX_BOTTLES]
	for row in _rows:
		var recipe: Dictionary = row[0]
		var parts := PackedStringArray()
		for id in recipe["ingredients"]:
			var have: int = GameState.ingredients.get(id, 0)
			var mark := "[ok]" if have > 0 else "[need]"
			parts.append("%s %s (%d)" % [mark, Items.INGREDIENTS[id]["name"], have])
		parts.append("%s Empty Bottle (%d)" % ["[ok]" if GameState.bottles > 0 else "[need]", GameState.bottles])
		var needs: Label = row[1]
		needs.text = "   +   ".join(parts)
		var can := GameState.can_brew(recipe)
		needs.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if can else Color(1.0, 0.6, 0.6))
		var button: Button = row[2]
		button.disabled = not can
	var stash := PackedStringArray()
	for id in Items.INGREDIENTS:
		var count: int = GameState.ingredients.get(id, 0)
		if count > 0:
			stash.append("%s x%d" % [Items.INGREDIENTS[id]["name"], count])
	_stash_label.text = "your stash: " + (", ".join(stash) if not stash.is_empty() else "nothing yet. go bonk some glowy goblins")


func _on_brew(recipe: Dictionary) -> void:
	if not GameState.brew(recipe):
		return
	var info: Dictionary = Items.POTIONS[recipe["potion"]]
	Sfx.play("brew")
	GameState.announce("brewed a %s! press %s to drink it" % [info["name"], info["key"]])
	if _cauldron and _cauldron.has_method("show_brew"):
		_cauldron.show_brew(info["color"])
