extends SceneTree
## Matched trials run the production classroom, movement, hitboxes and attack timer.
const Data = preload("res://data/classroom_data.gd")
const Move = Data.BossMove
const Classroom = preload("res://classroom/classroom.gd")
const Controls = preload("res://input/game_input.gd")
const Projectile = preload("res://classroom/projectile.gd")
const ROOM: PackedScene = preload("res://classroom/classroom.tscn")
const TEMPLATE: Data = preload("res://data/math.tres")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for move: int in [Move.STOMP, Move.RUSH, Move.RETURNING, Move.SPOTLIGHT]:
		for evade: bool in [false, true]:
			var failure := await _trial(move, evade)
			if not failure.is_empty():
				push_error("FAIL %s (evade=%s): %s" % [Move.keys()[move], evade, failure])
				quit(1)
				return
	print("PASS four distinct boss hazards damage a stationary student and permit a clean dodge")
	quit(0)


func _trial(move: int, evade: bool) -> String:
	var data := TEMPLATE.duplicate() as Data
	data.boss_moves = PackedInt32Array([move])
	# Isolate one pattern on the final arena's flat floor. Ordinary input controls
	# movement in both trials, with the same start, HP, target and spawn protection.
	data.student_spawn = data.teacher_feet - Vector2(150,3)
	var room := ROOM.instantiate() as Classroom
	root.add_child(room)
	room.enter(data)
	room._start_fight(true)
	var controls := Controls.new()
	var student := room.student
	var teacher := room.teacher
	var initial_hp := student.hp
	var warned := false
	var seen_attack := false
	var distinctive := false
	var observed_recovery := false
	var jump_ticks := 0
	var last_y := teacher.feet.y
	var old_lane_x := student.position.x
	for _frame in 410:
		await physics_frame
		var duck := false
		var strafe := false
		if teacher.status == "windup":
			warned = teacher.windup > 0 and teacher.guarded and not teacher.cue_text().is_empty()
			if move == Move.SPOTLIGHT and evade and student.position.x > old_lane_x - 75:
				strafe = true
		if teacher.status == "attack":
			seen_attack = true
			match move:
				Move.STOMP:
					if teacher.feet.y < data.teacher_feet.y - 85: distinctive = true
					if evade and student.is_on_floor() and teacher.feet.y > last_y and teacher.feet.y < data.teacher_feet.y - 45:
						jump_ticks = 22
				Move.RUSH:
					var gap := absf(teacher.feet.x - student.position.x)
					if teacher.hazard_box().has_area() and absf(teacher.feet.x - data.teacher_feet.x) > 85: distinctive = true
					if evade and student.is_on_floor() and gap < 105: jump_ticks = 18
				Move.RETURNING:
					for shot in room.shots:
						if shot.kind != Projectile.Kind.RETURNING: continue
						if shot.velocity.x < 0 and absf(shot.position.x - student.position.x) < 90 and student.is_on_floor() and evade:
							jump_ticks = 22
						if shot.velocity.x > 0:
							distinctive = shot.position.y < data.teacher_feet.y - 27 or distinctive
							duck = evade
				Move.SPOTLIGHT:
					distinctive = teacher.hazard_box().has_point(Vector2(old_lane_x,data.teacher_feet.y - 125)) and is_equal_approx(teacher.target_x,old_lane_x)
		if teacher.status == "recovery":
			observed_recovery = not teacher.guarded and teacher.hazard_box().size == Vector2.ZERO
			break
		if jump_ticks > 0: Input.action_press(&"jump")
		else: Input.action_release(&"jump")
		jump_ticks -= 1
		if duck: Input.action_press(&"crouch")
		else: Input.action_release(&"crouch")
		if strafe: Input.action_press(&"left")
		else: Input.action_release(&"left")
		last_y = teacher.feet.y
		controls.sample()
		room.step(1.0/60,controls)
	var hp := student.hp
	for action: StringName in [&"jump",&"crouch",&"left"]:
		Input.action_release(action)
	room.queue_free()
	await physics_frame
	# A returning projectile is consumed on its first hit in the stationary run.
	# The evasive run must let it travel through the second, head-high lane.
	if not (warned and seen_attack and (distinctive or (move == Move.RETURNING and not evade)) and observed_recovery):
		return "windup=%s attack=%s movement/shape=%s recovery=%s" % [warned,seen_attack,distinctive,observed_recovery]
	if (evade and hp != initial_hp) or (not evade and hp >= initial_hp):
		return "HP started at %d, ended at %d" % [initial_hp,hp]
	return ""
