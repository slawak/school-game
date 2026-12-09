extends Node2D
## Composes the game scenes and coordinates transitions, stamps, and preferences.

enum Phase { CORRIDOR, CLASSROOM }

const TERM_NOTICE_TIME := 8.0
const POWER_NAMES := ["Science", "Arts & humanities", "Sports"]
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
var ranks: Array[int] = [0, 0, 0]
var equipped := -1
var _stats_open := false

var _window := WindowMode.new()
var _preferences: Preferences
var _qa_run := false
var _audio_activated := not OS.has_feature("web")
var _audio_focused := true
var _intro_left := 0.0
var _term_notice_left := 0.0
var _new_final_clear := false
var _reward_notice := ""
var _reward_time := 0.0


func _ready() -> void:
	var startup := StartupOptions.new(OS.get_cmdline_user_args())
	_qa_run = startup.qa
	_preferences = Preferences.new(not _qa_run)
	for room in rooms:
		cleared.append(_preferences.has_stamp(room.stamp_key))
	if not cleared.has(true) and not _preferences.intro_seen():
		_begin_intro()
	_rebuild_powers()
	equipped = _preferences.equipped()
	if equipped < 0 or equipped >= ranks.size() or ranks[equipped] == 0:
		equipped = _first_power()
	corridor.configure(rooms, cleared)
	var saved_floor := _preferences.floor_index()
	if saved_floor < 0 and not rooms.is_empty():
		var next := cleared.find(false)
		saved_floor = rooms[next if next >= 0 else rooms.size() - 1].floor_index
	corridor.restore_floor(saved_floor)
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
	classroom.combat_event.connect(_preferences.record_event)
	classroom.special_selected.connect(_select_power)
	corridor.floor_changed.connect(_preferences.set_floor)
	menu.selected.connect(_select_menu_option)
	input_router.audio_gesture.connect(func() -> void: _audio_activated = true)
	input_router.fullscreen_requested.connect(func() -> void: _window.toggle(true))
	input_router.sound_requested.connect(_toggle_sound)
	input_router.touch_requested.connect(_toggle_touch)
	input_router.pause_requested.connect(_toggle_pause)
	input_router.stats_requested.connect(_toggle_stats)
	input_router.menu_confirmed.connect(func() -> void: menu.confirm(true))
	input_router.corridor_tapped.connect(corridor.tap_door)
	input_router.menu_pointer.connect(_menu_pointer)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_audio_focused = false
			if is_node_ready():
				input_router.controls.reset_contacts()
				if phase == Phase.CLASSROOM and not paused:
					_set_paused(true)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_audio_focused = true


func _physics_process(dt: float) -> void:
	var controls := input_router.controls
	controls.sample()
	if controls.pressed(&"pause"):
		_toggle_pause()
		_refresh()
		return
	if controls.pressed(&"stats"):
		_toggle_stats()
		_refresh()
		return
	if paused:
		menu.move_selection(
			int(controls.pressed(&"right")) - int(controls.pressed(&"left")),
			int(controls.pressed(&"down")) - int(controls.pressed(&"up"))
		)
		if controls.pressed(&"jump"):
			menu.confirm(false)
		elif controls.pressed(&"throw"):
			if not menu.cancel_submenu():
				if _stats_open:
					_set_paused(false)
				elif phase == Phase.CLASSROOM:
					_return_to_corridor()
	else:
		_intro_left = maxf(0.0, _intro_left - dt)
		_term_notice_left = maxf(0.0, _term_notice_left - dt)
		if phase == Phase.CORRIDOR:
			_reward_time = maxf(0.0, _reward_time - dt)
		var confirm := controls.pressed(&"jump") or controls.pressed(&"throw")
		match phase:
			Phase.CORRIDOR: corridor.step(dt, controls.motion(), confirm)
			Phase.CLASSROOM: classroom.step(dt, controls)
	_refresh()


func _enter_classroom(index: int) -> void:
	if phase != Phase.CORRIDOR or paused or not corridor.can_enter(index):
		return
	_intro_left = 0.0
	_term_notice_left = 0.0
	_reward_time = 0.0
	_new_final_clear = false
	room_index = index
	phase = Phase.CLASSROOM
	input_router.context = InputRouter.Context.CLASSROOM
	corridor.hide()
	classroom.enter(rooms[index], ranks, equipped)
	_sound.play_cue(Sound.Cue.DOOR)


