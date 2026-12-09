extends Node2D
## Draws status / touch controls in the same logical viewport as hit testing.

const Classroom = preload("res://classroom/classroom.gd")
const ClassroomData = preload("res://data/classroom_data.gd")
const GameInput = preload("res://input/game_input.gd")
const DISCIPLINES := ["Science", "Arts", "Sports"]
const Paint = preload("res://ui/paint.gd")

var _controls: GameInput
var _classroom: Classroom
var _nearby: ClassroomData
var _stamps := 0
var _stamp_total := 0
var _paused := false
var _floor := ""
var _prompt := ""
var _gear := ""
var _reward_notice := ""
var intro_visible := false
var term_notice_visible := false


func present(controls: GameInput, classroom: Classroom, nearby: ClassroomData, stamps: int, total: int, paused: bool, term_notice: bool, floor_name := "", hall_prompt := "", gear := "", reward_notice := "") -> void:
	_controls = controls
	_classroom = classroom
	_nearby = nearby
	_stamps = stamps
	_stamp_total = total
	_paused = paused
	_floor = floor_name
	_prompt = hall_prompt
	_gear = gear
	_reward_notice = reward_notice
	term_notice_visible = term_notice
	queue_redraw()


func _draw() -> void:
	if _controls == null:
		return
	var in_class := _classroom != null
	var accent := _classroom.data.accent if in_class else Color("#F7C667")
	if _controls.portrait:
		var offset := _controls.stage_offset().y
		draw_rect(Rect2(0, -offset, 960, offset), Paint.INK.darkened(0.35))
		draw_rect(Rect2(0, 540, 960, _controls.display_height - offset - 540), Paint.INK.darkened(0.2))
	var detail := "%s   /   %d of %d cured" % [_floor, _stamps, _stamp_total]
	if in_class:
		detail = "%s   /   %d HP" % [_classroom.data.subject, _classroom.student.hp]
	if _controls.portrait:
		var header_y := _controls.button_center(&"pause").y
		Paint.middle(self, Vector2(480, header_y - 10), "AFTER CLASS", 25, Color("#FFDC9D"))
		Paint.middle(self, Vector2(480, header_y + 32), detail, 31)
	else:
		draw_rect(Rect2(106, 16, 219, 51), Paint.INK)
		draw_rect(Rect2(106, 16, 4, 51), accent)
		Paint.label(self, Vector2(117, 38), "AFTER CLASS", 17, Color("#FFDC9D"))
		Paint.label(self, Vector2(117, 58), detail, 14)
	Paint.menu_button(self, _controls.button_center(&"pause"), _controls.button_radius(&"pause"), false)
	Paint.menu_button(self, _controls.button_center(&"stats"), _controls.button_radius(&"stats"), true)
	if in_class:
		_draw_classroom(accent)
	else:
		_draw_corridor()
	if not _paused:
		_draw_input_hint()
		if _controls.touch_visible():
			_draw_controls(in_class)


func _has_portrait_dock() -> bool:
	return _controls.portrait and _controls.button_center(&"up").y - _controls.button_radius(&"up") > 720


func _draw_classroom(accent: Color) -> void:
	var teacher := _classroom.teacher
	if _classroom.arena and teacher.hp > 0:
		var phase_label := "MIDPOINT" if _classroom.stage == "midfight" else "FINAL"
		var shield := "SHIELDED" if teacher.guarded else "OPEN"
		draw_rect(Rect2(332, 13, 527, 55), Paint.INK)
		Paint.label(self, Vector2(343, 35), "%s · %s" % [phase_label, _classroom.data.teacher_name], 17)
		Paint.label(self, Vector2(772, 35), shield, 14, Color("#ffcc83") if teacher.guarded else Color("#95e4bf"))
		Paint.label(self, Vector2(343, 58), "Weak: %s    ·    Resists: %s" % [DISCIPLINES[_classroom.weakness()], DISCIPLINES[_classroom.resistance()]], 15)
		draw_rect(Rect2(332, 66, 527, 5), Paint.INK.lightened(0.2))
		draw_rect(Rect2(332, 66, 527 * clampf(float(teacher.hp) / maxf(1, teacher.max_hp), 0, 1), 5), accent)
		if _classroom.data.is_alien and _classroom.stage == "final":
			for threshold: float in [1.0 / 3, 2.0 / 3]:
				draw_rect(Rect2(332 + roundf(527 * threshold), 65, 2, 7), Paint.TEXT)
	if _classroom.toast_time > 0:
		Paint.chip(self, Rect2(300, 75, 360, 32), _classroom.toast, 15)
	if not _gear.is_empty():
		if _has_portrait_dock():
			Paint.middle(self, Vector2(480, 599), _gear, 32)
		else:
			Paint.chip(self, Rect2(281, 451, 398, 31), _gear, 15)


