extends Node2D
## Owns corridor movement and door selection.

signal entered(index: int)

const ClassroomData = preload("res://data/classroom_data.gd")
const ViewSettings = preload("res://data/view_settings.gd")
const StageArt = preload("res://art/stage_art.gd")
const ActorArt = preload("res://art/actor_art.gd")

var feet := Vector2(200, 284)
var _rooms: Array[ClassroomData] = []
var _cleared: Array[bool] = []
var _walk_target := -1
var _motion := Vector2.ZERO
var _facing := 1.0
var _clock := 0.0


func configure(rooms: Array[ClassroomData], cleared: Array[bool]) -> void:
	_rooms = rooms
	_cleared = cleared
	queue_redraw()


func tap_door(point: Vector2) -> void:
	for i in _rooms.size():
		if point.distance_to(_rooms[i].door - Vector2(0, 32)) < 53:
			_walk_target = i
			break


func nearest_door() -> int:
	var nearest := -1
	var closest := 88.0
	for i in _rooms.size():
		var distance := feet.distance_to(_rooms[i].door)
		if distance < closest:
			nearest = i
			closest = distance
	return nearest


func return_from(index: int, facing: float) -> void:
	feet = _rooms[index].door + Vector2(0, 36)
	_walk_target = -1
	_motion = Vector2.ZERO
	_facing = facing
	queue_redraw()


func step(dt: float, motion: Vector2, confirm: bool) -> void:
	_clock += dt
	_motion = motion
	if _motion != Vector2.ZERO:
		_walk_target = -1
	elif _walk_target >= 0:
		var delta := _rooms[_walk_target].door - feet
		if delta.length() <= 15:
			entered.emit(_walk_target)
			return
		_motion = delta.normalized()
	feet += _motion.limit_length(1) * 220 * dt
	feet.x = clampf(feet.x, 130, 825)
	var back := 225.0 + (feet.x - 275) * 0.247
	feet.y = clampf(feet.y, back, back + 135)
	if absf(_motion.x) > 0.05:
		_facing = signf(_motion.x)
	if confirm:
		var door := nearest_door()
		if door >= 0:
			entered.emit(door)
	queue_redraw()


func _draw() -> void:
	StageArt.hall(self, ViewSettings.SIZE, _rooms, _cleared, _clock)
	ActorArt.actor(self, feet, _facing, _clock, _motion.length() > 0.05)
