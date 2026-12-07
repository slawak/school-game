extends Node2D
## Paints camera-relative world actors and dodge cues. Collision uses the same world data.
const ClassroomData = preload("res://data/classroom_data.gd")
const Student = preload("res://classroom/student.gd")
const Teacher = preload("res://classroom/teacher.gd")
const Pupil = preload("res://classroom/pupil.gd")
const Projectile = preload("res://classroom/projectile.gd")
const StageArt = preload("res://art/stage_art.gd")
const ActorArt = preload("res://art/actor_art.gd")
const ProjectileArt = preload("res://art/projectile_art.gd")
const Paint = preload("res://ui/paint.gd")
const ViewSettings = preload("res://data/view_settings.gd")
const INFECTED := Color("#a6ec64")
const WARNING := Color("#ffb459")
const OPEN := Color("#83f3db")
const SPECIAL_COLORS := [Color("#8de9b2"),Color("#e6a4ff"),Color("#ffc462")]

const PUPIL_SHEETS: Array[Texture2D] = [
	preload("res://art/pupil_athlete.png"),
	preload("res://art/pupil_scientist.png"),
	preload("res://art/pupil_musician.png"),
	preload("res://art/pupil_actor.png"),
]

var _data: ClassroomData
var _student: Student
var _teacher: Teacher
var _shots: Array[Projectile] = []
var _pupils: Array[Pupil] = []
var _stage := ""
var _camera_x := 0.0
var _clock := 0.0


func present(data: ClassroomData, student: Student, teacher: Teacher, shots: Array[Projectile], pupils: Array[Pupil], stage: String, camera_x: float, clock: float) -> void:
	_data = data
	_student = student
	_teacher = teacher
	_shots = shots
	_pupils = pupils
	_stage = stage
	_camera_x = camera_x
	_clock = clock
	queue_redraw()


func _draw() -> void:
	if _data == null: return
	var offset := Vector2(_camera_x,0)
	StageArt.classroom(self,ViewSettings.SIZE,_data.background,_camera_x)
	for i in _data.platforms.size():
		var platform := _data.platforms[i]
		var rect := Rect2(platform.position-offset,platform.size)
		if rect.end.x >= 0 and rect.position.x < ViewSettings.SIZE.x:
			StageArt.platform(self, rect, _data.accent, _data.theme, i, i == _data.arena_platform)
	for pupil in _pupils:
		if absf(pupil.position.x-_camera_x-480) < 525:
			_draw_pupil(pupil, pupil.position-offset)
	if _stage in ["midfight","escape","final","cured"]:
		_draw_teacher(offset)
	if _student.invincible <= 0 or fmod(_clock,0.12) < 0.075:
		var feet := _student.position-offset
		var duck := 0.52 if _student.crouching else 1.0
		draw_set_transform(feet.round(),0,Vector2(_student.facing,duck))
		var sprite := ActorArt.STUDENT
		var frame := 1+int(_clock*8)%2 if absf(_student.velocity.x)>20 else 0
		var width := sprite.get_width()/3.0
		draw_texture_rect_region(sprite,Rect2(-18,-46,36,46),Rect2(width*frame,0,width,sprite.get_height()))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for shot in _shots:
		var p := shot.position-offset
		if shot.kind <= Projectile.Kind.PENCIL: ProjectileArt.shot(self,p,_data,shot,_clock)
		else: _draw_other_shot(shot,p)


func _draw_teacher(offset: Vector2) -> void:
	var pos := _teacher.feet-offset
	if _stage == "cured" and _data.is_alien:
		# The signal collapses; only rescued humans remain standing in their room.
		for i in 12:
			var ray := Vector2.RIGHT.rotated(TAU * i / 12)
			var radius := 20.0 + fmod(_clock*35+i*4,42)
			var point := pos-Vector2(0,42)+ray*radius
			draw_rect(Rect2(point,Vector2(4,4)),OPEN)
		return
	var fighting := _stage in ["midfight","final"]
	if fighting:
		_draw_attack_tell(pos)
	var facing := 1.0 if _stage == "escape" else signf(_student.position.x-_teacher.feet.x)
	var height_scale := 1.0
	if fighting and _teacher.guarded and _teacher.slot >= 0:
		facing = _teacher.side
		if _teacher.pattern == Teacher.Move.RUSH:
			height_scale = 0.53 if _teacher.status == "attack" else 0.78
	ActorArt.actor(self,pos,facing,_clock,_stage != "cured",_data.teacher_sprite,height_scale)
	if _stage == "cured":
		Paint.chip(self,Rect2(pos.x-45,pos.y-100,90,20),"CURED",13)
	if not fighting: return
	var shield := WARNING if _teacher.guarded else OPEN
	draw_arc(pos-Vector2(0,37*height_scale),42*height_scale,0,TAU if _teacher.guarded else PI,36,Color(shield,0.65),3)
	var label := _teacher.cue_text()
	if _teacher.slot >= 0 and _teacher.guarded:
		label = _data.attack_names[_teacher.slot]+" · "+label
	Paint.chip(self,Rect2(clampf(pos.x-126,5,ViewSettings.SIZE.x-257),pos.y-110,252,25),label,13)


