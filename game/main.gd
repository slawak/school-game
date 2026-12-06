extends Node2D
## Single-player prototype. World positions use the student's feet as origin.
const Art = preload("res://art.gd")
const Sound = preload("res://sound.gd")
const SIZE := Vector2(960, 540)
const SUBJECTS := ["Math", "Music", "Literature"]
const TEACHERS := ["Professor Delta", "Maestra Reed", "Ms. Quill"]
const ATTACKS := [["Equation volley","Falling fractions","Sine wave"],["Staccato notes","Chord cascade","Bass wave"],["Flying books","Falling footnotes","Rolling scroll"]]
const DOORS := [Vector2(275,230), Vector2(465,277), Vector2(655,324)]
const ACCENTS := [Color("#8fd3ad"), Color("#ffc783"), Color("#d8b8e4")]
const TEXT := Color("#fff1d2")
const INK := Color("#182432")
const ACTIONS := ["left","right","up","down","jump","throw","pause"]
const TOUCH_BUTTONS := {"left":Vector2(65,466),"right":Vector2(189,466),"up":Vector2(127,417),"down":Vector2(127,501),"jump":Vector2(887,447),"throw":Vector2(791,466)}
const BOSS_X := 1810.0
const FLOOR_Y := 416.0
const SAVE_PATH := "user://after_class.cfg"
const MENU_TOUCH_BUTTON := Rect2(360,324,240,44)
const MENU_SOUND_BUTTON := Rect2(360,378,240,44)
const MENU_CORRIDOR_BUTTON := Rect2(360,432,240,44)

var qa_run := "--agent-qa" in OS.get_cmdline_user_args()
var phase := "hall"
var room := 0
var paused := false
var cleared := [false,false,false]
var hall_feet := Vector2(268,305)
var walk_target := -1
var player := CharacterBody2D.new()
var platforms: Array[Rect2] = []
var geometry := Node2D.new()
var camera_x := 0.0
var facing := 1.0
var hp := 3
var boss_hp := 6
var boss_feet := Vector2(BOSS_X,FLOOR_Y)
var arena := false
var shots: Array[Dictionary] = []
var respawns := 0
var checkpoint := Vector2(82,FLOOR_Y-3)
var clock := 0.0
var invincible := 0.0
var cooldown := 0.0
var coyote := 0.0
var buffer := 0.0
var attack_timer := 0.0
var pattern := -1
var windup := 0.0
var attack_target := 0.0
var toast := ""
var toast_time := 0.0
var held := {}
var last := {}
var just := {}
var pending := {}
var touch_ids := {}
var touch_enabled := true
var touch_seen := false
var sound_on := true
var audio_activated := not OS.has_feature("web")
var audio_focused := true
var soundtrack := Sound.new()
var input_kind := "Keyboard"
var motion := Vector2.ZERO
var stamp_timer := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bind_actions()
	_load_progress()
	add_child(soundtrack)
	_sync_audio()
	add_child(geometry)
	add_child(player)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24,40)
	collider.shape = shape
	collider.position = Vector2(0,-20)
	player.add_child(collider)
	player.floor_snap_length = 4
	player.position = checkpoint
	for action in ACTIONS:
		held[action] = false
		last[action] = false
		just[action] = false
	queue_redraw()
	if qa_run:
		var runner = load("res://qa/playthrough.gd")
		add_child.call_deferred(runner.new())


func _bind_actions() -> void:
	var keys := {"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"jump":[KEY_SPACE,KEY_Z],"throw":[KEY_X,KEY_J,KEY_ENTER],"pause":[KEY_ESCAPE,KEY_P],"sound":[KEY_M]}
	var buttons := {"left":JOY_BUTTON_DPAD_LEFT,"right":JOY_BUTTON_DPAD_RIGHT,"up":JOY_BUTTON_DPAD_UP,"down":JOY_BUTTON_DPAD_DOWN,"jump":JOY_BUTTON_A,"throw":JOY_BUTTON_X,"pause":JOY_BUTTON_START,"sound":JOY_BUTTON_Y}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action,0.22)
		for key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action,event)
		var btn := InputEventJoypadButton.new()
		btn.button_index = buttons[action]
		btn.device = -1
		InputMap.action_add_event(action,btn)
	for pair in [["left",JOY_AXIS_LEFT_X,-1.0],["right",JOY_AXIS_LEFT_X,1.0],["up",JOY_AXIS_LEFT_Y,-1.0],["down",JOY_AXIS_LEFT_Y,1.0]]:
		var axis := InputEventJoypadMotion.new()
		axis.axis = pair[1]
		axis.axis_value = pair[2]
		axis.device = -1
		InputMap.action_add_event(pair[0],axis)

