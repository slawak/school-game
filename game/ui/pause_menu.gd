extends Node2D
## Pause, campaign report, and deliberate two-step progress reset share the
## same keyboard/gamepad selection model and touch hit rectangles.

signal selected(option: Option, by_gesture: bool)

enum Page { PAUSE, STATS, RESET_CONFIRM }
enum Option { RESUME, SOUND, TOUCH, FULLSCREEN, CORRIDOR, QUIT, RESET, CANCEL, OLDER, NEWER }

const Paint = preload("res://ui/paint.gd")
const GameInput = preload("res://input/game_input.gd")
const ViewSettings = preload("res://data/view_settings.gd")
const NO_POINTER := -2
const LINES_PER_PAGE := 9

@onready var version_label: Label = $Version

var controls: GameInput
var selection := 0
var options: Array[Option] = []
var page := Page.PAUSE
var _fullscreen_pointer := NO_POINTER
var _sound := true
var _touch_mode := "Auto"
var _fullscreen := false
var _show_gesture_hint := false
var _in_classroom := false
var _report := PackedStringArray()
var _report_page := 0


func _ready() -> void:
	version_label.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	configure_display(controls)


func configure_display(input: GameInput) -> void:
	controls = input
	if version_label != null:
		var upright := controls != null and controls.portrait
		version_label.position = Vector2(325, 82 if upright else 70)
		version_label.add_theme_font_size_override("font_size", 26 if upright else 15)
	queue_redraw()


func open(in_classroom: bool) -> void:
	_in_classroom = in_classroom
	page = Page.PAUSE
	selection = 0
	_fullscreen_pointer = NO_POINTER
	options.assign([Option.RESUME, Option.SOUND, Option.TOUCH, Option.FULLSCREEN])
	if in_classroom:
		options.append(Option.CORRIDOR)
	options.append(Option.RESET)
	if not OS.has_feature("web"):
		options.append(Option.QUIT)
	version_label.show()
	show()
	queue_redraw()


func open_stats(lines: PackedStringArray) -> void:
	page = Page.STATS
	_report = lines
	_report_page = 0
	_set_report_options()
	version_label.hide()
	show()
	queue_redraw()


func _set_report_options() -> void:
	options.assign([Option.RESUME])
	if (_report_page + 1) * LINES_PER_PAGE < _report.size():
		options.append(Option.NEWER)
	if _report_page > 0:
		options.append(Option.OLDER)
	selection = 0


func refresh(sound: bool, touch_mode: String, fullscreen: bool, show_gesture_hint: bool) -> void:
	_sound = sound
	_touch_mode = touch_mode
	_fullscreen = fullscreen
	_show_gesture_hint = show_gesture_hint
	queue_redraw()


func _rows_per_column() -> int:
	return maxi(1, ceili(options.size() / 2.0)) if page == Page.PAUSE else 1


func move_selection(horizontal: int, vertical: int) -> void:
	if options.is_empty() or (horizontal == 0 and vertical == 0):
		return
	var rows := _rows_per_column()
	var column := floori(float(selection) / rows)
	var row_index := selection % rows
	if horizontal != 0:
		var next_column_start := (column + horizontal) * rows
		if next_column_start >= 0 and next_column_start < options.size():
			selection = mini(next_column_start + row_index, options.size() - 1)
	elif rows == 1:
		# Report and confirmation pages also accept their original up/down navigation.
		selection = posmod(selection + vertical, options.size())
	else:
		var column_start := column * rows
		var column_size := mini(rows, options.size() - column_start)
		selection = column_start + posmod(row_index + vertical, column_size)


func cancel_submenu() -> bool:
	if page != Page.RESET_CONFIRM:
		return false
	open(_in_classroom)
	selection = options.find(Option.RESET)
	return true


func confirm(by_gesture: bool) -> void:
	if options.is_empty():
		return
	var option := options[selection]
	match option:
		Option.CANCEL:
			cancel_submenu()
		Option.RESET:
			if page == Page.RESET_CONFIRM:
				selected.emit(Option.RESET, by_gesture)
			else:
				page = Page.RESET_CONFIRM
				options.assign([Option.CANCEL, Option.RESET])
				selection = 0
				version_label.hide()
		Option.NEWER, Option.OLDER:
			_report_page += 1 if option == Option.NEWER else -1
			_set_report_options()
		_:
			selected.emit(option, by_gesture)
	queue_redraw()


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
		var index := options.find(Option.FULLSCREEN)
		if index >= 0 and row(index).has_point(point):
			selected.emit(Option.FULLSCREEN, true)


