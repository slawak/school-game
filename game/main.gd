extends Node2D
## Composes the game scenes and coordinates transitions, stamps, and preferences.

enum Phase { CORRIDOR, CLASSROOM, COMPLETE }

const ClassroomData = preload("res://data/classroom_data.gd")
const Classroom = preload("res://classroom/classroom.gd")
const Corridor = preload("res://hall/hall.gd")
const InputRouter = preload("res://input/input_router.gd")
const Hud = preload("res://ui/hud.gd")
const PauseMenu = preload("res://ui/pause_menu.gd")
const Sound = preload("res://audio/sound.gd")
const Preferences = preload("res://data/preferences.gd")
const StartupOptions = preload("res://data/startup_options.gd")
const WindowMode = preload("res://data/window_mode.gd")

@export var rooms: Array[ClassroomData] = []

@onready var corridor: Corridor = $Corridor
@onready var classroom: Classroom = $Classroom
@onready var input_router: InputRouter = $InputRouter
@onready var menu: PauseMenu = $Interface/PauseMenu
@onready var _hud: Hud = $Interface/Hud
@onready var _sound: Sound = $Sound

var phase := Phase.CORRIDOR
var room_index := 0
var paused := false
var sound_on := true
var cleared: Array[bool] = []

var _window := WindowMode.new()
var _preferences: Preferences
var _qa_run := false
var _audio_activated := not OS.has_feature("web")
var _audio_focused := true


func _ready() -> void:
	var startup := StartupOptions.new(OS.get_cmdline_user_args())
	_qa_run = startup.qa
	_preferences = Preferences.new(not _qa_run)
	for room in rooms:
		cleared.append(_preferences.has_stamp(room.stamp_key))
	corridor.configure(rooms, cleared)
	sound_on = _preferences.sound_enabled() if startup.sound < 0 else startup.sound == 1
	input_router.controls.touch_enabled = _preferences.touch_enabled() if startup.touch < 0 else startup.touch == 1
	input_router.controls.touch_seen = startup.touch == 1
	if startup.fullscreen >= 0:
		_window.apply_startup(startup.fullscreen == 1)
	_connect_components()
	_refresh()
	if _qa_run:
		var runner := Node.new()
		runner.set_script(load("res://qa/playthrough.gd"))
		add_child.call_deferred(runner)


func _connect_components() -> void:
	corridor.entered.connect(_enter_classroom)
	classroom.cue_requested.connect(_sound.play_cue)
	classroom.stamp_earned.connect(_record_stamp)
	classroom.finished.connect(_finish_classroom)
	menu.selected.connect(_select_menu_option)
	input_router.audio_gesture.connect(func() -> void: _audio_activated = true)
	input_router.fullscreen_requested.connect(func() -> void: _window.toggle(true))
	input_router.sound_requested.connect(_toggle_sound)
	input_router.touch_requested.connect(_toggle_touch)
	input_router.pause_requested.connect(func() -> void: _set_paused(not paused))
	input_router.menu_confirmed.connect(func() -> void: menu.confirm(true))
	input_router.completion_dismissed.connect(_dismiss_completion)
	input_router.corridor_tapped.connect(corridor.tap_door)
	input_router.menu_pointer.connect(_menu_pointer)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_audio_focused = false
			if is_node_ready():
				input_router.controls.reset_contacts()
				if phase == Phase.CLASSROOM:
					_set_paused(true)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_audio_focused = true


func _physics_process(dt: float) -> void:
	var controls := input_router.controls
	controls.sample()
	if controls.pressed(&"pause") and phase != Phase.COMPLETE:
		_set_paused(not paused)
	if paused:
		menu.move_selection(int(controls.pressed(&"down")) - int(controls.pressed(&"up")))
		if controls.pressed(&"jump"):
			menu.confirm(false)
		elif controls.pressed(&"throw") and phase == Phase.CLASSROOM:
			_return_to_corridor()
	else:
		var confirm := controls.pressed(&"jump") or controls.pressed(&"throw")
		match phase:
			Phase.CORRIDOR: corridor.step(dt, controls.motion(), confirm)
			Phase.CLASSROOM: classroom.step(dt, controls)
			Phase.COMPLETE:
				if confirm:
					_dismiss_completion()
	_refresh()


