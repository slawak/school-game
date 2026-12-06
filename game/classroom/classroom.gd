extends Node2D
## Runs one platforming encounter at a time and reports gameplay events to the game root.

signal cue_requested(cue: Sound.Cue)
signal stamp_earned
signal finished

const ClassroomData = preload("res://data/classroom_data.gd")
const GameInput = preload("res://input/game_input.gd")
const Sound = preload("res://audio/sound.gd")
const Student = preload("res://classroom/student.gd")
const Teacher = preload("res://classroom/teacher.gd")
const Projectile = preload("res://classroom/projectile.gd")
const View = preload("res://classroom/classroom_view.gd")
const ViewSettings = preload("res://data/view_settings.gd")

@onready var student: Student = $Student
@onready var _geometry: Node2D = $Geometry
@onready var _view: View = $View

var data: ClassroomData
var teacher := Teacher.new()
var shots: Array[Projectile] = []
var arena := false
var finishing := false
var camera_x := 0.0
var toast := ""
var toast_time := 0.0

var _checkpoint := Vector2.ZERO
var _mid_checkpoint_reached := false
var _stamp_timer := 0.0
var _clock := 0.0


func _ready() -> void:
	student.jumped.connect(func() -> void: cue_requested.emit(Sound.Cue.JUMP))


func enter(room_data: ClassroomData) -> void:
	data = room_data
	arena = false
	finishing = false
	camera_x = 0
	_stamp_timer = 0
	_checkpoint = data.student_spawn
	_mid_checkpoint_reached = false
	_build_geometry()
	teacher.reset(true)
	_respawn()
	_note(data.subject + "  /  Reach the teacher", 2.4)
	_render()
	show()


func leave() -> void:
	hide()
	shots.clear()
	_clear_geometry()


func step(dt: float, controls: GameInput) -> void:
	_clock += dt
	toast_time = maxf(0, toast_time - dt)
	if finishing:
		_stamp_timer -= dt
		if _stamp_timer <= 0:
			finished.emit()
		else:
			_render()
		return
	student.step(dt, controls.motion().x, controls.pressed(&"jump"), controls.held(&"jump"), data.world_width - 50)
	camera_x = clampf(student.position.x - 345, 0, maxf(0, data.world_width - ViewSettings.SIZE.x))
	if student.position.y > ViewSettings.SIZE.y + 40:
		_respawn()
		_note("Back at your checkpoint", 1.3)
		cue_requested.emit(Sound.Cue.HURT)
		_render()
		return
	_check_checkpoints()
	if (controls.held(&"throw") or controls.pressed(&"throw")) and student.start_throw():
		var origin := student.position + Vector2(student.facing * 13, -24)
		shots.append(Projectile.new(origin, Vector2(student.facing * 535, 0), Projectile.Kind.PENCIL))
		cue_requested.emit(Sound.Cue.THROW)
	if arena and teacher.step(dt, student.position, data, shots):
		cue_requested.emit(Sound.Cue.ATTACK)
	_step_shots(dt)
	if teacher.hp <= 0:
		shots.clear()
		finishing = true
		_stamp_timer = 1.2
		_note(data.subject + " stamp earned!", 1.3)
		stamp_earned.emit()
	_render()


func _check_checkpoints() -> void:
	if arena or not student.is_on_floor():
		return
	var end_platform := data.platforms[data.arena_platform].position
	var middle := data.platforms[data.mid_checkpoint_platform].position
	if student.position.x > end_platform.x + 32:
		arena = true
		_checkpoint = end_platform + Vector2(42, -3)
		_note("Final exam  /  " + data.teacher_name, 2.2)
	elif student.position.x > middle.x + 30 and not _mid_checkpoint_reached:
		_mid_checkpoint_reached = true
		_checkpoint = middle + Vector2(35, -2)
		_note("Checkpoint", 1.2)
	else:
		return
	cue_requested.emit(Sound.Cue.CHECKPOINT)


func _step_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		shot.advance(dt, data.ground_bounce, data.volley_gravity)
		if shot.kind == Projectile.Kind.PENCIL:
			if arena and teacher.receive_hit(shot.position, data.teacher_feet):
				shots.remove_at(i)
				if teacher.hp > 0:
					cue_requested.emit(Sound.Cue.HIT)
				continue
		elif student.receive_hit(shot.position):
			cue_requested.emit(Sound.Cue.HURT)
			shots.remove_at(i)
			if student.hp <= 0:
				_respawn()
				return
			continue
		if shot.expired(data.world_width + 30):
			shots.remove_at(i)


func _build_geometry() -> void:
	_clear_geometry()
	for rect in data.platforms:
		var body := StaticBody2D.new()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		body.position = rect.get_center()
		body.add_child(collider)
		_geometry.add_child(body)


func _clear_geometry() -> void:
	for child in _geometry.get_children():
		_geometry.remove_child(child)
		child.queue_free()


func _respawn() -> void:
	student.reset_at(_checkpoint)
	shots.clear()
	if arena:
		teacher.reset(false)


func _note(message: String, duration: float) -> void:
	toast = message
	toast_time = duration


func _render() -> void:
	_view.present(data, student, teacher, shots, camera_x, _clock)
