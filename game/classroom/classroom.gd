extends Node2D
## Runs both halves of a room and emits progress only when a cure is completed.
signal cue_requested(cue: Sound.Cue)
signal stamp_earned
signal finished
signal special_selected(index: int)
signal combat_event(key: String)

const ClassroomData = preload("res://data/classroom_data.gd")
const GameInput = preload("res://input/game_input.gd")
const Sound = preload("res://audio/sound.gd")
const Student = preload("res://classroom/student.gd")
const Teacher = preload("res://classroom/teacher.gd")
const Pupil = preload("res://classroom/pupil.gd")
const Projectile = preload("res://classroom/projectile.gd")
const View = preload("res://classroom/classroom_view.gd")
const ViewSettings = preload("res://data/view_settings.gd")
const SPECIAL_NAMES := ["Antidote mist", "Resonance chord", "Relay ball"]

const ALIEN_HP := 24.0
const RETRY_DELAY := 0.65

@onready var student: Student = $Student
@onready var _geometry: Node2D = $Geometry
@onready var _view: View = $View

var data: ClassroomData
var teacher := Teacher.new()
var shots: Array[Projectile] = []
var pupils: Array[Pupil] = []
var stage := "approach"
var arena := false
var finishing := false
var camera_x := 0.0
var toast := ""
var toast_time := 0.0
var equipped_special := -1
var special_ranks: Array[int] = [0,0,0]
var special_cooldown := 0.0
var _retry_left := 0.0
var _checkpoint := Vector2.ZERO
var _stage_timer := 0.0
var _clock := 0.0


func _ready() -> void:
	student.jumped.connect(func() -> void: cue_requested.emit(Sound.Cue.JUMP))


func enter(room_data: ClassroomData, ranks: Array[int] = [], equipped := -1) -> void:
	data = room_data
	for i in special_ranks.size():
		special_ranks[i] = maxi(0,ranks[i]) if i < ranks.size() else 0
	equipped_special = equipped if equipped >= 0 and equipped < 3 and special_ranks[equipped] > 0 else -1
	if equipped_special < 0: _cycle(1,false)
	_retry_left = 0.0
	stage = "approach"
	arena = false
	finishing = false
	camera_x = 0.0
	_clock = 0.0
	_stage_timer = 0.0
	special_cooldown = 0.0
	_checkpoint = data.student_spawn
	pupils.clear()
	shots.clear()
	_build_geometry()
	_spawn_pair(false)
	student.reset_at(_checkpoint)
	_note("Head right to find the pupils",2.4)
	_render()
	show()


func leave() -> void:
	hide()
	shots.clear()
	pupils.clear()
	_clear_geometry()


func step(dt: float, controls: GameInput) -> void:
	_clock += dt
	toast_time = maxf(0, toast_time-dt)
	special_cooldown = maxf(0, special_cooldown-dt)
	if _retry_left > 0:
		_retry_left = maxf(0, _retry_left - dt)
		if _retry_left == 0:
			_respawn()
			camera_x = clampf(student.position.x-345,0,maxf(0,data.world_width-ViewSettings.SIZE.x))
		_render()
		return
	if finishing:
		_stage_timer -= dt
		if _stage_timer <= 0: finished.emit()
		else: _render()
		return
	if controls.special_cycle != 0:
		_cycle(controls.special_cycle)
	student.step(dt,controls.motion().x,controls.pressed(&"jump"),controls.held(&"jump"),data.world_width-50,controls.held(&"crouch"))
	if student.position.y > ViewSettings.SIZE.y+40:
		_defeated()
	else:
		_step_encounter(dt,controls)
	camera_x = clampf(student.position.x-345,0,maxf(0,data.world_width-ViewSettings.SIZE.x))
	_render()


