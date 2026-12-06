extends RefCounted
## Samples configured engine actions and merges them with independent touch contacts.

enum Device { KEYBOARD, GAMEPAD, TOUCH }

const ACTIONS: Array[StringName] = [&"left", &"right", &"up", &"down", &"jump", &"throw", &"pause"]
const BUFFERED: Array[StringName] = [&"jump", &"throw", &"pause"]
const BUTTONS: Dictionary[StringName, Vector2] = {
	&"left": Vector2(65, 466), &"right": Vector2(189, 466),
	&"up": Vector2(127, 417), &"down": Vector2(127, 501),
	&"jump": Vector2(887, 447), &"throw": Vector2(791, 466),
}
const DIRECTIONS: Dictionary[StringName, Vector2] = {
	&"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"up": Vector2.UP, &"down": Vector2.DOWN,
}

var device := Device.KEYBOARD
var touch_enabled := true
var touch_seen := false

var _held: Dictionary[StringName, bool] = {}
var _last: Dictionary[StringName, bool] = {}
var _just: Dictionary[StringName, bool] = {}
var _pending: Dictionary[StringName, bool] = {}
var _contacts: Dictionary[int, StringName] = {}


func observe(event: InputEvent) -> void:
	for action in BUFFERED:
		if event.is_action_pressed(action):
			_pending[action] = true
	if event is InputEventScreenTouch:
		device = Device.TOUCH
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.25):
		device = Device.GAMEPAD
	elif event is InputEventKey and event.pressed and not event.echo:
		device = Device.KEYBOARD


func sample() -> void:
	var touches := _contacts.values()
	for action in ACTIONS:
		var active := Input.is_action_pressed(action) or action in touches
		_held[action] = active
		_just[action] = _pending.has(action) or (active and not _last.get(action, false))
		_last[action] = active
	_pending.clear()


func held(action: StringName) -> bool:
	return _held.get(action, false)


func pressed(action: StringName) -> bool:
	return _just.get(action, false)


func motion() -> Vector2:
	return Vector2(int(held(&"right")) - int(held(&"left")), int(held(&"down")) - int(held(&"up")))


func suppress_menu_confirm() -> void:
	for action: StringName in [&"jump", &"throw"]:
		_pending.erase(action)
		_last[action] = Input.is_action_pressed(action)


func reset_contacts() -> void:
	_contacts.clear()
	_pending.clear()


func touch_visible() -> bool:
	return touch_enabled and touch_seen


func touch_mode() -> String:
	if not touch_enabled:
		return "Off"
	return "On" if touch_seen else "Auto"


static func button_visible(action: StringName, in_classroom: bool) -> bool:
	return action not in [&"up", &"down"] if in_classroom else action != &"throw"


func has_contact(id: int) -> bool:
	return _contacts.has(id)


func release(id: int) -> void:
	_contacts.erase(id)


func press(id: int, point: Vector2, in_classroom: bool) -> bool:
	var action := _hit_button(point, in_classroom)
	if action.is_empty():
		return false
	_contacts[id] = action
	if action in BUFFERED:
		_pending[action] = true
	return true


func drag(id: int, point: Vector2, in_classroom: bool) -> void:
	if has_contact(id):
		_contacts[id] = _hit_button(point, in_classroom)


func _hit_button(point: Vector2, in_classroom: bool) -> StringName:
	if not touch_visible():
		return &""
	var best := &""
	var nearest := INF
	for action in BUTTONS:
		if not button_visible(action, in_classroom):
			continue
		var distance := point.distance_to(BUTTONS[action])
		var radius := 36.0 if action in DIRECTIONS else 46.0
		if distance <= radius and distance < nearest:
			nearest = distance
			best = action
	return best
