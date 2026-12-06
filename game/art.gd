extends RefCounted

# Screen-space painting for a 960×540 canvas. All gameplay collision remains in the game script.
# Each character sheet contains three frames looking right, feet centered at its bottom.
static var textures: Dictionary = {}
const ROOM_IMAGES = ["math", "music", "literature"]
const TEACHERS = ["math_teacher", "music_teacher", "literature_teacher"]
const ACCENTS = [Color("#8fd3ad"), Color("#ffc783"), Color("#d8b8e4")]
const DARK = Color("#283c42")
const PALE = Color("#fff0cc")

static func texture(key: String) -> Texture2D:
	if textures.has(key):
		return textures[key]
	var path := "res://art/%s.png" % key
	var result: Texture2D
	# Raw art works in a clean source checkout and the hosted source-only pack.
	# Editor exports replace the PNGs with imported textures.
	if FileAccess.file_exists(path):
		var raw := Image.new()
		if raw.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			result = ImageTexture.create_from_image(raw)
	elif ResourceLoader.exists(path):
		result = ResourceLoader.load(path) as Texture2D
	if result:
		textures[key] = result
	return result

static func hall(n: CanvasItem, size: Vector2, doors: Array, cleared: Array, t: float) -> void:
	var bg := texture("hall")
	if bg:
		n.draw_texture_rect(bg, Rect2(Vector2.ZERO, size), false)
	for i in range(mini(doors.size(), cleared.size())):
		if cleared[i]:
			var pos: Vector2 = doors[i] + Vector2(51,-64)
			n.draw_circle(pos, 7.0, DARK)
			n.draw_line(pos+Vector2(-4,0),pos+Vector2(-1,3),ACCENTS[i],2)
			n.draw_line(pos+Vector2(-1,3),pos+Vector2(4,-4),ACCENTS[i],2)
	# Drifting motes near the sill gently mark a live scene.
	for i in range(10):
		var pt := Vector2(137.0+i*65+sin(t*0.35+i)*6,150.0+i*15+cos(t*0.42+i)*9)
		n.draw_rect(Rect2(pt,Vector2(2,2)),Color(1,0.95,0.74,0.5))

static func classroom(n: CanvasItem, size: Vector2, course: int, camera_x: float, _t: float) -> void:
	var bg := texture(ROOM_IMAGES[course])
	if bg:
		var offset := fposmod(camera_x*0.24,size.x)
		n.draw_texture_rect(bg,Rect2(Vector2(-offset,0),size), false)
		if offset > 0.0:
			n.draw_texture_rect(bg,Rect2(Vector2(size.x-offset,0),size),false)

static func platform(n: CanvasItem, rect: Rect2, course: int) -> void:
	var tint: Color = ACCENTS[course]
	n.draw_rect(rect,DARK)
	if rect.size.y > 45:
		# A solid floor with a bright collision edge and quiet tile face.
		n.draw_rect(Rect2(rect.position+Vector2(0,6), Vector2(rect.size.x,rect.size.y-6)),Color("#566563"))
		for j in range(2, int(rect.size.y), 22):
			n.draw_rect(Rect2(rect.position+Vector2(0,j),Vector2(rect.size.x,1)), Color("#4b595c"))
		for k in range(0,int(rect.size.x),50):
			n.draw_rect(Rect2(rect.position+Vector2(k,5),Vector2(2,rect.size.y-5)), Color("#505d5e"))
	else:
		var wood := Color("#98745b")
		n.draw_rect(Rect2(rect.position+Vector2(2,4), Vector2(maxf(2,rect.size.x-4),maxf(2,rect.size.y-7))),wood)
		for k in range(6,int(rect.size.x)-4,22):
			n.draw_rect(Rect2(rect.position+Vector2(k,8),Vector2(5,2)),Color("#644e48"))
	n.draw_rect(Rect2(rect.position, Vector2(rect.size.x,4)),tint)
	n.draw_rect(Rect2(rect.position+Vector2(0,4),Vector2(rect.size.x,2)),Color("#4c5654"))

