extends Control

# The Python service owns downloads and disk state. The picker only reads its
# JSON replies and hands a validated selection back to the Steam entry point.
const PAPER := Color("#fff4d8")
const GOLD := Color("#f3c677")
const SURFACE := Color("#203337")
const BUTTON := Color("#30494c")
const DARK := Color("#142529")
const BORDER := Color("#55716e")
const MAX_REPLY_BYTES := 2 * 1024 * 1024

var catalog: Dictionary = {}
var selected_id := ""
var chosen: Dictionary = {}
var preferences := ConfigFile.new()
var process: Dictionary = {}
var command := ""
var output := PackedByteArray()
var diagnostics := PackedByteArray()
var pending_play := ""
var startup_error := OS.get_environment("AFTER_CLASS_LAUNCHER_ERROR")
var selected_style: StyleBoxFlat
var button_style: StyleBoxFlat
@onready var entries: VBoxContainer = %Entries
@onready var primary: Button = %Primary
@onready var installed: Button = %Installed
@onready var status: Label = %Status


func _ready() -> void:
	_setup_theme()
	_setup_controller()
	preferences.load("user://picker.cfg")
	%Refresh.pressed.connect(_refresh)
	%Settings.pressed.connect(_open_settings)
	%Save.pressed.connect(_save_settings)
	%Back.pressed.connect(_close_settings)
	%Cancel.pressed.connect(_cancel)
	primary.pressed.connect(_activate)
	installed.pressed.connect(_play)
	_refresh()


