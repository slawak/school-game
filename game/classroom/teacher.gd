extends RefCounted
## Tracks the current telegraph and emits a volley when its windup ends.

const ClassroomData = preload("res://data/classroom_data.gd")
const Projectile = preload("res://classroom/projectile.gd")

const MAX_HP := 6
const ATTACK_COUNT := 3

var hp := MAX_HP
var pattern := -1
var windup := 0.0
var target_x := 0.0
var _timer := 1.0


func reset(new_encounter: bool) -> void:
	hp = MAX_HP
	_timer = 1.0 if new_encounter else 1.1
	windup = 0
	if new_encounter:
		pattern = -1


func step(dt: float, student_position: Vector2, data: ClassroomData, shots: Array[Projectile]) -> bool:
	_timer -= dt
	if windup > 0:
		windup -= dt
		if windup <= 0:
			_release(student_position, data, shots)
			return true
	elif _timer <= 0:
		pattern = (pattern + 1) % ATTACK_COUNT
		target_x = student_position.x
		windup = 0.65
		_timer = data.attack_interval
	return false


func receive_hit(point: Vector2, feet: Vector2) -> bool:
	if not Rect2(feet - Vector2(26, 73), Vector2(52, 73)).has_point(point):
		return false
	hp -= 1
	return true


func fall_x(offset: int, data: ClassroomData) -> float:
	return target_x + offset * data.fall_spacing


func _release(student_position: Vector2, data: ClassroomData, shots: Array[Projectile]) -> void:
	var origin := data.teacher_feet + Vector2(0, -39)
	var side := signf(student_position.x - origin.x)
	if side == 0:
		side = -1
	match pattern:
		Projectile.Kind.VOLLEY:
			var aim := origin.direction_to(student_position + Vector2(0, -21))
			for i in range(-1, 2):
				shots.append(Projectile.new(origin, aim.rotated(i * data.volley_spread) * data.volley_speed, Projectile.Kind.VOLLEY))
		Projectile.Kind.FALL:
			for i in range(-1, 2):
				var pos := Vector2(fall_x(i, data), 105 - absi(i) * 24)
				shots.append(Projectile.new(pos, Vector2(i * data.fall_drift, data.fall_speed), Projectile.Kind.FALL))
		Projectile.Kind.GROUND:
			for i in 2:
				var pos := Vector2(origin.x - i * side * 62, data.teacher_feet.y - 13)
				shots.append(Projectile.new(pos, Vector2(side * data.ground_speed, 0), Projectile.Kind.GROUND))