func _draw_attack_tell(pos: Vector2) -> void:
	var winding := _teacher.status == "windup"
	var active := _teacher.status == "attack"
	if not winding and not active: return
	var y := _data.platforms[0].position.y
	var transparent := Color(WARNING,0.2)
	var mark_x := _teacher.move_end_x - _camera_x
	var edge_x := 0.0 if _teacher.side < 0 else ViewSettings.SIZE.x
	match _teacher.pattern:
		Teacher.Move.VOLLEY, Teacher.Move.GROUND:
			if not winding: return
			var lane := y-(35 if _teacher.pattern == Teacher.Move.VOLLEY else 9)
			draw_rect(Rect2(minf(pos.x,edge_x),lane-4,absf(pos.x-edge_x),8),transparent)
			draw_dashed_line(Vector2(pos.x,lane),Vector2(edge_x,lane),WARNING,1.5,12)
		Teacher.Move.FALL:
			if not winding: return
			for i in range(-1,2):
				var x := _teacher.fall_x(i,_data)-_camera_x
				draw_rect(Rect2(x-8,y-210,16,210),transparent)
				draw_line(Vector2(x-13,y-2),Vector2(x+13,y-2),WARNING,3)
		Teacher.Move.STOMP:
			# The landing reticle stays in place even when the sprite travels overhead.
			draw_arc(Vector2(mark_x,y),24,PI,TAU,24,WARNING,2)
			draw_line(Vector2(mark_x-34,y-2),Vector2(mark_x+34,y-2),WARNING,3)
			draw_polyline(PackedVector2Array([Vector2(mark_x-8,y-18),Vector2(mark_x,y-10),Vector2(mark_x+8,y-18)]),WARNING,2)
		Teacher.Move.RUSH:
			if not winding: return
			draw_rect(Rect2(minf(pos.x,mark_x)-22,y-31,absf(pos.x-mark_x)+44,31),transparent)
			draw_dashed_line(Vector2(pos.x,y-14),Vector2(mark_x,y-14),WARNING,2,12)
			draw_polyline(PackedVector2Array([Vector2(mark_x-_teacher.side*11,y-22),Vector2(mark_x,y-14),Vector2(mark_x-_teacher.side*11,y-6)]),WARNING,3)
		Teacher.Move.RETURNING:
			if not winding: return
			var origin := Vector2(pos.x,y-9)
			var turn := _teacher.return_turn_time()
			var speed := _teacher.side * Teacher.RETURN_SPEED
			var curve := PackedVector2Array()
			for i in 13:
				var elapsed := turn + Projectile.RETURN_CLIMB_TIME * (i / 6.0 - 1.0)
				curve.append(origin + Projectile.return_offset(elapsed,turn,speed))
			draw_dashed_line(origin,curve[0],WARNING,2,9)
			draw_polyline(curve,WARNING,2)
			draw_dashed_line(curve[-1],origin+Projectile.return_offset(2*turn,turn,speed),WARNING,2,9)
		Teacher.Move.SPOTLIGHT:
			var width := Teacher.BEAM_HALF_WIDTH
			draw_rect(Rect2(mark_x-width,0,width*2,y),Color(WARNING,0.45) if active else transparent)
			for side_offset: int in [-1,1]:
				var x := mark_x + side_offset*width
				if active: draw_line(Vector2(x,0), Vector2(x,y), WARNING,3)
				else: draw_dashed_line(Vector2(x,0),Vector2(x,y),WARNING,2,16)
			draw_line(Vector2(mark_x-width-5,y-2),Vector2(mark_x+width+5,y-2),WARNING,3)