func _load_progress() -> void:
	if qa_run: return
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for i in 3:
			cleared[i] = cfg.get_value("stamps",SUBJECTS[i],false) == true
		touch_enabled = cfg.get_value("input","touch_overlay",true) == true
		sound_on = cfg.get_value("audio","enabled",true) == true

func _save() -> void:
	if qa_run: return
	var cfg := ConfigFile.new()
	for i in 3:
		cfg.set_value("stamps",SUBJECTS[i],cleared[i])
	cfg.set_value("input","touch_overlay",touch_enabled)
	cfg.set_value("audio","enabled",sound_on)
	cfg.save(SAVE_PATH)

func _sync_audio() -> void:
	var track := "hall" if phase == "hall" else ""
	if phase == "room" and stamp_timer <= 0:
		track = SUBJECTS[room].to_lower()
	soundtrack.sync(sound_on and audio_activated and not qa_run, track, paused or not audio_focused)

func _toggle_sound() -> void:
	sound_on = not sound_on
	_save()
	_sync_audio()
	if sound_on:
		soundtrack.effect("select")
	queue_redraw()

func _touch_controls_visible() -> bool:
	return touch_seen and touch_enabled

func _touch_controls_mode() -> String:
	if not touch_enabled: return "Off"
	return "On" if touch_seen else "Auto"

func _toggle_touch_controls() -> void:
	touch_enabled = not touch_enabled
	touch_ids.clear()
	_save()
	queue_redraw()

func _input(e:InputEvent) -> void:
	# A web browser may not start audio before a keyboard, mouse, or touch gesture.
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed():
		audio_activated = true
	if e.is_action_pressed("sound") and not e.is_echo():
		_toggle_sound()
		return
	for a in ["jump","throw","pause"]:
		if e.is_action_pressed(a): pending[a] = true
	if e is InputEventScreenTouch:
		input_kind = "Touch"
		_pointer(e.index,e.position,e.pressed)
		if e.pressed: touch_seen = true
	elif e is InputEventScreenDrag:
		_drag(e.index,e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_pointer(-1,e.position,e.pressed)
	elif e is InputEventMouseMotion and touch_ids.has(-1):
		_drag(-1,e.position)
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value)>0.25):
		input_kind = "Gamepad"
	elif e is InputEventKey and e.pressed and not e.echo:
		input_kind = "Keyboard"
		if e.physical_keycode == KEY_T:
			_toggle_touch_controls()

func _pointer(id:int, p:Vector2, pressed:bool) -> void:
	if not pressed:
		touch_ids.erase(id)
		return
	if p.distance_to(Vector2(921,40)) <= 28 and phase != "complete":
		paused = not paused
		touch_ids.clear()
		return
	if paused:
		if Rect2(360,270,240,44).has_point(p):
			paused = false
		elif MENU_TOUCH_BUTTON.has_point(p):
			_toggle_touch_controls()
		elif MENU_SOUND_BUTTON.has_point(p):
			_toggle_sound()
		elif phase == "room" and MENU_CORRIDOR_BUTTON.has_point(p):
			_return_hall()
		return
	if phase == "complete":
		phase = "hall"
		return
	var action := _hit_button(p)
	if action != "":
		touch_ids[id] = action
		if action in ["jump","throw"]: pending[action] = true
	elif phase == "hall":
		for i in 3:
			if p.distance_to(DOORS[i]-Vector2(0,32)) < 53:
				walk_target = i
				break

func _drag(id:int, p:Vector2) -> void:
	if touch_ids.has(id):
		touch_ids[id] = _hit_button(p)

func _hit_button(p:Vector2) -> String:
	if not _touch_controls_visible():
		return ""
	var best := ""
	var nearest := 999.0
	for action in TOUCH_BUTTONS:
		if (phase == "room" and action in ["up","down"]) or (phase == "hall" and action == "throw"):
			continue
		var distance := p.distance_to(TOUCH_BUTTONS[action])
		var radius := 46.0 if action in ["jump","throw"] else 36.0
		if distance <= radius and distance < nearest:
			nearest = distance
			best = action
	return best

