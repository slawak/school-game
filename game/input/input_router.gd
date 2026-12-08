extends Node
## Routes immediate gestures separately from actions sampled by the physics loop.

signal audio_gesture
signal fullscreen_requested
signal sound_requested
signal touch_requested
signal stats_requested
signal pause_requested
signal menu_confirmed
signal menu_pointer(id: int, point: Vector2, pressed: bool)
signal corridor_tapped(point: Vector2)

enum Context { CORRIDOR, CLASSROOM, PAUSED }

const GameInput = preload("res://input/game_input.gd")

var controls := GameInput.new()
var context := Context.CORRIDOR


func _ready() -> void:
	Input.joy_connection_changed.connect(controls.joy_connection_changed)
	get_window().size_changed.connect(_resize)
	_resize()
	if OS.has_feature("web"):
		# Fullscreen must reach the browser during the original input gesture.
		Input.use_accumulated_input = false


func _resize() -> void:
	var window := get_window()
	var was_portrait := controls.portrait
	controls.configure_display(window.size)
	if controls.portrait != was_portrait:
		controls.reset_contacts()
	var aspect := Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH if controls.portrait else Window.CONTENT_SCALE_ASPECT_KEEP
	if window.content_scale_aspect != aspect:
		window.content_scale_aspect = aspect
	var offset := controls.stage_offset()
	var stage := get_parent() as Node2D
	stage.position = offset
	stage.get_node("Interface").offset = offset
	stage.get_node("Interface/PauseMenu").configure_display(controls)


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
		if event.pressed:
			controls.touch_seen = true
		_pointer(event.index, event.position - controls.stage_offset(), event.pressed)
	elif event is InputEventScreenDrag:
		controls.drag(event.index, event.position - controls.stage_offset(), context == Context.CLASSROOM)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer(-1, event.position - controls.stage_offset(), event.pressed)
	elif event is InputEventMouseMotion:
		controls.drag(-1, event.position - controls.stage_offset(), context == Context.CLASSROOM)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		touch_requested.emit()


func _pointer(id: int, point: Vector2, pressed: bool) -> void:
	if not pressed:
		controls.release(id)
		if context == Context.PAUSED:
			menu_pointer.emit(id, point, false)
	elif point.distance_to(controls.button_center(&"pause")) <= controls.button_radius(&"pause"):
		pause_requested.emit()
	elif point.distance_to(controls.button_center(&"stats")) <= controls.button_radius(&"stats"):
		stats_requested.emit()
	elif context == Context.PAUSED:
		menu_pointer.emit(id, point, true)
	elif not controls.press(id, point, context == Context.CLASSROOM) and context == Context.CORRIDOR:
		corridor_tapped.emit(point)