func _box(fill: Color, outline: Color, width: int, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = outline
	box.set_border_width_all(width)
	box.set_corner_radius_all(8)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_content_margin(side, margin)
	return box


func _setup_theme() -> void:
	var look := Theme.new()
	look.default_font_size = 22
	look.set_color("font_color", "Label", PAPER)
	button_style = _box(BUTTON, BORDER, 1, 15)
	selected_style = _box(Color("#426360"), Color("#81bab0"), 2, 15)
	look.set_stylebox("panel", "PanelContainer", _box(SURFACE, BORDER, 1, 24))
	look.set_stylebox("normal", "Button", button_style)
	look.set_stylebox("hover", "Button", selected_style)
	look.set_stylebox("pressed", "Button", _box(DARK, GOLD, 2, 15))
	look.set_stylebox("disabled", "Button", _box(SURFACE, BORDER, 1, 15))
	look.set_stylebox("normal", "LineEdit", _box(DARK, BORDER, 1, 13))
	var focus := _box(Color.TRANSPARENT, GOLD, 4, 0)
	focus.draw_center = false
	look.set_stylebox("focus", "Button", focus)
	look.set_stylebox("focus", "LineEdit", focus)
	theme = look


func _setup_controller() -> void:
	# Leave every default (touch, keyboard and accessibility actions) intact.
	for pair in [["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN],
			["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT],
			["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var event := InputEventJoypadButton.new()
		event.button_index = pair[1]
		event.device = -1
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)
	for pair in [["ui_left", JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_AXIS_LEFT_X, 1.0],
			["ui_up", JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_AXIS_LEFT_Y, 1.0]]:
		var event := InputEventJoypadMotion.new()
		event.axis = pair[1]
		event.axis_value = pair[2]
		event.device = -1
		if not InputMap.action_has_event(pair[0], event):
			InputMap.action_add_event(pair[0], event)
		InputMap.action_set_deadzone(pair[0], 0.55)


func _refresh() -> void:
	_run("catalog", [], "Checking for new builds…")


func _run(kind: String, args: Array, message: String) -> void:
	if not process.is_empty():
		return
	var service := OS.get_environment("AFTER_CLASS_LAUNCHER_SERVICE")
	if service.is_empty():
		status.text = "Open After Class Playtests from its installed launcher."
		return
	var parameters := PackedStringArray([service, "catalog" if kind == "offline" else kind])
	parameters.append_array(PackedStringArray(args))
	process = OS.execute_with_pipe("python3", parameters, false)
	if process.is_empty():
		status.text = "Could not start Python 3 to manage game builds."
		return
	command = kind
	output.clear()
	diagnostics.clear()
	status.text = message
	_set_busy(true)


func _process(_delta: float) -> void:
	if process.is_empty():
		return
	var running := OS.is_process_running(process.pid)
	# Nonblocking reads keep downloads responsive and also handle replies larger
	# than the system pipe buffer. Check the process before the final drain.
	for pair in [[process.stdio, output], [process.stderr, diagnostics]]:
		var pipe: FileAccess = pair[0]
		var buffer: PackedByteArray = pair[1]
		var bytes := pipe.get_buffer(16384)
		while not bytes.is_empty():
			buffer.append_array(bytes)
			if buffer.size() > MAX_REPLY_BYTES:
				_stop_service()
				status.text = "The update service returned too much data."
				return
			bytes = pipe.get_buffer(16384)
	if running:
		return
	var exit_code := OS.get_process_exit_code(process.pid)
	var completed := command
	process.clear()
	command = ""
	_set_busy(false)
	var result: Variant = JSON.parse_string(output.get_string_from_utf8())
	if not result is Dictionary or exit_code != 0:
		var reason := diagnostics.get_string_from_utf8().strip_edges().left(240)
		if result is Dictionary:
			reason = str(result.get("error", reason))
		status.text = reason if not reason.is_empty() else "The update service could not complete the request."
		if %SourcePage.visible:
			%Repository.grab_focus()
		else:
			_focus_game()
		return
	match completed:
		"catalog", "offline":
			_show_catalog(result, completed == "offline")
		"set-source":
			_close_settings()
			_refresh()
		"install":
			_write_selection(pending_play)


func _stop_service() -> void:
	if not process.is_empty() and OS.is_process_running(process.pid):
		OS.kill(process.pid)
	process.clear()
	command = ""
	_set_busy(false)


func _exit_tree() -> void:
	if not process.is_empty() and OS.is_process_running(process.pid):
		OS.kill(process.pid)


func _set_busy(busy: bool) -> void:
	%Cancel.visible = busy
	%Cancel.text = "Use installed builds" if command == "catalog" else "Cancel"
	%Refresh.disabled = busy
	%Settings.disabled = busy
	%Save.disabled = busy
	%Back.disabled = busy
	%Repository.editable = not busy
	%IndexURL.editable = not busy
	for row in entries.get_children():
		row.disabled = busy
	primary.disabled = busy
	installed.disabled = busy
	if busy:
		%Cancel.grab_focus()
	else:
		_update_actions()


func _show_catalog(result: Dictionary, offline: bool) -> void:
	catalog = result
	%Source.text = str(catalog.get("repository", ""))
	for row in entries.get_children():
		entries.remove_child(row)
		row.queue_free()
	chosen = {}
	selected_id = str(preferences.get_value("last_played", %Source.text, "release"))
	for item in catalog.get("entries", []):
		if offline and str(item.get("installed_version", "")).is_empty():
			continue
		var row := Button.new()
		row.set_meta("entry", item)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.text = "Latest release" if item.id == "release" else str(item.title)
		row.tooltip_text = row.text
		row.custom_minimum_size.y = 64
		entries.add_child(row)
		row.focus_entered.connect(_select.bind(item))
		row.pressed.connect(_activate_row.bind(item))
	if entries.get_child_count():
		var first: Button = entries.get_child(0)
		first.focus_neighbor_top = first.get_path_to(%Refresh)
		%Refresh.focus_neighbor_bottom = %Refresh.get_path_to(first)
		%Settings.focus_neighbor_bottom = %Settings.get_path_to(first)
		_focus_game()
	else:
		selected_id = ""
		%Kind.text = ""
		%Title.text = "No builds available"
		%Version.text = "Refresh or check the update source in Settings."
		%Refresh.grab_focus()
		_update_actions()
	var warning := str(result.get("warning", ""))
	status.text = "Installed builds  ·  Refresh to check online" if offline else "Up/down to browse  ·  A to play  ·  B to exit"
	if not warning.is_empty():
		status.text = warning
	if not startup_error.is_empty():
		status.text = startup_error
		startup_error = ""


func _focus_game() -> void:
	if not entries.get_child_count():
		%Refresh.grab_focus()
		return
	var focus_row: Button = entries.get_child(0)
	for row in entries.get_children():
		if row.get_meta("entry").id == selected_id:
			focus_row = row
			break
	focus_row.grab_focus()
	_select(focus_row.get_meta("entry"))


func _select(item: Dictionary) -> void:
	chosen = item
	selected_id = str(item.id)
	%Kind.text = "RELEASE" if selected_id == "release" else "PULL REQUEST #%s" % selected_id.trim_prefix("pr-")
	%Title.text = str(item.title)
	var available := str(item.get("version", ""))
	var local := str(item.get("installed_version", ""))
	var lines := PackedStringArray()
	if not available.is_empty():
		lines.append("Build   " + available)
	lines.append("Installed   " + local if not local.is_empty() else "Not installed")
	%Version.text = "\n".join(lines)
	for row in entries.get_children():
		row.add_theme_stylebox_override("normal", selected_style if row.get_meta("entry").id == selected_id else button_style)
	_update_actions()


func _update_actions() -> void:
	var action := str(chosen.get("action", ""))
	primary.visible = action in ["download", "update", "play"]
	primary.text = {"download": "Download & Play", "update": "Update & Play", "play": "Play"}.get(action, "")
	installed.visible = not str(chosen.get("installed_version", "")).is_empty() and action != "play"
	for row in entries.get_children():
		if row.get_meta("entry").id == selected_id:
			var destination: Control = primary if primary.visible else installed if installed.visible else %Settings
			row.focus_neighbor_right = row.get_path_to(destination)
			primary.focus_neighbor_left = primary.get_path_to(row)
			installed.focus_neighbor_left = installed.get_path_to(row)


func _activate_row(item: Dictionary) -> void:
	_select(item)
	_activate()


func _activate() -> void:
	if chosen.is_empty() or not process.is_empty():
		return
	match chosen.get("action"):
		"play":
			_play()
		"download", "update":
			pending_play = selected_id
			_run("install", [selected_id, "--repository", str(catalog.repository)], "Downloading and verifying the native game…")
		_:
			status.text = "This build is unavailable. Refresh when you have a connection."


func _play() -> void:
	if process.is_empty() and not str(chosen.get("installed_version", "")).is_empty():
		_write_selection(selected_id)


func _write_selection(id: String) -> void:
	var target := OS.get_environment("AFTER_CLASS_LAUNCHER_SELECTION")
	var file := FileAccess.open(target, FileAccess.WRITE) if not target.is_empty() else null
	if file == null:
		status.text = "Could not start the game. Open the installed launcher and try again."
		_focus_game()
		return
	file.store_string(JSON.stringify({"repository": catalog.repository, "id": id}))
	file.close()
	preferences.set_value("last_played", str(catalog.repository), id)
	preferences.save("user://picker.cfg")
	get_tree().quit()


func _open_settings() -> void:
	%Library.hide()
	%SourcePage.show()
	%Refresh.hide()
	%Settings.hide()
	%Repository.text = str(catalog.get("repository", ""))
	%IndexURL.text = str(catalog.get("preview_index_url", ""))
	status.text = ""
	%Repository.grab_focus()


func _save_settings() -> void:
	_run("set-source", [%Repository.text.strip_edges(), %IndexURL.text.strip_edges()], "Saving update source…")


func _close_settings() -> void:
	%SourcePage.hide()
	%Library.show()
	%Refresh.show()
	%Settings.show()
	status.text = ""
	_focus_game()


func _cancel() -> void:
	if not process.is_empty():
		var interrupted := command
		_stop_service()
		if interrupted == "catalog":
			_run("offline", ["--offline"], "Opening installed builds…")
		else:
			status.text = "Cancelled."
			if %SourcePage.visible:
				%Back.grab_focus()
			else:
				_focus_game()
	elif %SourcePage.visible:
		_close_settings()
	else:
		get_tree().quit()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
