extends Node
## Routes immediate gestures separately from actions sampled by the physics loop.

signal audio_gesture
signal fullscreen_requested
signal sound_requested
signal touch_requested
signal pause_requested
signal menu_confirmed
signal menu_pointer(id: int, point: Vector2, pressed: bool)
signal corridor_tapped(point: Vector2)
signal completion_dismissed

enum Context { CORRIDOR, CLASSROOM, PAUSED, COMPLETE }

const GameInput = preload("res://input/game_input.gd")
const ViewSettings = preload("res://data/view_settings.gd")

var controls := GameInput.new()
var context := Context.CORRIDOR


func _ready() -> void:
	if OS.has_feature("web"):
		# Fullscreen must reach the browser during the original input gesture.
		Input.use_accumulated_input = false


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		audio_gesture.emit()
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_F and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
			if not event.echo:
				fullscreen_requested.emit()
			return
		if context == Context.PAUSED and event.physical_keycode in [KEY_SPACE, KEY_Z, KEY_ENTER]:
			if not event.echo:
				menu_confirmed.emit()
			controls.suppress_menu_confirm()
			return
	if event.is_action_pressed(&"sound") and not event.is_echo():
		sound_requested.emit()
		return
	controls.observe(event)
	if event is InputEventScreenTouch:
		_pointer(event.index, event.position, event.pressed)
		if event.pressed:
			controls.touch_seen = true
	elif event is InputEventScreenDrag:
		controls.drag(event.index, event.position, context == Context.CLASSROOM)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer(-1, event.position, event.pressed)
	elif event is InputEventMouseMotion:
		controls.drag(-1, event.position, context == Context.CLASSROOM)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		touch_requested.emit()


func _pointer(id: int, point: Vector2, pressed: bool) -> void:
	if not pressed:
		controls.release(id)
		if context == Context.PAUSED:
			menu_pointer.emit(id, point, false)
	elif context != Context.COMPLETE and point.distance_to(ViewSettings.PAUSE_CENTER) <= 28:
		pause_requested.emit()
	elif context == Context.PAUSED:
		menu_pointer.emit(id, point, true)
	elif context == Context.COMPLETE:
		completion_dismissed.emit()
	elif not controls.press(id, point, context == Context.CLASSROOM) and context == Context.CORRIDOR:
		corridor_tapped.emit(point)
