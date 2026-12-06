extends Node
## Same original Vorbis tracks and cues as the Canvas edition.

const TRACKS := ["hall", "math", "music", "literature"]
const CUES := ["select", "door", "jump", "throw", "hit", "hurt", "checkpoint", "attack", "clear", "final"]

var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var clips: Dictionary = {}
var track := ""
var enabled := false
var quiet := false
var next_voice := 0

func _ready() -> void:
	music.volume_db = -7.5
	add_child(music)
	for i in 5:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -3.7
		add_child(voice)
		voices.append(voice)

static func read_clip(name: String) -> AudioStreamOggVorbis:
	var path := "res://audio/%s.ogg" % name
	# Source runs and the hosted ZIP have raw Oggs. Standard exports use imported resources.
	if FileAccess.file_exists(path):
		return AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path) as AudioStreamOggVorbis
	return null

func clip(name: String) -> AudioStreamOggVorbis:
	if not clips.has(name):
		var stream := read_clip(name)
		if stream != null:
			stream.loop = name in TRACKS
		clips[name] = stream
	return clips[name]

func sync(on: bool, wanted: String, muted: bool) -> void:
	if on and not enabled:
		for cue in CUES:
			clip(cue)
	if (not on or muted) and (enabled and not quiet):
		for voice in voices:
			voice.stop()
	enabled = on
	quiet = muted
	var next_track := wanted if on else ""
	if next_track != track:
		track = next_track
		music.stop()
		music.stream = clip(track) if not track.is_empty() else null
		if music.stream != null:
			music.play()
	if music.stream_paused != muted:
		music.stream_paused = muted

func effect(name: String) -> void:
	if not enabled or quiet:
		return
	var stream := clip(name)
	if stream == null:
		return
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stop()
	voice.stream = stream
	voice.play()
