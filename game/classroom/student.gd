extends CharacterBody2D
## Platforming movement and damage timers; the classroom handles checkpoints.

signal jumped

const MAX_HP := 3

var hp := MAX_HP
var facing := 1.0
var invincible := 0.0
var _cooldown := 0.0
var _coyote := 0.0
var _buffer := 0.0


func reset_at(checkpoint: Vector2) -> void:
	position = checkpoint
	velocity = Vector2.ZERO
	hp = MAX_HP
	facing = 1.0
	invincible = 1.0
	_cooldown = 0.0
	_coyote = 0.0
	_buffer = 0.0


func step(dt: float, horizontal: float, jump_pressed: bool, jump_held: bool, right_limit: float) -> void:
	invincible = maxf(0, invincible - dt)
	_cooldown = maxf(0, _cooldown - dt)
	_buffer = 0.14 if jump_pressed else maxf(0, _buffer - dt)
	_coyote = 0.11 if is_on_floor() else maxf(0, _coyote - dt)
	velocity.x = move_toward(velocity.x, horizontal * 280, (2100 if horizontal != 0 else 2500) * dt)
	if horizontal != 0:
		facing = signf(horizontal)
	if _buffer > 0 and _coyote > 0:
		velocity.y = -490
		_buffer = 0
		_coyote = 0
		jumped.emit()
	if not jump_held and velocity.y < -220:
		velocity.y = -220
	velocity.y = minf(velocity.y + 1270 * dt, 800)
	move_and_slide()
	position.x = clampf(position.x, 12, right_limit)


func start_throw() -> bool:
	if _cooldown > 0:
		return false
	_cooldown = 0.27
	return true


func receive_hit(point: Vector2) -> bool:
	if invincible > 0 or not Rect2(position - Vector2(15, 43), Vector2(30, 44)).grow(4).has_point(point):
		return false
	hp -= 1
	invincible = 1.15
	return true
