extends RefCounted
## Tracks the carrier's windup, attack and recovery. Each room supplies its ordered moves.
const ClassroomData = preload("res://data/classroom_data.gd")
const Move = ClassroomData.BossMove
const Projectile = preload("res://classroom/projectile.gd")
const MAX_HP := 8.0
const LEAP_TIME := 0.72
const RUSH_TIME := 0.65
const BEAM_HALF_WIDTH := 20.0
const RETURN_SPEED := 325.0

var hp := MAX_HP
var max_hp := MAX_HP
var feet := Vector2.ZERO
var pattern := -1
var slot := -1
var windup := 0.0
var guarded := true
var target_x := 0.0
var move_end_x := 0.0
var side := -1.0
var status := "approaching"
var _anchor := Vector2.ZERO
var _launch_x := 0.0
var _timer := 0.0
var _clock := 0.0
var _attack_age := 0.0


func start(anchor: Vector2, resistance_hp: float, final_fight := false) -> void:
	_anchor = anchor
	feet = anchor
	max_hp = resistance_hp
	hp = max_hp
	pattern = -1
	# Introduce the third move immediately when the carrier is caught again.
	slot = 1 if final_fight else -1
	_clock = 0.0
	_timer = 0.48
	windup = 0.0
	guarded = true
	status = "approaching"


func cue_text() -> String:
	if status == "recovery": return "OPEN · CURE NOW"
	match pattern:
		Move.VOLLEY: return "DUCK"
		Move.FALL, Move.SPOTLIGHT: return "MOVE ASIDE"
		Move.GROUND: return "JUMP"
		Move.STOMP: return "JUMP THE WAVE"
		Move.RUSH: return "JUMP THE RUSH"
		Move.RETURNING: return "JUMP, THEN DUCK"
		_: return "SHIELD RISING"


func step(dt: float, student_position: Vector2, data: ClassroomData, shots: Array[Projectile]) -> bool:
	_clock += dt
	_timer -= dt
	var impact := false
	if status in ["approaching", "recovery"]:
		var idle_x := _anchor.x + sin(_clock * 1.28) * 47
		feet.x = move_toward(feet.x, idle_x, 115 * dt)
		feet.y = _anchor.y - (absf(sin(_clock * 1.9)) * 14 if data.is_alien else 0.0)
	elif status == "windup":
		windup = maxf(0, _timer)
	elif status == "attack":
		impact = _move_attack(dt, shots)
	if _timer > 0: return impact
	match status:
		"approaching", "recovery":
			slot = (slot + 1) % data.boss_moves.size()
			pattern = data.boss_moves[slot]
			target_x = student_position.x
			_launch_x = feet.x
			side = -1.0 if target_x < feet.x else 1.0
			move_end_x = target_x
			if pattern == Move.STOMP:
				move_end_x = clampf(target_x, _anchor.x-172, _anchor.x+82)
			elif pattern == Move.RUSH:
				move_end_x = clampf(target_x + side*85, _anchor.x-340, _anchor.x+111)
			guarded = true
			status = "windup"
			windup = 1.05 if pattern in [Move.RUSH, Move.STOMP, Move.SPOTLIGHT] else 0.85
			_timer = windup
		"windup":
			status = "attack"
			windup = 0.0
			_attack_age = 0.0
			_timer = _release(data, shots)
			return true
		"attack":
			status = "recovery"
			guarded = false
			_timer = maxf(1.2, data.attack_interval * 0.57)
	return impact


func box() -> Rect2:
	var height := 38.0 if pattern == Move.RUSH and status == "attack" else 73.0
	return Rect2(feet - Vector2(26,height), Vector2(52,height))


func hazard_box() -> Rect2:
	if status == "attack":
		if pattern == Move.RUSH:
			return Rect2(feet - Vector2(22,31), Vector2(44,31))
		if pattern == Move.SPOTLIGHT:
			return Rect2(target_x-BEAM_HALF_WIDTH, 0, BEAM_HALF_WIDTH*2, _anchor.y)
	return Rect2()


func fall_x(offset: int, data: ClassroomData) -> float:
	return target_x + offset * data.fall_spacing


func return_turn_time() -> float:
	return clampf((absf(target_x-_launch_x)+115)/RETURN_SPEED, 0.6, 1.6)


func _move_attack(dt: float, shots: Array[Projectile]) -> bool:
	var previous_age := _attack_age
	_attack_age += dt
	match pattern:
		Move.STOMP:
			var progress := minf(1, _attack_age / LEAP_TIME)
			feet = Vector2(lerpf(_launch_x, move_end_x, progress), _anchor.y - 115 * 4 * progress * (1-progress))
			if previous_age < LEAP_TIME and _attack_age >= LEAP_TIME:
				for direction: int in [-1, 1]:
					shots.append(Projectile.new(feet - Vector2(0,8), Vector2(320*direction,0), Projectile.Kind.SHOCKWAVE))
				return true
		Move.RUSH:
			feet = Vector2(lerpf(_launch_x, move_end_x, minf(1, _attack_age / RUSH_TIME)), _anchor.y)
	return false


func _release(data: ClassroomData, shots: Array[Projectile]) -> float:
	var floor_y := data.platforms[0].position.y
	match pattern:
		Move.VOLLEY:
			for i in 3:
				var pos := Vector2(feet.x - side*i*44, floor_y-35)
				shots.append(Projectile.new(pos, Vector2(side*(data.volley_speed+150),0), Projectile.Kind.VOLLEY))
		Move.FALL:
			for i in range(-1,2):
				var pos := Vector2(fall_x(i,data), floor_y-220)
				shots.append(Projectile.new(pos, Vector2(0,data.fall_speed+85), Projectile.Kind.FALL))
		Move.GROUND:
			for i in 2:
				var pos := Vector2(feet.x - side*i*48, floor_y-9)
				shots.append(Projectile.new(pos, Vector2(side*(data.ground_speed+90),0), Projectile.Kind.GROUND))
		Move.STOMP: return LEAP_TIME + 0.85
		Move.RUSH: return RUSH_TIME
		Move.SPOTLIGHT: return 0.48
		Move.RETURNING:
			var shot := Projectile.new(Vector2(_launch_x,floor_y-9), Vector2(side*RETURN_SPEED,0), Projectile.Kind.RETURNING)
			shot.turn_time = return_turn_time()
			shots.append(shot)
			return 2 * shot.turn_time
	return 0.65 + minf(absf(target_x-feet.x)/320,1.4)