func _notification(what:int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		audio_focused = false
		touch_ids.clear()
		pending.clear()
		if is_node_ready() and phase == "room":
			paused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		audio_focused = true

func _physics_process(dt:float) -> void:
	var touches := touch_ids.values()
	for action in ACTIONS:
		held[action] = Input.is_action_pressed(action) or action in touches
		just[action] = pending.has(action) or (held[action] and not last[action])
		last[action] = held[action]
	pending.clear()
	if just["pause"] and phase != "complete":
		paused = not paused
	if paused:
		if just["jump"]: paused = false
		elif just["throw"] and phase == "room": _return_hall()
		_sync_audio()
		queue_redraw()
		return
	clock += dt
	toast_time = maxf(0,toast_time-dt)
	motion = Vector2(float(held["right"])-float(held["left"]),float(held["down"])-float(held["up"]))
	if phase == "hall":
		_hall_step(dt)
	elif phase == "room":
		_room_step(dt)
	elif just["jump"] or just["throw"]:
		phase = "hall"
	_sync_audio()
	queue_redraw()

func _nearest_door() -> int:
	for i in 3:
		if hall_feet.distance_to(DOORS[i]) < 88: return i
	return -1

func _hall_step(dt:float) -> void:
	if motion != Vector2.ZERO:
		walk_target = -1
	elif walk_target >= 0:
		var delta:Vector2 = DOORS[walk_target] - hall_feet
		if delta.length() <= 15:
			_enter(walk_target)
			return
		motion = delta.normalized()
	hall_feet += motion.limit_length(1)*220*dt
	hall_feet.x = clampf(hall_feet.x,130,825)
	var back := 225.0+(hall_feet.x-275)*0.247
	hall_feet.y = clampf(hall_feet.y,back,back+135)
	if absf(motion.x) > 0.05: facing = signf(motion.x)
	if just["jump"] or just["throw"]:
		var near := _nearest_door()
		if near >= 0: _enter(near)

func _enter(index:int) -> void:
	room = index
	phase = "room"
	walk_target = -1
	arena = false
	paused = false
	boss_hp = 6
	hp = 3
	pattern = -1
	attack_timer = 1.0
	windup = 0
	stamp_timer = 0
	camera_x = 0
	shots.clear()
	checkpoint = Vector2(82,FLOOR_Y-3)
	_build_room()
	_respawn(false)
	_note(SUBJECTS[room] + "  /  Reach the teacher",2.4)
	soundtrack.effect("door")

func _build_room() -> void:
	_clear_geometry()
	var layouts := [
		[Rect2(0,416,350,140),Rect2(425,394,215,164),Rect2(708,359,165,200),Rect2(945,402,245,156),Rect2(1260,416,800,144)],
		[Rect2(0,416,315,144),Rect2(389,385,190,175),Rect2(642,352,182,208),Rect2(895,390,242,170),Rect2(1214,416,846,144)],
		[Rect2(0,416,330,144),Rect2(399,397,170,163),Rect2(640,350,192,210),Rect2(902,382,222,178),Rect2(1200,416,860,144)]]
	for rect in layouts[room]:
		platforms.append(rect)
		var body := StaticBody2D.new()
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		col.shape = shape
		body.position = rect.get_center()
		body.add_child(col)
		geometry.add_child(body)

func _clear_geometry() -> void:
	platforms.clear()
	for child in geometry.get_children():
		geometry.remove_child(child)
		child.queue_free()

func _respawn(count_it:bool) -> void:
	if count_it: respawns += 1
	player.position = checkpoint
	player.velocity = Vector2.ZERO
	facing = 1
	hp = 3
	invincible = 1.0
	buffer = 0
	coyote = 0
	cooldown = 0
	shots.clear()
	if arena:
		boss_hp = 6
		attack_timer = 1.1
		windup = 0

func _room_step(dt:float) -> void:
	if stamp_timer > 0:
		stamp_timer -= dt
		if stamp_timer <= 0:
			_return_hall()
			if cleared.count(true) == 3: phase = "complete"
		return
	invincible = maxf(0,invincible-dt)
	cooldown = maxf(0,cooldown-dt)
	buffer = 0.14 if just["jump"] else maxf(0,buffer-dt)
	coyote = 0.11 if player.is_on_floor() else maxf(0,coyote-dt)
	var v := player.velocity
	v.x = move_toward(v.x,motion.x*280, (2100 if motion.x != 0 else 2500)*dt)
	if motion.x != 0: facing = signf(motion.x)
	if buffer > 0 and coyote > 0:
		v.y = -490
		buffer = 0
		coyote = 0
		soundtrack.effect("jump")
	if not held["jump"] and v.y < -220: v.y = -220
	v.y = minf(v.y+1270*dt,800)
	player.velocity = v
	player.move_and_slide()
	player.position.x = clampf(player.position.x,12,2010)
	camera_x = clampf(player.position.x-345,0,1100)
	if player.position.y > SIZE.y+40:
		_respawn(true)
		_note("Back at your checkpoint",1.3)
		soundtrack.effect("hurt")
		return
	if not arena and player.position.x > platforms[4].position.x+32 and player.is_on_floor():
		arena = true
		checkpoint = Vector2(platforms[4].position.x+42,FLOOR_Y-3)
		_note("Final exam  /  " + TEACHERS[room],2.2)
		soundtrack.effect("checkpoint")
	elif not arena and player.is_on_floor() and player.position.x > platforms[2].position.x+30 and checkpoint.x < 150:
		checkpoint = Vector2(platforms[2].position.x+35,platforms[2].position.y-2)
		_note("Checkpoint",1.2)
		soundtrack.effect("checkpoint")
	if (held["throw"] or just["throw"]) and cooldown <= 0:
		_shot(player.position+Vector2(facing*13,-24),Vector2(facing*535,0),3)
		cooldown = 0.27
		soundtrack.effect("throw")
	if arena:
		_boss_step(dt)
	_step_shots(dt)
	if boss_hp <= 0:
		cleared[room] = true
		_save()
		shots.clear()
		stamp_timer = 1.2
		_note(SUBJECTS[room] + " stamp earned!",1.3)
		soundtrack.effect("final" if cleared.count(true) == 3 else "clear")

func _boss_step(dt:float) -> void:
	attack_timer -= dt
	if windup > 0:
		windup -= dt
		if windup <= 0: _release_attack()
	elif attack_timer <= 0:
		pattern = (pattern + 1) % 3
		attack_target = player.position.x
		windup = 0.65
		attack_timer = 2.3 if room == 1 else 2.55

func _release_attack() -> void:
	soundtrack.effect("attack")
	var origin := boss_feet+Vector2(0,-39)
	var side := signf(player.position.x-origin.x)
	if side == 0: side = -1
	match pattern:
		0:
			var aim := origin.direction_to(player.position+Vector2(0,-21))
			for i in range(-1,2):
				_shot(origin,aim.rotated(i*(0.16+room*0.02))*(170+20*room),0)
		1:
			for i in range(-1,2):
				_shot(Vector2(attack_target+i*(62+room*9),105-absi(i)*24),Vector2(i*room*9,205+room*15),1)
		2:
			for i in 2:
				_shot(Vector2(origin.x-i*side*62,FLOOR_Y-13),Vector2(side*(205+room*12),0),2)

func _shot(pos:Vector2,vel:Vector2,kind:int) -> void:
	shots.append({"pos":pos,"vel":vel,"kind":kind,"age":0.0,"base_y":pos.y})

func _step_shots(dt:float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var s:Dictionary = shots[i]
		s.age += dt
		s.pos += s.vel * dt
		if s.kind == 2 and room == 0:
			s.pos.y = s.base_y - absf(sin(s.age*7))*20
		elif s.kind == 0 and room == 2:
			s.vel.y += 14*dt
		if s.kind == 3 and arena and Rect2(boss_feet-Vector2(26,73),Vector2(52,73)).has_point(s.pos):
			boss_hp -= 1
			shots.remove_at(i)
			if boss_hp > 0: soundtrack.effect("hit")
		elif s.kind != 3 and invincible <= 0 and Rect2(player.position-Vector2(15,43),Vector2(30,44)).grow(4).has_point(s.pos):
			hp -= 1
			soundtrack.effect("hurt")
			invincible = 1.15
			shots.remove_at(i)
			if hp <= 0:
				_respawn(true)
				return
		elif s.age > 3.8 or s.pos.y > 580 or s.pos.x < -10 or s.pos.x > 2090:
			shots.remove_at(i)

func _return_hall() -> void:
	phase = "hall"
	hall_feet = DOORS[room]+Vector2(0,36)
	walk_target = -1
	shots.clear()
	_clear_geometry()
	paused = false
	camera_x = 0
	arena = false
	motion = Vector2.ZERO

func _note(message:String,duration:float) -> void:
	toast = message
	toast_time = duration

func get_snapshot() -> Dictionary:
	return {"phase":phase,"paused":paused,"feet":hall_feet if phase == "hall" else player.position,"velocity":player.velocity,"grounded":player.is_on_floor(),"room":room,"doors":DOORS.duplicate(),"cleared":cleared.duplicate(),"arena":arena,"hp":hp,"boss_hp":boss_hp,"respawns":respawns,"platforms":platforms.duplicate(),"shots":shots.duplicate(true),"boss_feet":boss_feet,"camera_x":camera_x,"pattern":pattern,"windup":windup,"sound":sound_on,"touch_controls":_touch_controls_visible(),"touch_mode":_touch_controls_mode()}

func _draw() -> void:
	if not is_node_ready(): return
	if phase == "room":
		Art.classroom(self,SIZE,room,camera_x,clock)
		for p in platforms:
			var rect := Rect2(p.position-Vector2(camera_x,0),p.size)
			if rect.end.x >= 0 and rect.position.x < 960:
				Art.platform(self,rect,room)
		if boss_hp > 0 and boss_feet.x-camera_x < 1020:
			Art.actor(self,boss_feet-Vector2(camera_x,0),room,signf(player.position.x-boss_feet.x),clock,false,true)
			if windup > 0:
				var pos := boss_feet-Vector2(camera_x,95)
				_chip(pos.x-84,pos.y-22,168,26,ATTACKS[room][pattern],14)
				if pattern == 1:
					for i in range(-1,2):
						var target := Vector2(attack_target-camera_x+i*(62+room*9),FLOOR_Y-3)
						draw_line(target-Vector2(13,0),target+Vector2(13,0),ACCENTS[room],3)
		if invincible <= 0 or fmod(clock,0.12)<0.075:
			Art.actor(self,player.position-Vector2(camera_x,0),room,facing,clock,absf(player.velocity.x)>20,false)
		for s in shots:
			Art.shot(self,s.pos-Vector2(camera_x,0),room,s.kind,clock)
	else:
		Art.hall(self,SIZE,DOORS,cleared,clock)
		Art.actor(self,hall_feet,0,facing,clock,motion.length()>0.05,false)
	_draw_hud()
	if _touch_controls_visible() and not paused and phase != "complete": _draw_controls()
	if paused or phase == "complete": _draw_menu()

func _label(pos:Vector2,message:String,font_size:int,color:Color=TEXT) -> void:
	draw_string(ThemeDB.fallback_font,pos,message,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _middle(pos:Vector2,message:String,font_size:int,color:Color=TEXT) -> void:
	draw_string(ThemeDB.fallback_font,pos-Vector2(160,0),message,HORIZONTAL_ALIGNMENT_CENTER,320,font_size,color)

func _chip(x:float,y:float,w:float,h:float,message:String,font_size:int) -> void:
	draw_rect(Rect2(x,y,w,h),Color(0.06,0.11,0.16,0.90))
	draw_rect(Rect2(x,y,w,h),Color(0.95,0.91,0.77,0.30),false,1)
	_middle(Vector2(x+w/2,y+h/2+font_size*0.34),message,font_size)

func _draw_hud() -> void:
	draw_rect(Rect2(18,16,280,56),INK)
	draw_rect(Rect2(18,16,5,56),ACCENTS[room] if phase == "room" else Color("#F7C667"))
	_label(Vector2(33,38),"AFTER CLASS",17,Color("#FFDC9D"))
	var detail: String = SUBJECTS[room].to_upper()+"   /   "+str(hp)+" HP" if phase == "room" else "SCHOOL CORRIDOR   /   "+str(cleared.count(true))+" OF 3 STAMPS"
	_label(Vector2(33,59),detail,14)
	if phase != "complete":
		draw_circle(Vector2(921,40),23,INK)
		draw_line(Vector2(916,32),Vector2(916,48),TEXT,3)
		draw_line(Vector2(926,32),Vector2(926,48),TEXT,3)
	if phase == "room" and arena and boss_hp > 0:
		_chip(350,18,260,32,TEACHERS[room],16)
		draw_rect(Rect2(350,50,260,6),INK)
		draw_rect(Rect2(350,50,260*clampf(float(boss_hp)/6,0,1),6),ACCENTS[room])
	if phase == "room" and toast_time > 0:
		_chip(330,79,300,32,toast,16)
	elif phase == "hall":
		var near := _nearest_door()
		var touch_help := "Tap ENTER" if _touch_controls_visible() else "Tap the door"
		var help: String = "Choose a classroom" if near < 0 else "Enter "+SUBJECTS[near]+"   ·   "+("A" if input_kind == "Gamepad" else (touch_help if input_kind == "Touch" else "Space"))
		_chip(340,424,280,32,help,16)
	if phase != "complete" and not paused:
		var hint := "Arrows / WASD   ·   Space jump   ·   X throw"
		if input_kind == "Gamepad": hint = "Stick / D-pad   ·   A jump   ·   X throw"
		elif input_kind == "Touch": hint = "Hold a direction and tap a second control" if _touch_controls_visible() else "Touch controls are off   ·   Open Pause to enable"
		_chip(293,495,374,27,hint,14)

func _draw_controls() -> void:
	for action in TOUCH_BUTTONS:
		if phase == "room" and action in ["up","down"]: continue
		if phase == "hall" and action == "throw": continue
		var p:Vector2 = TOUCH_BUTTONS[action]
		var primary:bool = action in ["jump","throw"]
		var radius := 37 if primary else 28
		var active:bool = held.get(action,false)
		draw_circle(p,radius,Color(0.08,0.14,0.20,0.87) if not active else Color("#406b6f"))
		draw_arc(p,radius,0,TAU,40,Color("#ffd187") if primary else Color("#94b5b3"),2,true)
		if primary:
			var caption := ("ENTER" if phase == "hall" else "JUMP") if action == "jump" else "THROW"
			_middle(p+Vector2(0,5),caption,15)
		else:
			var vectors := {"left":Vector2.LEFT,"right":Vector2.RIGHT,"up":Vector2.UP,"down":Vector2.DOWN}
			var v:Vector2 = vectors[action]
			draw_colored_polygon(PackedVector2Array([p+v*9,p-v*5+v.orthogonal()*7,p-v*5-v.orthogonal()*7]),TEXT)

func _draw_menu() -> void:
	draw_rect(Rect2(Vector2.ZERO,SIZE),Color(0.04,0.07,0.12,0.76))
	draw_rect(Rect2(290,142,380,350 if paused and phase == "room" else 292),INK)
	draw_rect(Rect2(290,142,380,4),Color("#FFD486"))
	if phase == "complete":
		_middle(Vector2(480,226),"TERM COMPLETE",34)
		_middle(Vector2(480,270),"All three classroom stamps earned.",18)
		_chip(363,318,234,44,"Return to corridor",18)
	else:
		_middle(Vector2(480,201),"RECESS",33)
		_middle(Vector2(480,240),"Your game is paused.",17)
		_chip(360,270,240,44,"Resume   ·   Space / A",17)
		var touch_mode := _touch_controls_mode()
		var touch_label := "Touch: Auto (tap to show)" if touch_mode == "Auto" else "Touch controls: " + touch_mode
		_chip(MENU_TOUCH_BUTTON.position.x,MENU_TOUCH_BUTTON.position.y,MENU_TOUCH_BUTTON.size.x,MENU_TOUCH_BUTTON.size.y,touch_label,17)
		_chip(MENU_SOUND_BUTTON.position.x,MENU_SOUND_BUTTON.position.y,MENU_SOUND_BUTTON.size.x,MENU_SOUND_BUTTON.size.y,"Sound "+("on" if sound_on else "off")+"   ·   M / Y",17)
		if phase == "room":
			_chip(MENU_CORRIDOR_BUTTON.position.x,MENU_CORRIDOR_BUTTON.position.y,MENU_CORRIDOR_BUTTON.size.x,MENU_CORRIDOR_BUTTON.size.y,"Corridor   ·   X",17)
