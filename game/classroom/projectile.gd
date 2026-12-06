extends RefCounted
## Typed projectile state. Classroom combat owns collision and lifetime.

enum Kind { VOLLEY, FALL, GROUND, PENCIL }

var position: Vector2
var velocity: Vector2
var kind: Kind
var age := 0.0
var _base_y: float


func _init(origin: Vector2, speed: Vector2, type: Kind) -> void:
	position = origin
	velocity = speed
	kind = type
	_base_y = origin.y


func advance(dt: float, ground_bounce: float, volley_gravity: float) -> void:
	age += dt
	position += velocity * dt
	match kind:
		Kind.GROUND:
			position.y = _base_y - absf(sin(age * 7)) * ground_bounce
		Kind.VOLLEY:
			velocity.y += volley_gravity * dt


func expired(right_limit: float) -> bool:
	return age > 3.8 or position.y > 580 or position.x < -10 or position.x > right_limit