func _draw_corridor() -> void:
	var story := ""
	if _stamps == _stamp_total and _stamp_total > 0:
		story = "Signal silenced · School cured"
	elif _floor == "Cellar":
		story = "Find the janitor. He knows how to reach the attic."
	elif _floor == "Attic":
		story = "The invaders are upstairs. Silence their signal."
	elif _stamps == 0:
		story = "Alien spores took over the school. Cure the staff and pupils."
	else:
		story = "Cure each classroom. Follow the alien signal upstairs."
	if not _paused:
		Paint.chip(self, Rect2(334, 16, 525, 37), story, 15)
		if not _reward_notice.is_empty():
			Paint.chip(self, Rect2(262, 76, 436, 32), _reward_notice, 16)
		elif intro_visible:
			_story_card("FIRST BELL", "The intercom crackles. Everyone repeats the same word.",
					"Only your lab partner left a note: start the cure in Math.")
		elif term_notice_visible:
			_story_card("LAST BELL", "The attic goes quiet. Downstairs, someone misses a note.",
					"Then the whole music room laughs. They are themselves again.")
	var help := _prompt
	if help.is_empty():
		help = "Walk to a classroom" if _nearby == null else "Enter " + _nearby.subject
	if _has_portrait_dock():
		Paint.middle(self, Vector2(480, 599), help, 32)
	else:
		Paint.chip(self, Rect2(310, 419, 340, 32), help, 16)


func _story_card(title: String, first: String, second: String) -> void:
	draw_rect(Rect2(164, 75, 632, 88), Paint.INK)
	Paint.middle(self, Vector2(480, 98), title, 18, Color("#FFDC9D"))
	Paint.middle(self, Vector2(480, 124), first, 17)
	Paint.middle(self, Vector2(480, 147), second, 17)


func _draw_input_hint() -> void:
	var hint: String
	if _classroom == null:
		match _controls.device:
			GameInput.Device.GAMEPAD: hint = "Stick / D-pad move   ·   A enter"
			GameInput.Device.TOUCH: hint = "Tap a door or stairs"
			_: hint = "Arrows / WASD move   ·   Space enter"
	else:
		match _controls.device:
			GameInput.Device.GAMEPAD: hint = "A jump · X throw · B duck · RB special · Up/Down cycle"
			GameInput.Device.TOUCH: hint = "Up / Down cycles special" if _controls.touch_visible() else "Open Menu for touch controls"
			_: hint = "Space jump · X throw · C duck · V special · Up/Down cycle"
	if _has_portrait_dock():
		if _classroom != null and _classroom.arena:
			hint = _classroom.teacher.cue_text()
		Paint.middle(self, Vector2(480, 656), hint, 28)
	else:
		Paint.chip(self, Rect2(264, 496, 432, 27), hint, 13)


func _draw_controls(in_class: bool) -> void:
	for action in GameInput.PLAY_BUTTONS:
		if not GameInput.button_visible(action, in_class):
			continue
		var p := _controls.button_center(action)
		var primary := action not in GameInput.DIRECTIONS
		var radius := _controls.button_radius(action)
		var active := _controls.held(action)
		draw_circle(p, radius, Color("#406b6f") if active else Color(0.08, 0.14, 0.20, 0.87))
		draw_arc(p, radius, 0, TAU, 40, Color("#ffd187") if primary else Color("#94b5b3"), 2, true)
		if primary:
			var caption: String = str(action).to_upper()
			if action == &"jump" and not in_class:
				caption = "ENTER"
			elif action == &"crouch":
				caption = "DUCK"
			Paint.middle(self, p + Vector2(0, radius * 0.14), caption, roundi(radius * 0.40))
		else:
			var v := GameInput.DIRECTIONS[action]
			draw_colored_polygon(PackedVector2Array([p + v * (radius * 0.38), p - v * (radius * 0.23) + v.orthogonal() * (radius * 0.31), p - v * (radius * 0.23) - v.orthogonal() * (radius * 0.31)]), Paint.TEXT)
