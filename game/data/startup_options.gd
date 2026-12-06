extends RefCounted

var qa := false
var fullscreen := -1
var sound := -1
var touch := -1


func _init(args: PackedStringArray) -> void:
	for option in args:
		match option:
			"--agent-qa": qa = true
			"--fullscreen": fullscreen = 1
			"--windowed": fullscreen = 0
			"--sound": sound = 1
			"--no-sound": sound = 0
			"--touch-controls": touch = 1
			"--no-touch-controls": touch = 0
