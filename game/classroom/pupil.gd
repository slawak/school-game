extends RefCounted
## Infected pupils patrol one aisle. Each role signals a different recoverable attack.
const Projectile = preload("res://classroom/projectile.gd")
const NAMES := ["Athlete", "Scientist", "Musician", "Actor"]
const COLORS := [Color("#ffa64d"),Color("#69d7ae"),Color("#d4a0f6"),Color("#ef8790")]
const AWARENESS_DISTANCE := 460.0

var role: int
var year: int
var position: Vector2
var home: Vector2
var hp: float
var max_hp: float
var facing := -1.0
var windup := 0.0
var dash := 0.0
var _clock := 0.0
var _timer := 0.8


func _init(at: Vector2, type: int, school_year: int) -> void:
	position = at
	home = at
	role = type
	year = school_year
	max_hp = 1.5 + year * 0.3
	hp = max_hp


func height() -> float:
	return 34.0 + year * 1.6


func step(dt: float, target: Vector2, shots: Array[Projectile]) -> void:
	if hp <= 0 or absf(target.x - home.x) > AWARENESS_DISTANCE:
		return
	_clock += dt
	if dash > 0:
		dash -= dt
		position.x = clampf(position.x + facing * (200 if role == 0 else -125) * dt, home.x - 86, home.x + 86)
		return
	facing = 1 if target.x > position.x else -1
	if windup > 0:
		windup -= dt
		if windup <= 0:
			match role:
				0: dash = 0.52
				3:
					# The actor steps back behind a moving mask while the athlete charges forward.
					dash = 0.38
					shots.append(Projectile.new(position + Vector2(0,-17),Vector2(facing*173,0),Projectile.Kind.PUPIL_MASK))
				1: shots.append(Projectile.new(position + Vector2(0,-29), Vector2(facing * 160,-55),Projectile.Kind.PUPIL_VIAL))
				2: shots.append(Projectile.new(position + Vector2(0,-33), Vector2(facing * 189,0),Projectile.Kind.PUPIL_NOTE))
		return
	position.x = move_toward(position.x, home.x + sin(_clock * 1.6) * 26, 50 * dt)
	_timer -= dt
	var reach := 125.0 if role == 0 else (205.0 if role == 3 else 310.0)
	if _timer <= 0 and absf(target.x - position.x) < reach:
		windup = 0.62 if role == 0 else 0.8
		_timer = 2.7 + 0.13 * role


func box() -> Rect2:
	return Rect2(position - Vector2(16,height()),Vector2(32,height()+1))
