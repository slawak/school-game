extends RefCounted
## Samples configured engine actions and merges them with independent touch contacts.

enum Device { KEYBOARD, GAMEPAD, TOUCH }

const ACTIONS: Array[StringName] = [&"left", &"right", &"up", &"down", &"jump", &"throw", &"special", &"crouch", &"pause", &"stats"]
const BUFFERED: Array[StringName] = [&"jump", &"throw", &"special", &"up", &"down", &"pause", &"stats"]
const PLAY_BUTTONS: Array[StringName] = [&"left", &"right", &"up", &"down", &"jump", &"throw", &"special", &"crouch"]
const STAGE_SIZE := Vector2(960, 540)
const DIRECTIONS: Dictionary[StringName, Vector2] = {
	&"left": Vector2.LEFT, &"right": Vector2.RIGHT, &"up": Vector2.UP, &"down": Vector2.DOWN,
}

var device := Device.KEYBOARD
var touch_enabled := true
var touch_seen := false

var portrait := false
var display_height := STAGE_SIZE.y

var _held: Dictionary[StringName, bool] = {}
var _last: Dictionary[StringName, bool] = {}
var _just: Dictionary[StringName, bool] = {}
var _pending: Dictionary[StringName, bool] = {}
var _contacts: Dictionary[int, StringName] = {}


func configure_display(output_size: Vector2i) -> void:
	if output_size.x <= 0 or output_size.y <= 0:
		return
	portrait = output_size.y > output_size.x
	display_height = STAGE_SIZE.x * output_size.y / output_size.x if portrait else STAGE_SIZE.y


func stage_offset() -> Vector2:
	# Leave room for thumbs below the game on an upright phone.
	return Vector2(0, roundf((display_height - STAGE_SIZE.y) * 0.42))


func button_radius(action: StringName) -> float:
	if action in [&"pause", &"stats"]:
		return 70.0 if portrait else 43.0
	return 72.0 if portrait else 46.0


func button_center(action: StringName) -> Vector2:
	var radius := button_radius(action)
	var margin := 28.0 if portrait else 14.0
	if action in [&"pause", &"stats"]:
		var x := margin + radius
		var y := margin + radius - stage_offset().y
		return Vector2(x if action == &"pause" else STAGE_SIZE.x - x, y)
	var bottom := STAGE_SIZE.y + (display_height - stage_offset().y - STAGE_SIZE.y) * 0.78
	var lower := bottom - margin - radius
	if action in DIRECTIONS:
		var spacing := Vector2(radius * 1.94, radius * 1.20)
		var center := Vector2(margin + radius + spacing.x, lower - spacing.y)
		return center + DIRECTIONS[action] * spacing
	var right := STAGE_SIZE.x - margin - radius
	var step := 2 * radius + (24.0 if portrait else 14.0)
	var outer := action in [&"jump", &"crouch"]
	var upper := action in [&"jump", &"special"]
	return Vector2(right if outer else right - step, lower - step if upper else lower)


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
	return in_classroom or action not in [&"throw", &"crouch", &"special"]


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
		var action := _hit_button(point, in_classroom)
		if action != _contacts[id] and action in BUFFERED:
			_pending[action] = true
		_contacts[id] = action


func _hit_button(point: Vector2, in_classroom: bool) -> StringName:
	if not touch_visible():
		return &""
	var best := &""
	var nearest := INF
	for action in PLAY_BUTTONS:
		if not button_visible(action, in_classroom):
			continue
		var distance := point.distance_to(button_center(action))
		var radius := button_radius(action)
		if distance <= radius and distance < nearest:
			nearest = distance
			best = action
	return best
