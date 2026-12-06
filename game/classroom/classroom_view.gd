extends Node2D
## Paints the encounter in screen space without changing its state.

const ClassroomData = preload("res://data/classroom_data.gd")
const Student = preload("res://classroom/student.gd")
const Teacher = preload("res://classroom/teacher.gd")
const Projectile = preload("res://classroom/projectile.gd")
const StageArt = preload("res://art/stage_art.gd")
const ActorArt = preload("res://art/actor_art.gd")
const ProjectileArt = preload("res://art/projectile_art.gd")
const Paint = preload("res://ui/paint.gd")
const ViewSettings = preload("res://data/view_settings.gd")

var _data: ClassroomData
var _student: Student
var _teacher: Teacher
var _shots: Array[Projectile] = []
var _camera_x := 0.0
var _clock := 0.0


func present(data: ClassroomData, student: Student, teacher: Teacher, shots: Array[Projectile], camera_x: float, clock: float) -> void:
	_data = data
	_student = student
	_teacher = teacher
	_shots = shots
	_camera_x = camera_x
	_clock = clock
	queue_redraw()


func _draw() -> void:
	if _data == null:
		return
	var offset := Vector2(_camera_x, 0)
	StageArt.classroom(self, ViewSettings.SIZE, _data.background, _camera_x)
	for platform in _data.platforms:
		var rect := Rect2(platform.position - offset, platform.size)
		if rect.end.x >= 0 and rect.position.x < ViewSettings.SIZE.x:
			StageArt.platform(self, rect, _data.accent)
	if _teacher.hp > 0 and _data.teacher_feet.x - _camera_x < ViewSettings.SIZE.x + 60:
		var facing := signf(_student.position.x - _data.teacher_feet.x)
		ActorArt.actor(self, _data.teacher_feet - offset, facing, _clock, false, _data.teacher_sprite)
		if _teacher.windup > 0:
			_draw_telegraph()
	if _student.invincible <= 0 or fmod(_clock, 0.12) < 0.075:
		ActorArt.actor(self, _student.position - offset, _student.facing, _clock, absf(_student.velocity.x) > 20)
	for shot in _shots:
		ProjectileArt.shot(self, shot.position - offset, _data, shot.kind, _clock)


func _draw_telegraph() -> void:
	var pos := _data.teacher_feet - Vector2(_camera_x, 95)
	if _teacher.pattern < _data.attack_names.size():
		Paint.chip(self, Rect2(pos.x - 84, pos.y - 22, 168, 26), _data.attack_names[_teacher.pattern], 14)
	if _teacher.pattern == Projectile.Kind.FALL:
		for i in range(-1, 2):
			var target := Vector2(_teacher.fall_x(i, _data) - _camera_x, _data.teacher_feet.y - 3)
			draw_line(target - Vector2(13, 0), target + Vector2(13, 0), _data.accent, 3)
