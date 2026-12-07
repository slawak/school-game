extends Node2D
## A floor is a filtered view of the ordered campaign. Room IDs always index
## the global list so stamps and replay access survive floor changes.

signal entered(index: int)
signal floor_changed(index: int)

const ClassroomData = preload("res://data/classroom_data.gd")
const ViewSettings = preload("res://data/view_settings.gd")
const StageArt = preload("res://art/stage_art.gd")
const ActorArt = preload("res://art/actor_art.gd")
const Paint = preload("res://ui/paint.gd")
const FLOOR_TITLES := ["School I", "School II", "Activity floor", "Administration", "Cellar", "Attic"]
const PREVIOUS := -2
const NEXT := -3
const NONE := -1

var feet := Vector2(200, 284)
var floor_index := 0
var _rooms: Array[ClassroomData] = []
var _cleared: Array[bool] = []
var _floor_rooms: Array[int] = []
var _walk_target := NONE
var _motion := Vector2.ZERO
var _facing := 1.0
var _clock := 0.0


func configure(rooms: Array[ClassroomData], cleared: Array[bool]) -> void:
	_rooms = rooms
	_cleared = cleared
	restore_floor(0)


func restore_floor(requested: int) -> void:
	var frontier := _cleared.find(false)
	var last_floor := 0 if _rooms.is_empty() else _rooms[frontier if frontier >= 0 else -1].floor_index
	_set_floor(clampi(requested, 0, last_floor))
	if not _floor_rooms.is_empty():
		var entry := frontier if frontier in _floor_rooms else _floor_rooms[0]
		feet = door_position(entry) + Vector2(0, 40)


func _set_floor(index: int) -> void:
	floor_index = index
	_floor_rooms.clear()
	for i in _rooms.size():
		if _rooms[i].floor_index == floor_index:
			_floor_rooms.append(i)
	_walk_target = NONE
	_motion = Vector2.ZERO
	queue_redraw()


func floor_title() -> String:
	return FLOOR_TITLES[floor_index] if floor_index < FLOOR_TITLES.size() else "Floor %d" % (floor_index + 1)


func door_position(index: int) -> Vector2:
	return _rooms[index].door


func can_enter(index: int) -> bool:
	return index in _floor_rooms and (_cleared[index] or index == _cleared.find(false))


func stair_position(direction: int) -> Vector2:
	return Vector2(130, 288) if direction < 0 else Vector2(789, 441)


func _stair_exists(direction: int) -> bool:
	return not _rooms.is_empty() and (floor_index > 0 if direction < 0 else floor_index < _rooms[-1].floor_index)


func _stairs_open(direction: int) -> bool:
	if not _stair_exists(direction):
		return false
	if direction > 0:
		for i in _floor_rooms:
			if not _cleared[i]:
				return false
	return true


func tap_door(point: Vector2) -> void:
	for dir: int in [-1, 1]:
		if _stair_exists(dir) and point.distance_to(stair_position(dir) - Vector2(0, 9)) < 46:
			_walk_target = PREVIOUS if dir < 0 else NEXT
			return
	for i in _floor_rooms:
		if point.distance_to(door_position(i) - Vector2(0, 32)) < 53:
			_walk_target = i
			return


func _nearest_target() -> int:
	var nearest := NONE
	var closest := 88.0
	for i in _floor_rooms:
		var dist := feet.distance_to(door_position(i))
		if dist < closest:
			nearest = i
			closest = dist
	for direction: int in [-1, 1]:
		var dist := feet.distance_to(stair_position(direction))
		if _stair_exists(direction) and dist < minf(closest, 57.0):
			nearest = PREVIOUS if direction < 0 else NEXT
			closest = dist
	return nearest


func nearest_door() -> int:
	return maxi(NONE, _nearest_target())


func prompt() -> String:
	var target := _nearest_target()
	if target == PREVIOUS:
		return "Stairs · previous floor"
	if target == NEXT:
		return "Stairs · next floor" if _stairs_open(1) else "Stairs locked · clear this floor"
	if target >= 0:
		if not can_enter(target):
			return "Locked · " + _rooms[target].subject
		return ("Replay " if _cleared[target] else "Enter ") + _rooms[target].subject
	if _stairs_open(1):
		return "Take the stairs to the next floor"
	return "Walk to the unlocked door"


func return_from(index: int, facing: float) -> void:
	_set_floor(_rooms[index].floor_index)
	feet = door_position(index) + Vector2(0, 36)
	_facing = facing


func _use(target: int) -> void:
	_walk_target = NONE
	if target >= 0 and can_enter(target):
		entered.emit(target)
	elif target in [PREVIOUS, NEXT]:
		var dir := -1 if target == PREVIOUS else 1
		if _stairs_open(dir):
			_set_floor(floor_index + dir)
			feet = stair_position(-dir)
			_facing = 1.0 if dir > 0 else -1.0
			floor_changed.emit(floor_index)


func step(dt: float, motion: Vector2, confirm: bool) -> void:
	_clock += dt
	_motion = motion
	if _motion != Vector2.ZERO:
		_walk_target = NONE
	elif _walk_target != NONE:
		var destination := door_position(_walk_target) if _walk_target >= 0 else stair_position(-1 if _walk_target == PREVIOUS else 1)
		var delta := destination - feet
		if delta.length() <= 15:
			_use(_walk_target)
			queue_redraw()
			return
		_motion = delta.normalized()
	feet += _motion.limit_length(1) * 220 * dt
	feet.x = clampf(feet.x, 130, 825)
	var back := 225.0 + (feet.x - 275) * 0.247
	feet.y = clampf(feet.y, back, back + 135)
	if absf(_motion.x) > 0.05:
		_facing = signf(_motion.x)
	if confirm:
		_use(_nearest_target())
	queue_redraw()


func _draw() -> void:
	var rooms: Array[ClassroomData] = []
	var stamps: Array[bool] = []
	var unlocked: Array[bool] = []
	for i in _floor_rooms:
		rooms.append(_rooms[i])
		stamps.append(_cleared[i])
		unlocked.append(can_enter(i))
	StageArt.hall(self, ViewSettings.SIZE, rooms, stamps, _clock, unlocked, floor_index)
	for direction: int in [-1, 1]:
		if _stair_exists(direction):
			_draw_stairs(direction)
	ActorArt.actor(self, feet, _facing, _clock, _motion.length() > 0.05)


func _draw_stairs(direction: int) -> void:
	var foot := stair_position(direction)
	var open := _stairs_open(direction)
	var edge := Color("#f0c77e") if open else Color("#87958e")
	var tread := Color("#657b78")
	var rise := Color("#374d51")
	var along := Vector2(8, 2) * direction
	var width := Vector2(-14, 19)
	for i in 5:
		var p := foot + along * i + Vector2(0, -4 * i)
		draw_colored_polygon(PackedVector2Array([p, p + along, p + along + width, p + width]), tread)
		draw_colored_polygon(PackedVector2Array([p + width, p + width + along, p + width + along + Vector2(0,4), p + width + Vector2(0,4)]), rise)
		draw_line(p, p + width, edge, 2)
	var title := "NEXT" if direction > 0 else "BACK"
	if not open:
		title = "LOCKED"
	var rect := Rect2(foot + Vector2(-29, -39), Vector2(62, 20))
	draw_rect(rect, Paint.INK)
	Paint.middle(self, rect.get_center() + Vector2(0, 5), title, 12, edge)
