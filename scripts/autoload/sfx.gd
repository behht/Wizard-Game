extends Node
## Sound effects. From any script:
##   Sfx.play("pickup")                       -> plays everywhere (UI style)
##   Sfx.play_at("glass_shatter", position)   -> plays in 3D, quieter further away
## Sounds live in res://audio/sfx/ as <name>.wav. Swap a file to change a sound.

const SFX_DIR := "res://audio/sfx/"

var _cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # menus pause the game, sounds should still play


func play(sound: String, volume_db := 0.0, pitch_jitter := 0.08) -> AudioStreamPlayer:
	var stream := _stream(sound)
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
	return player


func play_at(sound: String, position: Vector3, volume_db := 0.0, pitch_jitter := 0.08) -> AudioStreamPlayer3D:
	var stream := _stream(sound)
	var scene := get_tree().current_scene
	if stream == null or scene == null:
		return null
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.unit_size = 8.0
	player.max_distance = 70.0
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.finished.connect(player.queue_free)
	scene.add_child(player)
	player.global_position = position
	player.play()
	return player


func _stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		var path := SFX_DIR + sound + ".wav"
		_cache[sound] = load(path) if ResourceLoader.exists(path) else null
		if _cache[sound] == null:
			push_warning("Sfx: missing sound %s" % path)
	return _cache[sound]
