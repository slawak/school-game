extends Node
## Launch with tests/run-godot-test.sh to isolate the test's preferences and stamps.
const KEYS: Dictionary[StringName, Key] = {"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "jump": KEY_SPACE, "throw": KEY_X, "pause": KEY_P, "special": KEY_V, "crouch": KEY_C, "stats": KEY_TAB}
const PAD: Dictionary[StringName, JoyButton] = {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN, "jump": JOY_BUTTON_A, "throw": JOY_BUTTON_X, "pause": JOY_BUTTON_BACK, "special": JOY_BUTTON_RIGHT_SHOULDER, "crouch": JOY_BUTTON_B, "stats": JOY_BUTTON_START}
const Classroom = preload("res://classroom/classroom.gd")
const ClassroomData = preload("res://data/classroom_data.gd")
const Pupil = preload("res://classroom/pupil.gd")
const Game = preload("res://main.gd")
const Controls = preload("res://input/game_input.gd")
const Projectile = preload("res://classroom/projectile.gd")
const StageArt = preload("res://art/stage_art.gd")
const ActorArt = preload("res://art/actor_art.gd")
const Sound = preload("res://audio/sound.gd")
const Menu = preload("res://ui/pause_menu.gd")
const Hud = preload("res://ui/hud.gd")
const InputRouter = preload("res://input/input_router.gd")
const ViewSettings = preload("res://data/view_settings.gd")

var game: Game
var held: Array[StringName] = []
var profile := ""
var failure := ""
var ticks := 0
var deep := false
var performed_moves := {}

func _ready() -> void:
	call_deferred("_run")

func put(action: StringName, pressed: bool) -> void:
	if profile == "touch":
		var finger := InputEventScreenTouch.new()
		finger.index = KEYS.keys().find(action)
		var controls := game.input_router.controls
		finger.position = controls.button_center(action) + controls.stage_offset()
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

func walk_near(target: Vector2, radius := 25.0) -> bool:
	for _i in 420:
		var delta: Vector2 = target - game.corridor.feet
		if delta.length() < radius:
			await drive([], 2)
			return true
		var actions: Array[StringName] = []
		if absf(delta.x) > 6:
			actions.append("right" if delta.x > 0 else "left")
		if absf(delta.y) > 6:
			actions.append("down" if delta.y > 0 else "up")
		await drive(actions)
	failure = "Unreachable corridor coordinate %s from %s" % [target, game.corridor.feet]
	return false


func use_stairs(direction: int, expected: int) -> bool:
	if not await walk_near(game.corridor.stair_position(direction)):
		return false
	await drive(["jump"], 2)
	await drive([], 5)
	return game.phase == Game.Phase.CORRIDOR and game.corridor.floor_index == expected


func try_door(index: int, allowed: bool, carry_stick := false) -> bool:
	if not await walk_near(game.corridor.door_position(index)):
		return false
	var equipped_before := game.equipped
	if carry_stick:
		await _move_stick(Vector2.UP)
	await drive(["jump"], 2)
	await drive([], 10)
	if carry_stick:
		await _move_stick(Vector2.ZERO)
		if game.classroom.equipped_special != equipped_before:
			failure = "Holding the stick while entering a door switched the equipped special"
			return false
	if allowed:
		return game.phase == Game.Phase.CLASSROOM and game.room_index == index
	return game.phase == Game.Phase.CORRIDOR


func verify_locks() -> bool:
	if game.corridor.floor_index != 0 or game.corridor.can_enter(1):
		return false
	if not await try_door(1, false):
		failure = "Locked second door accepted confirm"
		return false
	if not await use_stairs(1, 0):
		failure = "Early stairs bypassed the floor lock"
		return false
	_tap(game.corridor.door_position(1) - Vector2(0,32), true)
	await drive([], 165)
	return game.phase == Game.Phase.CORRIDOR


func course_actions() -> Array[StringName]:
	var room := game.classroom
	var student := room.student
	var actions: Array[StringName] = ["throw"]
	var target := room.data.world_width - 140.0
	for pupil in room.pupils:
		if pupil.hp > 0 and absf(pupil.position.x - student.position.x) < 280:
			target = pupil.position.x
			break
	if room.arena:
		target = room.data.teacher_feet.x - 130 if room.stage == "final" else room.mid_gate() + 140
	if target < student.position.x - 11:
		actions.append("left")
	elif target > student.position.x + 11:
		actions.append("right")
	# Stay facing the opponent while firing from a safe distance.
	if room.arena and student.position.x >= target - 6:
		actions.erase("left")
		actions.erase("right")
		if student.facing < 0: actions.append("right")
	elif not room.arena and absf(target - student.position.x) < 75 and student.position.y > room.data.platforms[0].position.y - 20:
		actions.erase("right")
		actions.erase("left")
		if target > student.position.x and student.facing < 0: actions.append("right")
		elif target < student.position.x and student.facing > 0: actions.append("left")
	return actions


func check_loadout(index: int) -> bool:
	var room := game.classroom
	if index == 0 and not game.cleared[0]:
		await drive(["special"],3)
		return room.equipped_special == -1 and room.special_cooldown <= 0.0
	var unlocked := []
	for i in room.special_ranks.size():
		if room.special_ranks[i] > 0: unlocked.append(i)
	if unlocked.is_empty() or not room.equipped_special in unlocked:
		return false
	var seen := {}
	for _i in unlocked.size():
		await drive([],3)
		await drive(["up"],2)
		seen[room.equipped_special] = true
	if seen.size() != unlocked.size(): return false
	# Rotate through actual unlocked families across the campaign and matrix.
	for _i in index % unlocked.size():
		await drive([], 2)
		await drive(["down"], 2)
	await drive([], 2)
	await drive(["special"], 3)
	var fired := false
	for shot in room.shots:
		if int(shot.kind) == int(Projectile.Kind.MIST) + room.equipped_special:
			fired = true
	return fired and room.special_cooldown > 0.0


func check_damage(room: Classroom) -> bool:
	var basic := Projectile.new(Vector2.ZERO,Vector2.ZERO,Projectile.Kind.PENCIL)
	var basic_damage: float = room.hit_power(basic)
	if not is_equal_approx(basic_damage,0.25 if room.teacher.guarded else 1.0): return false
	for i in 3:
		var shot := Projectile.new(Vector2.ZERO,Vector2.ZERO,Projectile.Kind.MIST + i, 1)
		var stronger := Projectile.new(Vector2.ZERO,Vector2.ZERO,shot.kind, 2)
		var ratio: float = room.hit_power(shot) / (shot.damage() * basic_damage)
		if i == room.weakness() and ratio <= 1: return false
		if i == room.resistance() and ratio >= 1: return false
		if i not in [room.weakness(), room.resistance()] and not is_equal_approx(ratio,1.0): return false
		if room.hit_power(stronger) <= room.hit_power(shot): return false
	return true


func check_alien_retry(room: Classroom) -> bool:
	if room.teacher.max_hp != 24 or room.teacher.hp != 24: return false
	for hp: float in [24.0, 16.1, 16.0, 8.1, 8.0, 1.0]:
		room.teacher.hp = hp
		var band := 0 if hp > 16 else (1 if hp > 8 else 2)
		if room.weakness() != (room.data.weakness + band) % 3: return false
		if room.resistance() != (room.data.resistance + band) % 3 or not check_damage(room): return false
	var cues := []
	var capture := func(cue: int) -> void: cues.append(cue)
	room.cue_requested.connect(capture)
	room.student.hp = 1
	room.student.invincible = 0
	room._hurt(room.student.position - Vector2(0, 12))
	await drive([], 10)
	var delayed := room.student.hp == 0 and cues == [Sound.Cue.DEFEAT]
	await drive([], 32)
	room.cue_requested.disconnect(capture)
	return delayed and cues == [Sound.Cue.DEFEAT, Sound.Cue.RETURN] and room.student.hp == room.student.MAX_HP and room.student.position.distance_to(room._checkpoint) < 6 and room.teacher.hp == 24 and room.shield_band() == 0


func check_quiet_entrance(room: Classroom) -> bool:
	var view_width := ViewSettings.SIZE.x
	var origin := room.student.position.x
	if room.data.world_width < 4 * view_width or room.mid_gate() - origin < 2 * view_width:
		failure = "Insufficient traversal before the carrier in " + room.data.subject
		return false
	var furniture := false
	for platform in room.data.platforms:
		if platform.position.x > origin and platform.end.x < view_width and platform.position.y < room.data.platforms[0].position.y:
			furniture = true
	if not furniture:
		failure = "No introductory furniture in " + room.data.subject
		return false
	# Wait past the spawn protection and a pupil's windup. Holding fire at spawn
	# must not engage either pupil or skip the quiet approach.
	var actions: Array[StringName] = []
	for interval in 18:
		if interval == 12: actions.append(&"throw")
		await drive(actions, 10)
		if room.arena or room.stage != "approach" or room.student.hp != room.student.MAX_HP or not is_zero_approx(room.camera_x):
			failure = "An encounter started while standing at the door in " + room.data.subject
			return false
		for pupil in room.pupils:
			if pupil.position.x - 44 <= room.camera_x + view_width or pupil.windup > 0 or pupil.dash > 0 or pupil.hp != pupil.max_hp:
				failure = "Pupil visible, active or hit from the entrance of " + room.data.subject
				return false
		for shot in room.shots:
			if not shot.friendly():
				failure = "Enemy fired into the quiet opening of " + room.data.subject
				return false
	await drive([], 1)
	return true


func clear_class(index: int) -> bool:
	var floor_index: int = game.rooms[index].floor_index
	if game.corridor.floor_index != floor_index:
		if not await use_stairs(1, floor_index):
			failure = "Unlocked stair to floor %d" % floor_index
			return false
		# The lower floor remains reachable in both directions.
		if floor_index == 1 and not (await use_stairs(-1,0) and await use_stairs(1,1)):
			failure = "Return trip on unlocked stairs"
			return false
	if not await try_door(index, true, index == 2):
		if failure.is_empty(): failure = "Door %d on floor %d" % [index, floor_index]
		return false
	var room := game.classroom
	if not await check_quiet_entrance(room):
		return false
	if index == 2:
		if not await _check_controller_in_classroom(): return false
		print("PASS physical stick drift, diagonals, rearming, held entry and uneven menu grid")
	if not await check_loadout(index):
		failure = "Special unlock, cycle, rank or cast: " + room.data.subject
		return false
	var start := room.student.position
	await drive(["right", "jump"], 8)
	var rising := room.student.position
	await drive(["right"], 8)
	if rising.y >= start.y or rising.x <= start.x or room.student.position.x <= rising.x:
		failure = "Simultaneous movement/jump " + profile
		return false
	await drive([], 60)
	await drive(["crouch"], 4)
	if not room.student.crouching:
		failure = "Grounded crouch " + profile
		return false
	await drive([], 2)
	if room.student.crouching:
		failure = "Released crouch " + profile
		return false
	var stages := PackedStringArray()
	var teacher_patterns := {}
	var first_move := {}
	var pupils_seen: Dictionary[int,Pupil] = {}
	var projectile_kinds := {}
	var ducked_volley := false
	var jumped_sweep := false
	var dodge_check := deep and index == 0 and not game.cleared[0]
	var saw_guard := false
	var saw_open := false
	var jump_hold := 0
	var boss_ticks := 0
	var previous_stage := ""
	for frame in 6000:
		if game.phase != Game.Phase.CLASSROOM:
			var wanted := PackedStringArray(["approach", "midfight", "escape", "second", "final", "cured"])
			if stages != wanted or not game.cleared[index] or not saw_open or not saw_guard:
				failure = "Stage/guard/stamp sequence for %s: %s" % [room.data.subject, stages]
				return false
			if pupils_seen.size() < 4:
				failure = "Expected infected pupils in both segments: %s" % str(pupils_seen.size())
				return false
			for pupil: Pupil in pupils_seen.values():
				if pupil.hp > 0:
					failure = "Uncured pupil at classroom exit"
					return false
			if teacher_patterns.size() < 2:
				failure = "Expected two actual teacher attack types: " + str(teacher_patterns)
				return false
			if first_move.size() != 2 or first_move["midfight"] == first_move["final"]:
				failure = "Identical or missing boss openers in " + room.data.subject
				return false
			if dodge_check and not (ducked_volley and jumped_sweep):
				failure = "Did not dodge both a head-high volley and a low sweep while vulnerable"
				return false
			if index > 0 and projectile_kinds.size() == 0:
				failure = "Special weapon failed to fire with " + profile
				return false
			return true
		if room.stage != previous_stage:
			stages.append(room.stage)
			previous_stage = room.stage
			boss_ticks = 0
			if room.data.is_alien and room.stage == "final" and not await check_alien_retry(room):
				failure = "Alien shield bands or checkpoint recovery"
				return false
		for pupil in room.pupils:
			pupils_seen[pupil.get_instance_id()] = pupil
		var actions := course_actions()
		var room_floor := room.data.platforms[0].position.y
		if room.arena and room.teacher.status == "attack":
			teacher_patterns[room.teacher.pattern] = true
			performed_moves[room.teacher.pattern] = true
			if not first_move.has(room.stage):
				first_move[room.stage] = room.teacher.pattern
		for shot in room.shots:
			if shot.kind in [Projectile.Kind.VOLLEY, Projectile.Kind.FALL, Projectile.Kind.GROUND]:
				var distance := absf(shot.position.x - room.student.position.x)
				if distance < 10 and room.student.invincible == 0:
					if shot.kind == Projectile.Kind.VOLLEY and room.student.crouching and absf(room.student.position.y - room_floor) < 3:
						ducked_volley = true
					if shot.kind == Projectile.Kind.GROUND and room.student.position.y < room_floor - 26:
						jumped_sweep = true
				if dodge_check and shot.kind == Projectile.Kind.GROUND and distance < 94 and room.student.is_on_floor():
					jump_hold = 24
			elif shot.kind in [Projectile.Kind.MIST, Projectile.Kind.CHORD, Projectile.Kind.RELAY]:
				projectile_kinds[shot.kind] = true
		if room.arena:
			if ((room.teacher.guarded and not saw_guard) or (not room.teacher.guarded and not saw_open)) and not check_damage(room):
				failure = "Damage, guard or weakness table: " + room.data.subject
				return false
			boss_ticks += 1
			saw_guard = saw_guard or room.teacher.guarded
			saw_open = saw_open or not room.teacher.guarded
			# Allow the first carrier to show two different attack lanes.
			if not first_move.has(room.stage) or (room.stage == "midfight" and (teacher_patterns.size() < 2 or (dodge_check and not (ducked_volley and jumped_sweep)))):
				actions.erase("throw")
			if dodge_check and room.teacher.pattern == Projectile.Kind.GROUND and room.teacher.windup > 0 and room.teacher.windup < 0.13 and room.student.is_on_floor():
				jump_hold = 24
			if room.teacher.pattern == Projectile.Kind.VOLLEY and room.teacher.guarded and boss_ticks > 70:
				actions.append("crouch")
		if index > 0 and frame % 45 == 0 and (not room.arena or (first_move.has(room.stage) and (room.stage != "midfight" or teacher_patterns.size() >= 2))):
			actions.append("special")
		if room.arena and room.data.is_alien and room.stage == "final":
			if room.equipped_special != room.weakness() and frame % 3 == 0:
				actions.append("up")
			if room.teacher.pattern == ClassroomData.BossMove.SPOTLIGHT and room.teacher.status in ["windup", "attack"]:
				# Walk clear of the locked beam and hold position until it fades.
				actions.erase("left")
				actions.erase("right")
				if absf(room.student.position.x - room.teacher.target_x) < 60:
					actions.append("right" if room.teacher.target_x < room.data.teacher_feet.x - 150 else "left")
			if room.teacher.pattern == ClassroomData.BossMove.STOMP and room.teacher.status == "attack" and room.teacher.feet.y > room_floor - 65 and room.student.is_on_floor():
				jump_hold = 24
		var x := room.student.position.x
		if room.student.is_on_floor() and (actions.has("left") or actions.has("right")):
			for platform in room.data.platforms:
				if platform.position.y >= room.student.position.y - 5: continue
				var distance: float = platform.position.x - x if actions.has("right") else x - platform.end.x
				if distance > -2 and distance < 46: jump_hold = 24
		if jump_hold > 0:
			actions.append("jump")
			jump_hold -= 1
		await drive(actions)
	failure = "%s stuck in %s, feet=%s, hp=%s, teacher=%s, pupils=%s" % [room.data.subject, room.stage,room.student.position,room.student.hp,room.teacher.hp,room.pupils.size()] + " dodge/evasion: %s/%s" % [ducked_volley, jumped_sweep]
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


func _check_phone_targets() -> bool:
	var controls := Controls.new()
	for screen: Vector2i in [Vector2i(844,390), Vector2i(667,375), Vector2i(390,844), Vector2i(360,800)]:
		controls.configure_display(screen)
		var scale_factor := minf(screen.x / ViewSettings.SIZE.x, screen.y / ViewSettings.SIZE.y)
		var previous: Array[StringName] = []
		for action in Controls.ACTIONS:
			var radius := controls.button_radius(action) * scale_factor
			var center := (controls.stage_offset() + controls.button_center(action)) * scale_factor
			if radius * 2 < 48 or center.x < radius or center.y < radius or center.x + radius > screen.x or center.y + radius > screen.y:
				failure = "%s at %s has diameter %.1f or exceeds screen bounds: %s" % [action, screen, 2 * radius, center]
				return false
			for other in previous:
				var separation := controls.button_center(other).distance_to(controls.button_center(action)) * scale_factor
				var gap := separation - radius - controls.button_radius(other) * scale_factor
				if gap < 4.0:
					failure = "%s and %s have only %.1f pixels of clearance at %s" % [action,other,gap,screen]
					return false
			previous.append(action)
	return true


func _tap(position: Vector2, touch: bool = false) -> void:
	position += game.input_router.controls.stage_offset()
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
	_tap(game.input_router.controls.button_center(&"pause"))
	if not game.paused or game.input_router.controls.touch_mode() != "Auto":
		return false
	var phone_layout := Controls.new()
	for screen: Vector2i in [Vector2i(667,375), Vector2i(360,800)]:
		phone_layout.configure_display(screen)
		game.menu.controls = phone_layout
		var row_size := game.menu.row(0).size * minf(screen.x / ViewSettings.SIZE.x, screen.y / ViewSettings.SIZE.y)
		game.menu.controls = game.input_router.controls
		if minf(row_size.x, row_size.y) < 48:
			failure = "Pause menu touch target too small at %s: %s" % [screen, row_size]
			return false
	var resume: Vector2 = game.menu.row(0).get_center()
	var sound: Vector2 = game.menu.row(1).get_center()
	var touch: Vector2 = game.menu.row(2).get_center()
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
	_tap(Vector2(20,205), true)
	if not game.input_router.controls.touch_visible():
		return false
	_tap(game.input_router.controls.button_center(&"pause"))
	if not game.paused or game.input_router.controls.touch_mode() != "On":
		return false
	_tap(touch)
	_tap(Vector2(20,205), true)
	if game.input_router.controls.touch_visible() or game.input_router.controls.touch_mode() != "Off":
		return false
	_tap(touch)
	_tap(resume)
	return game.input_router.controls.touch_visible() and not game.paused

func _press_button(action: StringName) -> void:
	await drive([action], 2)
	await drive([], 2)

# Input through the real Godot event path, independent of the project's bindings.
func _move_stick(position: Vector2, frames := 2) -> void:
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = position.x if axis == JOY_AXIS_LEFT_X else position.y
		Input.parse_input_event(event)
	await drive([], frames)


func _selected(option: Menu.Option) -> bool:
	return game.menu.options[game.menu.selection] == option


func _check_controller_in_classroom() -> bool:
	var original_profile := profile
	profile = "gamepad"
	await _press_button("pause")
	if not game.paused or game.menu.page != Menu.Page.PAUSE:
		failure = "Xbox View did not open the menu"
		return false
	# At the bottom of the longer column, right chooses the last present row.
	var count := game.menu.options.size()
	var rows := ceili(count / 2.0)
	await _press_button("up")
	if game.menu.selection != rows - 1:
		failure = "Up did not wrap in the current menu column"
		return false
	await _press_button("right")
	if game.menu.selection != count - 1:
		failure = "Right did not reach the bottom of the neighbouring column"
		return false
	profile = "keyboard"
	await _press_button("left")
	if game.menu.selection != count - rows - 1:
		failure = "Left did not preserve the neighbouring row"
		return false
	await _press_button("pause")
	var room := game.classroom
	var initial := room.equipped_special
	# Two natural unlocks by Literature make even one accidental switch visible.
	for position: Vector2 in [Vector2(0, -0.24), Vector2(0, -0.61), Vector2.ZERO,
			Vector2(0.71, 0.71), Vector2(0.86, 0.75), Vector2(0, 0.80), Vector2.ZERO]:
		await _move_stick(position)
		if room.equipped_special != initial:
			failure = "Stick drift or diagonal changed special at " + str(position)
			return false
	await _move_stick(Vector2(0, -0.92))
	var next := room.equipped_special
	if next == initial:
		failure = "Deliberate up tilt did not switch special"
		return false
	for _tick in 45:
		await drive([], 1)
		if room.equipped_special != next:
			failure = "Holding the stick advanced more than once"
			return false
	for strength: float in [-0.67, -0.90, -0.46, -0.98, 0.96, -0.98]:
		await _move_stick(Vector2(0, strength))
		if room.equipped_special != next:
			failure = "Stick repeated before returning to neutral"
			return false
	# Digital buttons remain usable even when the analog direction is latched.
	for input_profile: String in ["gamepad", "keyboard", "touch"]:
		profile = input_profile
		await _press_button("down")
		if room.equipped_special != initial:
			failure = input_profile + " was blocked by the held analog stick"
			return false
		await _press_button("up")
		if room.equipped_special != next:
			failure = input_profile + " up did not produce exactly one switch"
			return false
	await _move_stick(Vector2(0, -0.18))
	await _move_stick(Vector2(0, 0.92))
	var returned := room.equipped_special == initial
	await _move_stick(Vector2.ZERO)
	profile = original_profile
	if not returned: failure = "Neutral did not rearm the down gesture"
	return returned


func _check_gamepad_options() -> bool:
	profile = "gamepad"
	await _press_button("stats")
	if not game.paused or game.menu.page != Menu.Page.STATS:
		failure = "Xbox Menu button did not open Stats"
		return false
	# A longer report puts Previous/Next and Close side by side.
	var report := PackedStringArray()
	report.resize(Menu.LINES_PER_PAGE + 1)
	report.fill("A test record")
	game.menu.open_stats(report)
	await _press_button("right")
	if not _selected(Menu.Option.NEWER): return false
	await _press_button("jump")
	await _press_button("right")
	if not _selected(Menu.Option.OLDER): return false
	await _press_button("left")
	if not _selected(Menu.Option.RESUME): return false
	await _press_button("stats")
	await _press_button("pause")
	if not game.paused or game.menu.page != Menu.Page.PAUSE:
		failure = "Xbox View button did not open the menu"
		return false
	# A modest stick tilt remains sufficient to select an ordinary menu item.
	await _move_stick(Vector2(0, 0.45))
	await _move_stick(Vector2.ZERO)
	if not _selected(Menu.Option.SOUND): return false
	await _press_button("jump")
	if game.sound_on: return false
	await _press_button("jump")
	if not game.sound_on: return false
	await _press_button("down")
	await _press_button("jump")
	if game.input_router.controls.touch_mode() != "Off": return false
	await _press_button("jump")
	if game.input_router.controls.touch_mode() != "On": return false
	await _press_button("up")
	await _press_button("up")
	await _press_button("right")
	if not _selected(Menu.Option.FULLSCREEN): return false
	await _press_button("down")
	if not _selected(Menu.Option.RESET): return false
	await _press_button("jump")
	await _press_button("right")
	if game.menu.page != Menu.Page.RESET_CONFIRM or not _selected(Menu.Option.RESET): return false
	await _press_button("left")
	if not _selected(Menu.Option.CANCEL): return false
	await _press_button("jump")
	if game.menu.page != Menu.Page.PAUSE or not _selected(Menu.Option.RESET): return false
	await _press_button("left")
	if not _selected(Menu.Option.SOUND): return false
	await _press_button("up")
	await _press_button("jump")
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
	await drive([], ceili(Game.TERM_NOTICE_TIME * Engine.physics_ticks_per_second) + 2)
	return not hud.term_notice_visible

func check_reset() -> bool:
	if game.cleared.count(true) != 15 or game.ranks[0] + game.ranks[1] + game.ranks[2] != 14:
		failure = "Final campaign clear/rank count"
		return false
	var sound := game.sound_on
	var touch := game.input_router.controls.touch_enabled
	_tap(game.input_router.controls.button_center(&"stats"), true)
	if not game.paused or game.menu.page != Menu.Page.STATS:
		failure = "Stats did not open"
		return false
	_tap(game.menu.row(game.menu.options.find(Menu.Option.RESUME)).get_center())
	_tap(game.input_router.controls.button_center(&"pause"))
	_tap(game.menu.row(game.menu.options.find(Menu.Option.RESET)).get_center())
	if game.menu.page != Menu.Page.RESET_CONFIRM or not game.cleared.has(true):
		failure = "Reset must require confirmation"
		return false
	_tap(game.menu.row(game.menu.options.find(Menu.Option.CANCEL)).get_center())
	if game.menu.page != Menu.Page.PAUSE or game.cleared.count(true) != 15:
		failure = "Cancelling reset lost progress"
		return false
	_tap(game.menu.row(game.menu.options.find(Menu.Option.RESET)).get_center())
	_tap(game.menu.row(game.menu.options.find(Menu.Option.RESET)).get_center())
	await drive([],3)
	return game._hud.intro_visible and not game.cleared.has(true) and game.ranks == [0,0,0] and game.equipped == -1 and game.corridor.floor_index == 0 and not game.corridor.can_enter(1) and sound == game.sound_on and touch == game.input_router.controls.touch_enabled


func _run() -> void:
	game = get_parent() as Game
	print("Agent playthrough started")
	await drive([], 3)
	if not game._hud.intro_visible or not _check_phone_targets():
		push_error("FAIL phone controls: " + failure)
		get_tree().quit(1)
		return
	print("PASS phone targets are large, separated and inside landscape and portrait screens")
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
	print("PASS physical Xbox Menu/Stats mapping and two-column navigation")
	if game.rooms.size() != 15 or not await verify_locks():
		push_error("FAIL fresh campaign gates: " + failure)
		get_tree().quit(1)
		return
	print("PASS fresh campaign gates")
	var profiles := PackedStringArray(["keyboard", "touch", "gamepad"])
	var forced := OS.get_cmdline_user_args()
	deep = not ("--qa-keyboard" in forced or "--qa-touch" in forced or "--qa-gamepad" in forced)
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
		if deep and index == 0:
			var first_ranks := game.ranks.duplicate()
			if not await clear_class(index) or game.ranks != first_ranks or game.cleared.count(true) != 1:
				push_error("FAIL replay duplicated rewards or blocked: " + failure)
				get_tree().quit(1)
				return
			await drive([], 2)
			print("PASS live duck/jump dodges and replay without duplicate upgrade")
	if not await _check_term_return():
		push_error("FAIL final stamp did not return to a playable corridor with a temporary notice")
		get_tree().quit(1)
		return
	if performed_moves.size() != ClassroomData.BossMove.size():
		push_error("FAIL campaign did not exercise every boss move: %s" % str(performed_moves.keys()))
		get_tree().quit(1)
		return
	print("PASS observed all ", performed_moves.size(), " boss moves with distinct midpoint and final openers")
	print("PASS final stamp returns directly to corridor with a temporary notice")
	if not await check_reset():
		push_error("FAIL confirmed progress reset: " + failure)
		get_tree().quit(1)
		return
	print("PASS stats, reset cancellation, complete reset and option preservation")
	print("PASS all")
	if OS.has_feature("web"):
		get_tree().quit(0)
		return
	profile = "gamepad"
	await _press_button("pause")
	await _press_button("right")
	await _press_button("up")
	if game.paused and _selected(Menu.Option.QUIT):
		print("Selecting native Quit with the gamepad")
		await _press_button("jump")
	push_error("FAIL gamepad Quit did not close the native game")
	get_tree().quit(1)
