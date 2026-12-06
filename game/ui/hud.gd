extends Node2D
## Draws status and touch controls using the active scene's read-only display state.

const Classroom = preload("res://classroom/classroom.gd")
const ClassroomData = preload("res://data/classroom_data.gd")
const GameInput = preload("res://input/game_input.gd")
const Paint = preload("res://ui/paint.gd")
const ViewSettings = preload("res://data/view_settings.gd")

var _controls: GameInput
var _classroom: Classroom
var _nearby: ClassroomData
var _stamps := 0
var _stamp_total := 0
var _paused := false
var term_notice_visible := false


func present(controls: GameInput, classroom: Classroom, nearby: ClassroomData, stamps: int, total: int, paused: bool, term_notice: bool) -> void:
	_controls = controls
	_classroom = classroom
	_nearby = nearby
	_stamps = stamps
	_stamp_total = total
	_paused = paused
	term_notice_visible = term_notice
	queue_redraw()


func _draw() -> void:
	if _controls == null:
		return
	var in_class := _classroom != null
	var accent := _classroom.data.accent if in_class else Color("#F7C667")
	draw_rect(Rect2(18, 16, 280, 56), Paint.INK)
	draw_rect(Rect2(18, 16, 5, 56), accent)
	Paint.label(self, Vector2(33, 38), "AFTER CLASS", 17, Color("#FFDC9D"))
	var detail := "SCHOOL CORRIDOR   /   %d OF %d STAMPS" % [_stamps, _stamp_total]
	if in_class:
		detail = _classroom.data.subject.to_upper() + "   /   %d HP" % _classroom.student.hp
	Paint.label(self, Vector2(33, 59), detail, 14)
	var center := ViewSettings.PAUSE_CENTER
	draw_circle(center, 23, Paint.INK)
	for x: int in [-5, 5]:
		draw_line(center + Vector2(x, -8), center + Vector2(x, 8), Paint.TEXT, 3)
	if in_class:
		_draw_classroom(accent)
	else:
		_draw_door_prompt()
		if term_notice_visible and not _paused:
			Paint.chip(self, Rect2(320, 79, 320, 36), "TERM COMPLETE   ·   %d/%d stamps" % [_stamps, _stamp_total], 16)
	if not _paused:
		_draw_input_hint()
		if _controls.touch_visible():
			_draw_controls(in_class)


func _draw_classroom(accent: Color) -> void:
	var teacher := _classroom.teacher
	if _classroom.arena and teacher.hp > 0:
		Paint.chip(self, Rect2(350, 18, 260, 32), _classroom.data.teacher_name, 16)
		draw_rect(Rect2(350, 50, 260, 6), Paint.INK)
		draw_rect(Rect2(350, 50, 260 * clampf(float(teacher.hp) / teacher.MAX_HP, 0, 1), 6), accent)
	if _classroom.toast_time > 0:
		Paint.chip(self, Rect2(330, 79, 300, 32), _classroom.toast, 16)


func _draw_door_prompt() -> void:
	var help := "Choose a classroom"
	if _nearby != null:
		var control := "Space"
		match _controls.device:
			GameInput.Device.GAMEPAD: control = "A"
			GameInput.Device.TOUCH: control = "Tap ENTER" if _controls.touch_visible() else "Tap the door"
		help = "Enter " + _nearby.subject + "   ·   " + control
	Paint.chip(self, Rect2(340, 424, 280, 32), help, 16)


func _draw_input_hint() -> void:
	var hint := "Arrows / WASD   ·   Space jump   ·   X throw"
	match _controls.device:
		GameInput.Device.GAMEPAD: hint = "Stick / D-pad   ·   A jump   ·   X throw"
		GameInput.Device.TOUCH:
			hint = "Hold a direction and tap a second control" if _controls.touch_visible() else "Touch controls are off   ·   Open Pause to enable"
	Paint.chip(self, Rect2(293, 495, 374, 27), hint, 14)


func _draw_controls(in_class: bool) -> void:
	for action in GameInput.BUTTONS:
		if not GameInput.button_visible(action, in_class):
			continue
		var p := GameInput.BUTTONS[action]
		var primary := action not in GameInput.DIRECTIONS
		var radius := 37 if primary else 28
		var active := _controls.held(action)
		draw_circle(p, radius, Color("#406b6f") if active else Color(0.08, 0.14, 0.20, 0.87))
		draw_arc(p, radius, 0, TAU, 40, Color("#ffd187") if primary else Color("#94b5b3"), 2, true)
		if primary:
			var caption := ("JUMP" if in_class else "ENTER") if action == &"jump" else "THROW"
			Paint.middle(self, p + Vector2(0, 5), caption, 15)
		else:
			var v := GameInput.DIRECTIONS[action]
			draw_colored_polygon(PackedVector2Array([p + v * 9, p - v * 5 + v.orthogonal() * 7, p - v * 5 - v.orthogonal() * 7]), Paint.TEXT)
