extends CharacterBody3D
## This is Gerald. Gerald is on his break. Gerald does not want to fight.
## Gerald lives in a jail cell in the tower now. Gerald has thoughts about that.

const LINES := [
	"ow.",
	"rude.",
	"bro i'm on my break",
	"i'm literally just sitting here",
	"i'm telling the goblin king",
	"...why",
	"that's it, i'm unionizing",
]

const CAGE_LINES := [
	"let me out bro",
	"i have rights",
	"this is NOT what i meant by break room",
	"you moved the whole tower up a mountain and i STILL can't leave?",
	"can i at least get a snack",
	"the hammock guy keeps staring at me",
	"i've been in here since the last update",
	"ok the view is kinda nice ngl",
]

@onready var bubble: Label3D = $SpeechBubble

var _chat_timer := 4.0

var _hide_at := 0.0


func _ready() -> void:
	bubble.visible = false
	# Gerald is a bit pale from being locked up, and he keeps his pot on.
	$Model.set_skin(Color(0.42, 0.5, 0.3))
	$Model.show_accessory("pot")


func _process(delta: float) -> void:
	if bubble.visible and Time.get_ticks_msec() / 1000.0 > _hide_at:
		bubble.visible = false
	# Says something when you hang around near him.
	_chat_timer -= delta
	if _chat_timer <= 0.0:
		_chat_timer = randf_range(6.0, 10.0)
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player and player.global_position.distance_to(global_position) < 7.0:
			_say(CAGE_LINES.pick_random())


func _say(text: String) -> void:
	bubble.text = text
	bubble.visible = true
	_hide_at = Time.get_ticks_msec() / 1000.0 + 3.0


func take_damage(_amount: int, _from_position := Vector3.ZERO) -> void:
	_say(LINES.pick_random())
	Sfx.play_at("goblin_hurt", global_position + Vector3(0, 1, 0), -6.0, 0.3)