func _draw_pupil(pupil: Pupil, feet: Vector2) -> void:
	var cured := pupil.hp <= 0
	var height := pupil.height()
	var width := height * 0.8
	var frame := 0 if cured or pupil.windup > 0 else 1 + int(_clock * 8 + pupil.year) % 2
	var age_row := 0 if pupil.year < 8 else 1
	var sheet := PUPIL_SHEETS[pupil.role]
	var frame_size := Vector2(sheet.get_width() / 3.0, sheet.get_height() / 2.0)
	var src := Rect2(Vector2(frame, age_row) * frame_size, frame_size)
	var size := Vector2(width,height)
	draw_set_transform(feet.round(),0,Vector2(pupil.facing,1))
	draw_texture_rect_region(sheet,Rect2(Vector2(-width/2,-height),size),src)
	var eye := Vector2(width * 0.13, -height * 0.75)
	draw_rect(Rect2(eye-Vector2(1.5,1),Vector2(3.5,2.1)),OPEN if cured else INFECTED)
	if pupil.windup > 0 and not cured:
		var hand := Vector2(width*0.34,-height*0.44)
		draw_arc(hand,7.0+1.5*sin(_clock*15),0,TAU,16,WARNING,1.3)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	var title: String = "CURED" if cured else "%s · Y%d" % [Pupil.NAMES[pupil.role],pupil.year]
	if pupil.windup > 0 and not cured: title = ["CHARGE","FLASK","NOTE","MASK"][pupil.role]
	var p := feet-Vector2(0,pupil.height()+12)
	draw_rect(Rect2(p-Vector2(44,11),Vector2(88,16)),Paint.INK)
	draw_string(ThemeDB.fallback_font,p-Vector2(44,-1),title,HORIZONTAL_ALIGNMENT_CENTER,88,11,OPEN if cured else (WARNING if pupil.windup > 0 else Paint.TEXT))


func _draw_other_shot(shot: Projectile, pos: Vector2) -> void:
	match shot.kind:
		Projectile.Kind.MIST:
			var radius := shot.radius()
			draw_circle(pos,radius,Color(SPECIAL_COLORS[0],0.3))
			draw_arc(pos,radius,0,TAU,24,SPECIAL_COLORS[0],2)
			draw_line(pos-Vector2(5,0),pos+Vector2(5,0),SPECIAL_COLORS[0],2)
			draw_line(pos-Vector2(0,5),pos+Vector2(0,5),SPECIAL_COLORS[0],2)
		Projectile.Kind.CHORD, Projectile.Kind.PUPIL_NOTE:
			var color: Color = SPECIAL_COLORS[1] if shot.friendly() else WARNING
			draw_circle(pos,5,color)
			draw_line(pos+Vector2(4,0),pos+Vector2(4,-12),color,2)
		Projectile.Kind.RELAY:
			draw_circle(pos,8,SPECIAL_COLORS[2])
			draw_arc(pos+Vector2(-4,0),6,-1.3,1.3,10,Paint.INK,2)
		Projectile.Kind.SHOCKWAVE:
			var toward := signf(shot.velocity.x)
			var crest := PackedVector2Array([pos+Vector2(-17*toward,7),pos+Vector2(-7*toward,-3),pos+Vector2(6*toward,-10),pos+Vector2(10*toward,7)])
			draw_colored_polygon(crest,WARNING)
			draw_line(crest[1],crest[2],Color.WHITE,2.0)
		Projectile.Kind.RETURNING:
			draw_line(pos-Vector2(signf(shot.velocity.x)*20,0),pos,WARNING,2)
			draw_arc(pos,13,_clock*5,_clock*5+PI,14,WARNING,2)
			ProjectileArt.shot(self,pos,_data,shot,_clock)
		Projectile.Kind.PUPIL_MASK:
			draw_circle(pos,8,Color("#ffe6c0"))
			draw_circle(pos+Vector2(-3,-2),1.5,Paint.INK)
			draw_circle(pos+Vector2(3,-2),1.5,Paint.INK)
			draw_arc(pos,4,0,PI,8,Paint.INK,1)
		Projectile.Kind.PUPIL_VIAL:
			draw_circle(pos,6,Color("#c5ee7f"))
			draw_rect(Rect2(pos-Vector2(3,10),Vector2(6,7)),Color("#c5ee7f"))
