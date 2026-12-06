extends Node2D
## Owns pause navigation, hit regions, and the term-complete panel.

signal selected(option: Option, by_gesture: bool)

enum Option { RESUME, SOUND, TOUCH, FULLSCREEN, CORRIDOR, QUIT }

const Paint = preload("res://ui/paint.gd")
const ViewSettings = preload("res://data/view_settings.gd")
const MENU_ROW := Rect2(325, 150, 310, 44)
const MENU_STEP := 51
const NO_POINTER := -2

var selection := 0
var options: Array[Option] = []
var _fullscreen_pointer := NO_POINTER
var _complete := false
var _stamp_total := 0
var _sound := true
var _touch_mode := "Auto"
var _fullscreen := false
var _show_gesture_hint := false


func open(in_classroom: bool) -> void:
	selection = 0
	_fullscreen_pointer = NO_POINTER
	_complete = false
	options.assign([Option.RESUME, Option.SOUND, Option.TOUCH, Option.FULLSCREEN])
	if in_classroom:
		options.append(Option.CORRIDOR)
	if not OS.has_feature("web"):
		options.append(Option.QUIT)
	show()


func show_complete(stamp_total: int) -> void:
	_complete = true
	_stamp_total = stamp_total
	show()
	queue_redraw()


func refresh(sound: bool, touch_mode: String, fullscreen: bool, show_gesture_hint: bool) -> void:
	_sound = sound
	_touch_mode = touch_mode
	_fullscreen = fullscreen
	_show_gesture_hint = show_gesture_hint
	queue_redraw()


func move_selection(direction: int) -> void:
	selection = posmod(selection + direction, options.size())


func confirm(by_gesture: bool) -> void:
	selected.emit(options[selection], by_gesture)


func press(id: int, point: Vector2) -> void:
	for i in options.size():
		if row(i).has_point(point):
			selection = i
			if options[i] == Option.FULLSCREEN:
				_fullscreen_pointer = id
			else:
				confirm(true)
			return


func release(id: int, point: Vector2) -> void:
	if _fullscreen_pointer == id:
		_fullscreen_pointer = NO_POINTER
		if row(options.find(Option.FULLSCREEN)).has_point(point):
			selected.emit(Option.FULLSCREEN, true)


func row(index: int) -> Rect2:
	return Rect2(MENU_ROW.position + Vector2(0, index * MENU_STEP), MENU_ROW.size)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, ViewSettings.SIZE), Color(0.04, 0.07, 0.12, 0.76))
	if _complete:
		draw_rect(Rect2(290, 142, 380, 292), Paint.INK)
		draw_rect(Rect2(290, 142, 380, 4), Color("#FFD486"))
		Paint.middle(self, Vector2(480, 226), "TERM COMPLETE", 34)
		var message := "All three classroom stamps earned." if _stamp_total == 3 else "All %d classroom stamps earned." % _stamp_total
		Paint.middle(self, Vector2(480, 270), message, 18)
		Paint.chip(self, Rect2(363, 318, 234, 44), "Return to corridor", 18)
	elif not options.is_empty():
		var bottom := row(options.size() - 1).end.y
		draw_rect(Rect2(285, 74, 390, bottom - 74 + 45), Paint.INK)
		draw_rect(Rect2(285, 74, 390, 4), Color("#FFD486"))
		Paint.middle(self, Vector2(480, 125), "RECESS", 33)
		for i in options.size():
			var rect := row(i)
			Paint.chip(self, rect, _caption(options[i]), 17)
			if i == selection:
				draw_rect(rect, Color("#FFD486"), false, 2)
		var help := "Click, tap, or press F for fullscreen" if _show_gesture_hint else "↑ / ↓ or D-pad   ·   Space / A to select"
		Paint.middle(self, Vector2(480, bottom + 28), help, 15)


func _caption(option: Option) -> String:
	match option:
		Option.RESUME: return "Resume"
		Option.SOUND: return "Sound: " + ("On" if _sound else "Off")
		Option.TOUCH: return "Touch controls: " + _touch_mode
		Option.FULLSCREEN: return ("Exit fullscreen" if _fullscreen else "Fullscreen") + "   ·   F"
		Option.CORRIDOR: return "Return to corridor"
		Option.QUIT: return "Quit game"
	return ""
