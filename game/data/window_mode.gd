extends RefCounted
## Browser fullscreen requests need to run within a user gesture.

var needs_gesture := false
var _previous_mode := DisplayServer.WINDOW_MODE_WINDOWED


func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
	]


func apply_startup(fullscreen: bool) -> void:
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(mode)


func toggle(by_gesture: bool) -> void:
	if is_fullscreen():
		DisplayServer.window_set_mode(_previous_mode)
		if not OS.has_feature("web"):
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	elif OS.has_feature("web") and not by_gesture:
		needs_gesture = true
		return
	elif DisplayServer.get_name() != "headless":
		_previous_mode = DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	needs_gesture = false