func _enter_classroom(index: int) -> void:
	room_index = index
	phase = Phase.CLASSROOM
	input_router.context = InputRouter.Context.CLASSROOM
	corridor.hide()
	classroom.enter(rooms[index])
	_sound.play_cue(Sound.Cue.DOOR)


func _record_stamp() -> void:
	cleared[room_index] = true
	_preferences.earn_stamp(rooms[room_index].stamp_key)
	_sound.play_cue(Sound.Cue.FINAL if _all_stamps() else Sound.Cue.CLEAR)


func _finish_classroom() -> void:
	_return_to_corridor()
	if _all_stamps():
		phase = Phase.COMPLETE
		input_router.context = InputRouter.Context.COMPLETE
		menu.show_complete(rooms.size())


func _return_to_corridor() -> void:
	corridor.return_from(room_index, classroom.student.facing)
	classroom.leave()
	corridor.show()
	phase = Phase.CORRIDOR
	_set_paused(false)


func _dismiss_completion() -> void:
	phase = Phase.CORRIDOR
	_set_paused(false)


func _all_stamps() -> bool:
	return not cleared.is_empty() and not cleared.has(false)


func _set_paused(value: bool) -> void:
	if value != paused:
		input_router.controls.reset_contacts()
	paused = value
	_window.needs_gesture = false
	if paused:
		input_router.context = InputRouter.Context.PAUSED
		menu.open(phase == Phase.CLASSROOM)
	else:
		input_router.context = InputRouter.Context.CLASSROOM if phase == Phase.CLASSROOM else InputRouter.Context.CORRIDOR
		menu.hide()


func _menu_pointer(id: int, point: Vector2, pressed: bool) -> void:
	if pressed:
		menu.press(id, point)
	else:
		menu.release(id, point)


func _select_menu_option(option: PauseMenu.Option, by_gesture: bool) -> void:
	match option:
		PauseMenu.Option.RESUME: _set_paused(false)
		PauseMenu.Option.SOUND: _toggle_sound()
		PauseMenu.Option.TOUCH: _toggle_touch()
		PauseMenu.Option.FULLSCREEN: _window.toggle(by_gesture)
		PauseMenu.Option.CORRIDOR: _return_to_corridor()
		PauseMenu.Option.QUIT: get_tree().quit()


func _toggle_sound() -> void:
	sound_on = not sound_on
	_preferences.set_sound(sound_on)
	_refresh()
	if sound_on:
		_sound.play_cue(Sound.Cue.SELECT)


func _toggle_touch() -> void:
	var controls := input_router.controls
	controls.touch_enabled = not controls.touch_enabled
	controls.reset_contacts()
	_preferences.set_touch(controls.touch_enabled)


func _refresh() -> void:
	var track: AudioStream
	if phase == Phase.CORRIDOR:
		track = Sound.HALL_MUSIC
	elif phase == Phase.CLASSROOM and not classroom.finishing:
		track = classroom.data.music
	_sound.sync(sound_on and _audio_activated and not _qa_run, track, paused or not _audio_focused)
	var near := corridor.nearest_door() if phase == Phase.CORRIDOR else -1
	var controls := input_router.controls
	_hud.present(controls, classroom if phase == Phase.CLASSROOM else null, rooms[near] if near >= 0 else null, cleared.count(true), rooms.size(), paused, phase == Phase.COMPLETE)
	if paused:
		menu.refresh(sound_on, controls.touch_mode(), _window.is_fullscreen(), _window.needs_gesture)
