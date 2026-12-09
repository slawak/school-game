extends Node
## Plays one looping score and pools independent cue voices so effects can overlap.

enum Cue { SELECT, DOOR, JUMP, THROW, HIT, HURT, CHECKPOINT, ATTACK, CLEAR, FINAL, DEFEAT, RETURN }

const HALL_MUSIC: AudioStreamOggVorbis = preload("res://audio/hall.ogg")
const CUES: Dictionary[Cue, AudioStreamOggVorbis] = {
	Cue.SELECT: preload("res://audio/select.ogg"),
	Cue.DOOR: preload("res://audio/door.ogg"),
	Cue.JUMP: preload("res://audio/jump.ogg"),
	Cue.THROW: preload("res://audio/throw.ogg"),
	Cue.HIT: preload("res://audio/hit.ogg"),
	Cue.HURT: preload("res://audio/hurt.ogg"),
	Cue.CHECKPOINT: preload("res://audio/checkpoint.ogg"),
	Cue.ATTACK: preload("res://audio/attack.ogg"),
	Cue.CLEAR: preload("res://audio/clear.ogg"),
	Cue.DEFEAT: preload("res://audio/defeat.ogg"),
	Cue.RETURN: preload("res://audio/return.ogg"),
	Cue.FINAL: preload("res://audio/final.ogg"),
}
const VOICE_COUNT := 5

@onready var _music: AudioStreamPlayer = $Music

var _voices: Array[AudioStreamPlayer] = []
var _enabled := false
var _quiet := false
var _next_voice := 0


func _ready() -> void:
	for i in VOICE_COUNT:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -3.7
		add_child(voice)
		_voices.append(voice)


func sync(enabled: bool, wanted: AudioStream, quiet: bool) -> void:
	var quiet_changed := quiet != _quiet
	if (not enabled or quiet) and (_enabled and not _quiet):
		for voice in _voices:
			voice.stop()
	_enabled = enabled
	_quiet = quiet
	var next_track := wanted if enabled else null
	if next_track != _music.stream:
		_music.stop()
		_music.stream = next_track
		if next_track != null and not quiet:
			_music.play()
	elif next_track != null and quiet_changed:
		# Godot 4.7.2's Web sample driver restarts music on every unpause call.
		if quiet:
			_music.stream_paused = true
		elif _music.has_stream_playback():
			_music.stream_paused = false
		else:
			_music.play()


func play_cue(cue: Cue) -> void:
	if not _enabled or _quiet:
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stop()
	voice.stream = CUES[cue]
	voice.play()
