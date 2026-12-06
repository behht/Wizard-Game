extends CharacterBody3D
## This is Gerald. Gerald is on his break. Gerald does not want to fight.

const LINES := [
	"ow.",
	"rude.",
	"bro i'm on my break",
	"i'm literally just sitting here",
	"i'm telling the goblin king",
	"...why",
	"that's it, i'm unionizing",
]

@onready var bubble: Label3D = $SpeechBubble

var _hide_at := 0.0


func _ready() -> void:
	bubble.visible = false


func _process(_delta: float) -> void:
	if bubble.visible and Time.get_ticks_msec() / 1000.0 > _hide_at:
		bubble.visible = false


func take_damage(_amount: int, _from_position := Vector3.ZERO) -> void:
	bubble.text = LINES.pick_random()
	bubble.visible = true
	_hide_at = Time.get_ticks_msec() / 1000.0 + 2.5
