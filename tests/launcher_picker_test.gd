extends SceneTree

var picker: Control
var scenario := OS.get_environment("PICKER_SCENARIO")


func _initialize() -> void:
	run.call_deferred()


func tap(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame


func ready_catalog() -> bool:
	for i in 200:
		await create_timer(0.01).timeout
		if picker.get_node("%Entries").get_child_count() == 2 and picker.get_node("%Refresh").disabled == false:
			return true
	push_error("No usable catalog: " + picker.get_node("%Status").text)
	quit(1)
	return false


func run() -> void:
	picker = load("res://picker.tscn").instantiate()
	root.add_child(picker)
	await process_frame
	if scenario == "offline":
		await tap(JOY_BUTTON_B)
	if scenario == "recover":
		for i in 200:
			await create_timer(0.01).timeout
			if picker.get_node("%Status").text == "Invalid source settings":
				break
		if root.gui_get_focus_owner() != picker.get_node("%Refresh"):
			quit(1)
			return
	elif not await ready_catalog():
		return
	if scenario in ["settings", "recover"]:
		if scenario == "settings":
			await tap(JOY_BUTTON_DPAD_UP)
		await tap(JOY_BUTTON_DPAD_RIGHT)
		if root.gui_get_focus_owner() != picker.get_node("%Settings"):
			push_error("D-pad did not reach Settings from the library")
			quit(1)
			return
		await tap(JOY_BUTTON_A)
		if not picker.get_node("%SourcePage").visible:
			quit(1)
			return
		picker.get_node("%Repository").text = "example/fork"
		picker.get_node("%Save").grab_focus()
		await tap(JOY_BUTTON_A)
		if not await ready_catalog(): return
	if scenario == "update":
		var stick := InputEventJoypadMotion.new()
		stick.axis = JOY_AXIS_LEFT_Y
		stick.axis_value = 0.9
		Input.parse_input_event(stick)
		await process_frame
		stick = stick.duplicate()
		stick.axis_value = 0.0
		Input.parse_input_event(stick)
		await process_frame
	else:
		await tap(JOY_BUTTON_DPAD_DOWN)
	if picker.get_node("%Kind").text != "PULL REQUEST #2":
		push_error("D-pad did not select pull request")
		quit(1)
		return
	if scenario == "installed":
		await tap(JOY_BUTTON_DPAD_RIGHT)
		await tap(JOY_BUTTON_DPAD_DOWN)
		if root.gui_get_focus_owner() != picker.get_node("%Installed"):
			push_error("D-pad did not reach Play installed")
			quit(1)
			return
	await tap(JOY_BUTTON_A)
	await create_timer(4.0).timeout
	push_error("Selection did not launch: " + picker.get_node("%Status").text)
	quit(1)