func _record_stamp() -> void:
	if cleared[room_index]:
		_sound.play_cue(Sound.Cue.CLEAR)
		return
	cleared[room_index] = true
	_preferences.earn_stamp(rooms[room_index].stamp_key)
	_rebuild_powers()
	var room := rooms[room_index]
	if not room.is_alien:
		var rank := ranks[room.reward_type]
		var power: String = Classroom.SPECIAL_NAMES[room.reward_type]
		_reward_notice = "%s unlocked" % power if rank == 1 else "%s upgraded to rank %d" % [power, rank]
		_reward_time = 6.0
	if equipped < 0:
		_select_power(_first_power())
	_new_final_clear = room.is_alien and _all_stamps()
	_sound.play_cue(Sound.Cue.FINAL if _new_final_clear else Sound.Cue.CLEAR)


func _finish_classroom() -> void:
	_return_to_corridor()
	if _new_final_clear:
		_term_notice_left = TERM_NOTICE_TIME
	_new_final_clear = false


func _return_to_corridor() -> void:
	corridor.return_from(room_index, classroom.student.facing)
	classroom.leave()
	corridor.show()
	phase = Phase.CORRIDOR
	_set_paused(false)


func _all_stamps() -> bool:
	return not cleared.is_empty() and not cleared.has(false)


func _set_paused(value: bool) -> void:
	if value != paused:
		input_router.controls.reset_contacts()
	paused = value
	_stats_open = false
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
		PauseMenu.Option.RESET: _reset_campaign()


func _rebuild_powers() -> void:
	ranks.fill(0)
	for i in rooms.size():
		if cleared[i] and not rooms[i].is_alien:
			ranks[rooms[i].reward_type] += 1


func _first_power() -> int:
	for i in ranks.size():
		if ranks[i] > 0:
			return i
	return -1


func _select_power(index: int) -> void:
	if index >= 0 and index < ranks.size() and ranks[index] > 0:
		equipped = index
		_preferences.set_equipped(index)


func _toggle_pause() -> void:
	if paused and menu.cancel_submenu():
		return
	_set_paused(not paused)


func _toggle_stats() -> void:
	if _stats_open:
		_set_paused(false)
		return
	_set_paused(true)
	_stats_open = true
	var total_floors: int = rooms[-1].floor_index + 1 if not rooms.is_empty() else 0
	var unlocked_floor := total_floors
	var next := cleared.find(false)
	if next >= 0:
		unlocked_floor = rooms[next].floor_index
	var lines := PackedStringArray()
	lines.append("Rooms cleared   %d / %d     ·     Floors cleared   %d / %d" % [cleared.count(true), rooms.size(), unlocked_floor, total_floors])
	lines.append("Next: " + rooms[next].subject if next >= 0 else "Signal silenced · School cured")
	for i in ranks.size():
		lines.append("%s   ·   %s" % [POWER_NAMES[i], "Rank %d" % ranks[i] if ranks[i] else "Locked"])
	lines.append("Pupil cures   %d     ·     Retries   %d" % [_preferences.stat("pupils_cured"), _preferences.stat("retries")])
	lines.append("Specials used   %d" % _preferences.stat("specials_used"))
	menu.open_stats(lines)


func _begin_intro() -> void:
	_intro_left = 8.0
	_preferences.mark_intro_seen()


func _reset_campaign() -> void:
	if phase == Phase.CLASSROOM:
		classroom.leave()
	cleared.fill(false)
	ranks.fill(0)
	equipped = -1
	room_index = 0
	_reward_time = 0.0
	_term_notice_left = 0.0
	_new_final_clear = false
	_preferences.reset_campaign()
	_begin_intro()
	phase = Phase.CORRIDOR
	corridor.configure(rooms, cleared)
	corridor.restore_floor(0)
	corridor.show()
	_set_paused(false)
	_refresh()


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
	var gear := "Special locked" if equipped < 0 else "%s · Rank %d" % [POWER_NAMES[equipped], ranks[equipped]]
	_hud.intro_visible = _intro_left > 0
	_hud.present(controls, classroom if phase == Phase.CLASSROOM else null, rooms[near] if near >= 0 else null,
			cleared.count(true), rooms.size(), paused, _term_notice_left > 0.0, corridor.floor_title(), corridor.prompt(), gear, _reward_notice if _reward_time > 0 else "")
	if paused:
		menu.refresh(sound_on, controls.touch_mode(), _window.is_fullscreen(), _window.needs_gesture)