static func actor(n: CanvasItem, feet: Vector2, course: int, facing: float, time: float, moving: bool, is_teacher: bool) -> void:
	var img := texture(TEACHERS[clampi(course,0,2)] if is_teacher else "student")
	if img == null:
		return
	var frame := 1 + (int(time*8)%2) if moving else 0
	var height := 72.0 if is_teacher else 46.0
	var width := height*0.8
	var bob := -1.0 if moving and frame == 1 else 0.0
	n.draw_set_transform(feet.round(),0.0,Vector2(-1.0 if facing < 0 else 1.0,1.0))
	var frame_width := img.get_width() / 3.0
	n.draw_texture_rect_region(img, Rect2(-width*0.5,-height+bob,width,height), Rect2(frame*frame_width,0,frame_width,img.get_height()))
	n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func shot(n: CanvasItem, pos: Vector2, course: int, kind: int, t: float) -> void:
	if kind == 3:
		var tip := pos+Vector2(10,-2)
		var upper := pos+Vector2(-9,-7)
		var base := pos+Vector2(-5,5)
		n.draw_colored_polygon(PackedVector2Array([tip,upper,base,pos+Vector2(-1,3)]), PALE)
		n.draw_line(base,tip,Color("#81978f"),2)
		return
	var shade: Color = ACCENTS[clampi(course,0,2)]
	if course == 0:
		# Operators have distinct silhouettes: plus, equals, multiplication.
		n.draw_circle(pos,10,DARK)
		if kind == 1:
			n.draw_line(pos+Vector2(-6,-3),pos+Vector2(6,-3),shade,3)
			n.draw_line(pos+Vector2(-6,3),pos+Vector2(6,3),shade,3)
		else:
			var a := Vector2.RIGHT.rotated(t*2.7 if kind==2 else 0)
			n.draw_line(pos-a*7,pos+a*7,shade,3)
			n.draw_line(pos-a.orthogonal()*7,pos+a.orthogonal()*7,shade,3)
	elif course == 1:
		if kind == 2:
			# Bass pulses travel along the floor; nested rings make their direction readable.
			n.draw_circle(pos,9,DARK)
			n.draw_arc(pos,7,0,TAU,16,shade,2)
			n.draw_circle(pos,3,shade)
		else:
			n.draw_circle(pos+Vector2(-2,3),5,DARK)
			n.draw_circle(pos+Vector2(-2,3),4,shade)
			n.draw_line(pos+Vector2(1,3),pos+Vector2(1,-10),DARK,5)
			n.draw_line(pos+Vector2(1,3),pos+Vector2(1,-10),shade,3)
			n.draw_line(pos+Vector2(1,-10),pos+Vector2(7,-7),shade,3)
			if kind == 1:
				n.draw_line(pos+Vector2(7,-7),pos+Vector2(7,6),shade,2)
				n.draw_circle(pos+Vector2(5,6),3,shade)
	else:
		n.draw_set_transform(pos,t*2.1,Vector2.ONE)
		match kind:
			0:
				n.draw_rect(Rect2(-8,-8,16,16),DARK)
				n.draw_rect(Rect2(-6,-7,12,12),Color("#af7896"))
				n.draw_rect(Rect2(-5,5,12,2),PALE)
				n.draw_rect(Rect2(-5,-6,2,10),shade)
			1:
				n.draw_rect(Rect2(-7,-8,14,16),DARK)
				n.draw_rect(Rect2(-6,-7,12,14),PALE)
				for row in range(3):
					n.draw_line(Vector2(-4,-3+row*3),Vector2(3,-3+row*3),Color("#846e78"),1)
			2:
				n.draw_rect(Rect2(-7,-5,14,10),PALE)
				for end_x in [-7,7]:
					n.draw_circle(Vector2(end_x,0),6,DARK)
					n.draw_circle(Vector2(end_x,0),4,shade)
					n.draw_circle(Vector2(end_x,0),2,DARK)
		n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