func _step_encounter(dt: float, controls: GameInput) -> void:
	if stage == "escape":
		_stage_timer -= dt
		teacher.feet.x += dt * 370
		student.position.x = minf(student.position.x, mid_gate()+145)
		if _stage_timer <= 0:
			stage = "second"
			_spawn_pair(true)
			_note("Follow the carrier",1.3)
	elif not arena:
		var gate := mid_gate() if stage == "approach" else final_gate()
		if student.position.x >= gate:
			if infected_left() > 0:
				student.position.x = gate
				if toast_time <= 0: _note("Cure the remaining pupils",1.1)
			else:
				_start_fight(stage == "second")
	if arena:
		var anchor := data.teacher_feet.x if stage == "final" else mid_gate()+176
		student.position.x = clampf(student.position.x,anchor-425,anchor+125)
		if teacher.step(dt,student.position,data,shots):
			cue_requested.emit(Sound.Cue.ATTACK)
		var student_height := 20.0 if student.crouching else 40.0
		var student_box := Rect2(student.position - Vector2(12,student_height), Vector2(24,student_height))
		if teacher.hazard_box().intersects(student_box):
			if _hurt(student_box.get_center()): return
	for pupil in pupils:
		if pupil.hp <= 0: continue
		pupil.step(dt,student.position,shots)
		if pupil.box().has_point(student.position-Vector2(0,12)):
			if _hurt(student.position-Vector2(0,12)): return
	if (controls.held(&"throw") or controls.pressed(&"throw")) and student.start_throw():
		var origin := student.position + Vector2(student.facing*13,-13 if student.crouching else -24)
		shots.append(Projectile.new(origin,Vector2(student.facing*535,0),Projectile.Kind.PENCIL))
		cue_requested.emit(Sound.Cue.THROW)
	if controls.pressed(&"special") or controls.held(&"special"):
		_use_special()
	_step_shots(dt)
	if _retry_left == 0 and arena and teacher.hp <= 0: _end_fight()


func infected_left() -> int:
	var count := 0
	for pupil in pupils:
		if pupil.hp > 0: count += 1
	return count


func mid_gate() -> float:
	return data.platforms[data.mid_checkpoint_platform].position.x + 32


func final_gate() -> float:
	return maxf(data.platforms[data.arena_platform].position.x+32,data.teacher_feet.x-240)


func _spawn_pair(second: bool) -> void:
	var floor_y := data.platforms[0].position.y
	for i in 2:
		var slot := i + (2 if second else 0)
		var role := (int(data.theme) + slot) % 4
		var year := 2 + (int(data.theme)*2 + slot*3) % 10
		pupils.append(Pupil.new(Vector2(data.pupil_stations[slot], floor_y), role, year))


func _start_fight(final_fight: bool, retry := false) -> void:
	arena = true
	stage = "final" if final_fight else "midfight"
	var floor_y := data.platforms[0].position.y
	var anchor := data.teacher_feet if final_fight else Vector2(mid_gate()+176,floor_y)
	# Starting from the platform top (middle) and from the far side of the final desk
	# keeps each checkpoint clear of solid furniture even after a retry.
	_checkpoint = Vector2(final_gate()+16,floor_y-3) if final_fight else data.platforms[data.mid_checkpoint_platform].position+Vector2(32,-3)
	teacher.start(anchor,ALIEN_HP if data.is_alien and final_fight else (8.0 if final_fight else 4.0),final_fight)
	shots.clear()
	if not retry: cue_requested.emit(Sound.Cue.CHECKPOINT)
	_note("Source encounter" if data.is_alien else ("Final cure" if final_fight else "Carrier sighted"),1.4)


func _end_fight() -> void:
	shots.clear()
	arena = false
	if stage == "midfight":
		stage = "escape"
		_stage_timer = 1.0
		_note("The carrier is escaping!",1.6)
		_checkpoint = data.platforms[data.mid_checkpoint_platform].position+Vector2(32,-3)
		return
	stage = "cured"
	finishing = true
	_stage_timer = 1.45
	_note("The source is neutralized!" if data.is_alien else data.teacher_name+" is cured!",1.45)
	stamp_earned.emit()


func _cycle(direction: int, announce := true) -> void:
	var start := equipped_special
	if start < 0 and direction < 0: start = 0
	for step_index in range(1,4):
		var next := posmod(start+direction*step_index,3)
		if special_ranks[next] > 0:
			equipped_special = next
			if announce:
				special_selected.emit(next)
				_note(SPECIAL_NAMES[next]+" · rank "+str(special_ranks[next]),1.2)
			return


