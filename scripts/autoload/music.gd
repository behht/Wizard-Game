extends Node
## Background music. Drop a song into res://audio/music/ named "background"
## (.ogg is best, .mp3 and .wav work too) and it plays on loop automatically.
## From any script you can also call Music.play_song("res://audio/music/boss.ogg")
## to switch tracks, e.g. when a boss fight starts.

const DEFAULT_SONGS := [
	"res://audio/music/background.ogg",
	"res://audio/music/background.mp3",
	"res://audio/music/background.wav",
]

## Volume in decibels. 0 is full, -10 is noticeably quieter, -80 is silent.
@export var volume_db := -8.0

var _player := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keep playing even if the game pauses
	_player.volume_db = volume_db
	_player.finished.connect(_player.play) # loops anything, even wavs
	add_child(_player)
	for path in DEFAULT_SONGS:
		if ResourceLoader.exists(path):
			play_song(path)
			return


func play_song(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("Music: can't find %s" % path)
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.set("loop", true)
	_player.stream = stream
	_player.play()


func stop() -> void:
	_player.stop()
