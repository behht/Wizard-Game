extends CanvasLayer
## On-screen stuff: health, goblin bonk counter, crosshair, and trash talk.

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


func _ready() -> void:
	popup_label.modulate.a = 0.0
	GameState.goblin_bonked.connect(_on_goblin_bonked)
	GameState.announcement.connect(_popup)
	bonk_label.text = "Goblins bonked: %d" % GameState.goblins_bonked
	# Wait a frame so the player definitely exists.
	await get_tree().process_frame
	var player = get_tree().get_first_node_in_group("player")
	if player:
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
	_popup_tween.tween_interval(1.0)
	_popup_tween.tween_property(popup_label, "modulate:a", 0.0, 0.5)