func _use_special() -> void:
	if equipped_special < 0 or special_cooldown > 0: return
	var origin := student.position+Vector2(student.facing*15,-14 if student.crouching else -25)
	var rank := special_ranks[equipped_special]
	var forward := Vector2(student.facing,0)
	match equipped_special:
		0: shots.append(Projectile.new(origin,forward*305,Projectile.Kind.MIST,rank))
		1:
			for i in range(-1,2):
				shots.append(Projectile.new(origin,forward.rotated(i*0.13)*440,Projectile.Kind.CHORD,rank))
		2: shots.append(Projectile.new(origin,Vector2(student.facing*450,-75),Projectile.Kind.RELAY,rank))
	special_cooldown = 0.85 if equipped_special == 2 else 1.15
	cue_requested.emit(Sound.Cue.THROW)
	combat_event.emit("specials_used")


func shield_band() -> int:
	if not data.is_alien or stage != "final": return 0
	if teacher.hp <= ALIEN_HP / 3: return 2
	if teacher.hp <= ALIEN_HP * 2 / 3: return 1
	return 0


func weakness() -> int:
	return (data.weakness + shield_band()) % 3


func resistance() -> int:
	return (data.resistance + shield_band()) % 3


func hit_power(shot: Projectile) -> float:
	var family := int(shot.kind)-int(Projectile.Kind.MIST)
	var factor := 1.0
	if family >= 0 and family < 3:
		if family == weakness(): factor = 1.65
		elif family == resistance(): factor = 0.6
	return shot.damage()*factor*(0.25 if teacher.guarded else 1.0)


func _strike(shot: Projectile) -> bool:
	for pupil in pupils:
		if pupil.hp <= 0 or pupil.get_instance_id() in shot.struck: continue
		if pupil.box().grow(shot.radius()).has_point(shot.position):
			pupil.hp = maxf(0.0,pupil.hp-shot.damage())
			shot.struck.append(pupil.get_instance_id())
			cue_requested.emit(Sound.Cue.HIT)
			if pupil.hp <= 0: combat_event.emit("pupils_cured")
			if shot.kind != Projectile.Kind.MIST: return true
	if arena and teacher.get_instance_id() not in shot.struck and teacher.box().grow(shot.radius()).has_point(shot.position):
		var previous_band := shield_band()
		teacher.hp = maxf(0.0,teacher.hp-hit_power(shot))
		if teacher.hp > 0 and previous_band != shield_band():
			_note("Signal shifted! Try " + SPECIAL_NAMES[weakness()], 2.0)
		shot.struck.append(teacher.get_instance_id())
		cue_requested.emit(Sound.Cue.HIT)
		return shot.kind != Projectile.Kind.MIST
	return false


func _step_shots(dt: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var shot := shots[i]
		shot.advance(dt,data.ground_bounce,data.platforms[0].position.y)
		if shot.friendly():
			if (shot.kind == Projectile.Kind.PENCIL and _hits_furniture(shot.position)) or _strike(shot):
				shots.remove_at(i)
				continue
		elif student.receive_hit(shot.position):
			shots.remove_at(i)
			if student.hp <= 0:
				_defeated()
				return
			cue_requested.emit(Sound.Cue.HURT)
			continue
		if shot.expired(data.world_width+30): shots.remove_at(i)


func _hits_furniture(point: Vector2) -> bool:
	for prop in data.platforms:
		if prop.position.y < data.platforms[0].position.y and prop.has_point(point): return true
	return false


func _hurt(pos: Vector2) -> bool:
	if student.receive_hit(pos):
		if student.hp <= 0:
			_defeated()
			return true
		cue_requested.emit(Sound.Cue.HURT)
	return false


func _defeated() -> void:
	_retry_left = RETRY_DELAY
	student.hp = 0
	shots.clear()
	combat_event.emit("retries")
	cue_requested.emit(Sound.Cue.DEFEAT)
	_note("Signal lost…", RETRY_DELAY)


func _respawn() -> void:
	student.reset_at(_checkpoint)
	shots.clear()
	if arena: _start_fight(stage == "final", true)
	cue_requested.emit(Sound.Cue.RETURN)
	_note("Back at your checkpoint",1.2)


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


func _note(message: String, duration: float) -> void:
	toast = message
	toast_time = duration


func _render() -> void:
	_view.present(data,student,teacher,shots,pupils,stage,camera_x,_clock)
