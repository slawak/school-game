extends Node
## Launch with tests/run-godot-test.sh to isolate the test's preferences and stamps.
const KEYS: Dictionary[StringName, Key] = {"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "jump": KEY_SPACE, "throw": KEY_X, "pause": KEY_P}
const PAD: Dictionary[StringName, JoyButton] = {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "jump": JOY_BUTTON_A, "throw": JOY_BUTTON_X, "pause": JOY_BUTTON_START}
const Game = preload("res://main.gd")
const Controls = preload("res://input/game_input.gd")
const Projectile = preload("res://classroom/projectile.gd")
const StageArt = preload("res://art/stage_art.gd")
const ActorArt = preload("res://art/actor_art.gd")
const Sound = preload("res://audio/sound.gd")
const Menu = preload("res://ui/pause_menu.gd")
const Hud = preload("res://ui/hud.gd")
const InputRouter = preload("res://input/input_router.gd")

var game: Game
var held: Array[StringName] = []
var profile := ""
var failure := ""
var ticks := 0

func _ready() -> void:
	call_deferred("_run")

func put(action: StringName, pressed: bool) -> void:
	if profile == "touch":
		var finger := InputEventScreenTouch.new()
		finger.index = Controls.BUTTONS.keys().find(action)
		finger.position = Controls.BUTTONS[action]
		finger.pressed = pressed
		get_viewport().push_input(finger, true)
	elif profile == "gamepad":
		var button := InputEventJoypadButton.new()
		button.button_index = PAD[action]
		button.pressed = pressed
		button.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(button)
	else:
		var key := InputEventKey.new()
		key.physical_keycode = KEYS[action]
		key.pressed = pressed
		Input.parse_input_event(key)

func drive(actions: Array[StringName], count := 1) -> void:
	for action in KEYS:
		if actions.has(action) != held.has(action):
			put(action, actions.has(action))
	held = actions.duplicate()
	Input.flush_buffered_events()
	for _i in count:
		await get_tree().physics_frame
		ticks += 1

func walk_to_class(index: int) -> bool:
	for _i in 400:
		var delta := game.rooms[index].door - game.corridor.feet
		if delta.length() < 45:
			await drive([], 2)
			await drive(["jump"], 2)
			await drive([], 10)
			return game.phase == Game.Phase.CLASSROOM and game.room_index == index
		var actions: Array[StringName] = []
		if absf(delta.x) > 10:
			actions.append("right" if delta.x > 0 else "left")
		if absf(delta.y) > 10:
			actions.append("down" if delta.y > 0 else "up")
		await drive(actions)
	return false

func clear_class(index: int) -> bool:
	if not await walk_to_class(index):
		failure = "door " + str(index)
		return false
	var initial: Vector2 = game.classroom.student.position
	await drive(["right", "jump"], 8)
	var rising: Vector2 = game.classroom.student.position
	await drive(["right"], 8)
	var released: Vector2 = game.classroom.student.position
	if rising.y >= initial.y or rising.x <= initial.x or released.x <= rising.x:
		failure = "simultaneous movement/jump " + profile
		return false
	await drive([], 60)
	var hold_jump := 0
	var seen_patterns: Dictionary[Projectile.Kind, bool] = {}
	var arena_ticks := 0
	for _i in 2600:
		var student := game.classroom.student
		if game.phase != Game.Phase.CLASSROOM:
			if seen_patterns.size() < 2:
				failure = "Expected two teacher attack patterns, saw " + str(seen_patterns)
				return false
			if not game.cleared[index] or game.phase != Game.Phase.CORRIDOR:
				failure = "Missing stamp or wrong phase after " + game.rooms[index].subject
				return false
			return true
		var actions: Array[StringName] = []
		if game.classroom.arena:
			arena_ticks += 1
			if student.position.x < 1480:
				actions.append("right")
			for shot in game.classroom.shots:
				if shot.kind != Projectile.Kind.PENCIL:
					seen_patterns[shot.kind] = true
			# Give the teacher time to demonstrate distinct attacks before throwing.
			if arena_ticks > 350:
				actions.append("throw")
		else:
			actions.append("right")
			if student.is_on_floor():
				for platform in game.classroom.data.platforms:
					var edge: float = platform.end.x - student.position.x
					if edge > 2 and edge < 45 and absf(student.position.y-platform.position.y) < 3:
						hold_jump = 28
			if hold_jump > 0:
				actions.append("jump")
				hold_jump -= 1
		await drive(actions)
	failure = "teacher " + str(index) + " timed out at " + str(game.classroom.student.position)
	return false

func _check_media() -> bool:
	var backgrounds: Array[Texture2D] = [StageArt.HALL]
	var actors: Array[Texture2D] = [ActorArt.STUDENT]
	var scores: Array[AudioStream] = [Sound.HALL_MUSIC]
	for room in game.rooms:
		backgrounds.append(room.background)
		actors.append(room.teacher_sprite)
		scores.append(room.music)
	for image in backgrounds:
		if image == null or image.get_size() != Vector2(1920, 1080):
			failure = "Missing HD background: " + str(image)
			return false
	for image in actors:
		if image == null or image.get_size() != Vector2(384, 160):
			failure = "Missing HD sprite sheet: " + str(image)
			return false
	for score in scores:
		var ogg := score as AudioStreamOggVorbis
		if ogg == null or ogg.get_length() <= 0.05 or not ogg.loop:
			failure = "Invalid looping score: " + str(score)
			return false
	for cue: AudioStreamOggVorbis in Sound.CUES.values():
		if cue == null or cue.get_length() <= 0.05 or cue.loop:
			failure = "Invalid sound cue: " + str(cue)
			return false
	return true


func _tap(position: Vector2, touch: bool = false) -> void:
	for pressed: bool in [true, false]:
		if touch:
			var finger := InputEventScreenTouch.new()
			finger.position = position
			finger.pressed = pressed
			get_viewport().push_input(finger, true)
		else:
			var mouse := InputEventMouseButton.new()
			mouse.position = position
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.pressed = pressed
			get_viewport().push_input(mouse, true)

func _check_options() -> bool:
	if not game.sound_on or game.input_router.controls.touch_visible() or game.input_router.controls.touch_mode() != "Auto":
		return false
	var resume: Vector2 = game.menu.row(0).get_center()
	var sound: Vector2 = game.menu.row(1).get_center()
	var touch: Vector2 = game.menu.row(2).get_center()
	_tap(Vector2(921,40))
	if not game.paused or game.input_router.controls.touch_mode() != "Auto":
		return false
	var version := str(ProjectSettings.get_setting("application/config/version"))
	if version.is_empty() or not game.menu.version_label.is_visible_in_tree() or game.menu.version_label.text != "v" + version:
		failure = "Missing or incorrect pause menu version"
		return false
	_tap(touch)
	if game.input_router.controls.touch_mode() != "Off":
		return false
	_tap(touch)
	if game.input_router.controls.touch_mode() != "Auto":
		return false
	_tap(sound)
	if game.sound_on:
		return false
	_tap(sound)
	if not game.sound_on:
		return false
	_tap(resume)
	_tap(Vector2(30,90), true)
	if not game.input_router.controls.touch_visible():
		return false
	_tap(Vector2(921,40))
	if not game.paused or game.input_router.controls.touch_mode() != "On":
		return false
	_tap(touch)
	_tap(Vector2(30,90), true)
	if game.input_router.controls.touch_visible() or game.input_router.controls.touch_mode() != "Off":
		return false
	_tap(touch)
	_tap(resume)
	return game.input_router.controls.touch_visible() and not game.paused

func _press_pad(action: StringName) -> void:
	await drive([action], 2)
	await drive([], 2)

func _check_gamepad_options() -> bool:
	profile = "gamepad"
	await _press_pad("pause")
	if not game.paused:
		return false
	await _press_pad("down")
	await _press_pad("jump")
	if game.sound_on:
		return false
	await _press_pad("jump")
	if not game.sound_on:
		return false
	await _press_pad("down")
	await _press_pad("jump")
	if game.input_router.controls.touch_mode() != "Off":
		return false
	await _press_pad("jump")
	if game.input_router.controls.touch_mode() != "On":
		return false
	await _press_pad("down")
	if game.menu.options[game.menu.selection] != Menu.Option.FULLSCREEN:
		return false
	await _press_pad("up")
	await _press_pad("up")
	await _press_pad("up")
	if game.menu.options[game.menu.selection] != Menu.Option.RESUME:
		failure = "Gamepad expected Resume, selected " + str(Menu.Option.keys()[game.menu.options[game.menu.selection]])
		return false
	await _press_pad("jump")
	if game.paused:
		failure = "Gamepad Resume did not close Pause"
	return not game.paused

func _check_term_return() -> bool:
	var hud := game.get_node("Interface/Hud") as Hud
	if game.phase != Game.Phase.CORRIDOR or game.paused or game.menu.visible:
		return false
	if game.input_router.context != InputRouter.Context.CORRIDOR or not hud.term_notice_visible:
		return false
	var start := game.corridor.feet
	var toward_center: StringName = &"right" if start.x < 480.0 else &"left"
	await drive([toward_center], 12)
	if game.corridor.feet.distance_to(start) < 1.0 or not hud.term_notice_visible:
		return false
	await drive([], 190)
	return not hud.term_notice_visible

func _run() -> void:
	game = get_parent() as Game
	print("Agent playthrough started")
	await drive([], 3)
	if game.cleared.has(true):
		push_error("Run tests/run-godot-test.sh with an isolated user data directory")
		get_tree().quit(1)
		return
	if not _check_media():
		push_error("FAIL media: " + failure)
		get_tree().quit(1)
		return
	print("PASS HD artwork and Vorbis audio")
	if not _check_options():
		push_error("FAIL pause settings: " + ("default sound or touch controls" if failure.is_empty() else failure))
		get_tree().quit(1)
		return
	print("PASS default sound, pause settings, and touch visibility")
	print("PASS pause menu version ", game.menu.version_label.text)
	if not await _check_gamepad_options():
		push_error("FAIL gamepad navigation or pause options: " + failure)
		get_tree().quit(1)
		return
	print("PASS gamepad pause navigation")
	var profiles := PackedStringArray(["keyboard", "touch", "gamepad"])
	var forced := OS.get_cmdline_user_args()
	for index in game.rooms.size():
		profile = profiles[index % profiles.size()]
		for candidate in profiles:
			if "--qa-" + candidate in forced:
				profile = candidate
		if not await clear_class(index):
			push_error("FAIL %s: %s" % [profile, failure])
			get_tree().quit(1)
			return
		await drive([], 2)
		print("PASS %s classroom %s at physics tick %d" % [profile,game.rooms[index].subject,ticks])
	if not await _check_term_return():
		push_error("FAIL final stamp did not return to a playable corridor with a temporary notice")
		get_tree().quit(1)
		return
	print("PASS final stamp returns directly to corridor with a temporary notice")
	print("PASS all")
	if OS.has_feature("web"):
		get_tree().quit(0)
		return
	profile = "gamepad"
	await _press_pad("pause")
	await _press_pad("up")
	if game.paused and game.menu.options[game.menu.selection] == Menu.Option.QUIT:
		print("Selecting native Quit with the gamepad")
		await _press_pad("jump")
	push_error("FAIL gamepad Quit did not close the native game")
	get_tree().quit(1)