func row(index: int) -> Rect2:
	var upright := controls != null and controls.portrait
	var height := 130.0 if upright else 85.0
	var gap := 18.0 if upright else 8.0
	var columns := 2
	var rows := _rows_per_column()
	var top := 145.0 if upright else 102.0
	if page == Page.STATS:
		top = 565.0 if upright else 370.0
		columns = maxi(1, options.size())
	elif page == Page.RESET_CONFIRM:
		top = 360.0 if upright else 308.0
	var width := minf(424.0 if upright else 350.0, ((872.0 if upright else 720.0) - (columns - 1) * gap) / columns)
	var left := 480 - (width * columns + gap * (columns - 1)) * 0.5
	return Rect2(left + floori(float(index) / rows) * (width + gap), top + (index % rows) * (height + gap), width, height)


func _draw() -> void:
	var upright := controls != null and controls.portrait
	var extent := controls.display_height if upright else ViewSettings.SIZE.y
	var offset := controls.stage_offset() if upright else Vector2.ZERO
	draw_rect(Rect2(-offset, Vector2(ViewSettings.SIZE.x, extent)), Color(0.04, 0.07, 0.12, 0.83))
	var panel := Rect2(20, 0, 920, 756) if upright else Rect2(108, 15, 744, 507)
	draw_rect(panel, Paint.INK)
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 4)), Color("#FFD486"))
	if page == Page.PAUSE:
		Paint.middle(self, Vector2(480, 73 if upright else 64), "RECESS", 46 if upright else 29)
	elif page == Page.RESET_CONFIRM:
		Paint.middle(self, Vector2(480, 113), "Start a new campaign?", 45 if upright else 27)
		Paint.middle(self, Vector2(480, 220 if upright else 197), "Your cures, upgrades and statistics will be cleared.", 30 if upright else 17)
		Paint.middle(self, Vector2(480, 270 if upright else 231), "Sound and touch settings will stay the same.", 26 if upright else 15)
	else:
		Paint.middle(self, Vector2(480, 76), "STUDENT RECORD", 42 if upright else 27)
		for i in range(_report_page * LINES_PER_PAGE, mini((_report_page+1)*LINES_PER_PAGE, _report.size())):
			var y := (146 if upright else 115) + (i % LINES_PER_PAGE) * (44 if upright else 26)
			draw_line(Vector2(50 if upright else 185, y + 9), Vector2(910 if upright else 775, y + 9), Color("#32464e"))
			Paint.label(self, Vector2(58 if upright else 189, y), _report[i], 26 if upright else 16)
	for i in options.size():
		var rect := row(i)
		Paint.chip(self, rect, _caption(options[i]), 29 if upright else 20)
		if i == selection:
			draw_rect(rect, Color("#FFD486"), false, 3)
	if not upright:
		var hint := "Click, tap, or press F for fullscreen" if _show_gesture_hint else "Arrows / stick / D-pad to move    ·    Space / A to select"
		Paint.middle(self, Vector2(480, 498), hint, 15)
	if controls != null:
		Paint.menu_button(self, controls.button_center(&"pause"), controls.button_radius(&"pause"), false)
		Paint.menu_button(self, controls.button_center(&"stats"), controls.button_radius(&"stats"), true)


func _caption(option: Option) -> String:
	match option:
		Option.RESUME: return "Close report" if page == Page.STATS else "Resume"
		Option.SOUND: return "Sound: " + ("On" if _sound else "Off")
		Option.TOUCH: return "Touch controls: " + _touch_mode
		Option.FULLSCREEN: return ("Exit fullscreen" if _fullscreen else "Fullscreen") + "   ·   F"
		Option.CORRIDOR: return "Return to corridor"
		Option.QUIT: return "Quit game"
		Option.RESET: return "Yes, start over" if page == Page.RESET_CONFIRM else "Reset campaign…"
		Option.CANCEL: return "Keep my progress"
		Option.OLDER: return "Previous page"
		Option.NEWER: return "Next page"
	return ""
