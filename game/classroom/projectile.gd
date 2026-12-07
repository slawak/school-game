extends RefCounted
## A projectile's allegiance and trajectory are independent of its classroom artwork.

enum Kind { VOLLEY, FALL, GROUND, PENCIL, MIST, CHORD, RELAY, PUPIL_VIAL, PUPIL_NOTE, PUPIL_MASK, SHOCKWAVE, RETURNING }
const RETURN_CLIMB_TIME := 0.14

var position: Vector2
var velocity: Vector2
var kind: Kind
var age := 0.0
var rank := 0
var struck: Array[int] = []
var turn_time := 1.0
var _origin_x: float
var _launch_speed: float
var _base_y: float


func _init(origin: Vector2, speed: Vector2, type: Kind, weapon_rank := 0) -> void:
	position = origin
	velocity = speed
	kind = type
	rank = weapon_rank
	_base_y = origin.y
	_origin_x = origin.x
	_launch_speed = speed.x


func friendly() -> bool:
	return kind in [Kind.PENCIL, Kind.MIST, Kind.CHORD, Kind.RELAY]


func damage() -> float:
	match kind:
		Kind.MIST: return 1.3 + 0.35 * rank
		Kind.CHORD: return 0.65 + 0.18 * rank
		Kind.RELAY: return 1.65 + 0.45 * rank
		_: return 1.0


func radius() -> float:
	match kind:
		Kind.MIST: return minf(17 + 3 * rank + age * 10, 43)
		Kind.RELAY: return 8
		_: return 3


static func return_offset(elapsed: float, turn: float, speed: float) -> Vector2:
	var distance := speed * (turn - absf(elapsed-turn))
	var height := 26 * smoothstep(turn-RETURN_CLIMB_TIME, turn+RETURN_CLIMB_TIME, elapsed)
	return Vector2(distance, -height)


func advance(dt: float, ground_bounce: float, floor_y: float) -> void:
	age += dt
	position += velocity * dt
	match kind:
		Kind.GROUND: position.y = _base_y - absf(sin(age * 7)) * ground_bounce
		Kind.RETURNING:
			# Rise into the head-high lane only at the turn, beyond the original target.
			position = Vector2(_origin_x, _base_y) + return_offset(age, turn_time, _launch_speed)
			velocity.x = _launch_speed if age < turn_time else -_launch_speed
		Kind.PUPIL_MASK: position.y = _base_y - absf(sin(age*4.5))*28
		Kind.PUPIL_NOTE: position.y = _base_y + sin(age * 6) * 9
		Kind.PUPIL_VIAL: velocity.y += 255 * dt
		Kind.RELAY:
			velocity.y += 370 * dt
			if position.y >= floor_y - 8:
				position.y = floor_y - 8
				velocity.y = -145


func expired(right_limit: float) -> bool:
	var lifetime := 3.8
	match kind:
		Kind.PENCIL: lifetime = 0.62
		Kind.CHORD, Kind.RELAY: lifetime = 1.05
		Kind.MIST: lifetime = 1.25
		Kind.RETURNING: lifetime = 2 * turn_time
		Kind.SHOCKWAVE: lifetime = 1.7
	return age > lifetime or position.y > 580 or position.x < -10 or position.x > right_limit
