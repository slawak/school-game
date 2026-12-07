extends RefCounted
## Paints projectile silhouettes without owning any combat state.

const ClassroomData = preload("res://data/classroom_data.gd")
const Projectile = preload("res://classroom/projectile.gd")
const DARK := Color("#283c42")
const PALE := Color("#fff0cc")
const LETTERS := ["A", "Ö", "Z"]


static func shot(n: CanvasItem, pos: Vector2, data: ClassroomData, projectile: Projectile, t: float) -> void:
	# A returning item uses its own subject's throwing sprite on both legs.
	var kind := Projectile.Kind.VOLLEY if projectile.kind == Projectile.Kind.RETURNING else projectile.kind
	if kind == Projectile.Kind.PENCIL:
		n.draw_set_transform(pos, 0, Vector2(signf(projectile.velocity.x), 1))
		_pencil(n)
		n.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		return
	var shade := data.accent
	if data.theme == ClassroomData.ProjectileStyle.MATH:
		# Operators have distinct silhouettes: plus, equals, multiplication.
		n.draw_circle(pos,10,DARK)
		if kind == Projectile.Kind.FALL:
			n.draw_line(pos+Vector2(-6,-3),pos+Vector2(6,-3),shade,3)
			n.draw_line(pos+Vector2(-6,3),pos+Vector2(6,3),shade,3)
		else:
			var a := Vector2.RIGHT.rotated(t*2.7 if kind == Projectile.Kind.GROUND else 0)
			n.draw_line(pos-a*7,pos+a*7,shade,3)
			n.draw_line(pos-a.orthogonal()*7,pos+a.orthogonal()*7,shade,3)
	elif data.theme == ClassroomData.ProjectileStyle.MUSIC:
		if kind == Projectile.Kind.GROUND:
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
			if kind == Projectile.Kind.FALL:
				n.draw_line(pos+Vector2(7,-7),pos+Vector2(7,6),shade,2)
				n.draw_circle(pos+Vector2(5,6),3,shade)
	elif data.theme == ClassroomData.ProjectileStyle.LITERATURE:
		n.draw_set_transform(pos,t*2.1,Vector2.ONE)
		match kind:
			Projectile.Kind.VOLLEY:
				n.draw_rect(Rect2(-8,-8,16,16),DARK)
				n.draw_rect(Rect2(-6,-7,12,12),Color("#af7896"))
				n.draw_rect(Rect2(-5,5,12,2),PALE)
				n.draw_rect(Rect2(-5,-6,2,10),shade)
			Projectile.Kind.FALL:
				n.draw_rect(Rect2(-7,-8,14,16),DARK)
				n.draw_rect(Rect2(-6,-7,12,14),PALE)
				for row in range(3):
					n.draw_line(Vector2(-4,-3+row*3),Vector2(3,-3+row*3),Color("#846e78"),1)
			Projectile.Kind.GROUND:
				n.draw_rect(Rect2(-7,-5,14,10),PALE)
				for end_x: int in [-7,7]:
					n.draw_circle(Vector2(end_x,0),6,DARK)
					n.draw_circle(Vector2(end_x,0),4,shade)
					n.draw_circle(Vector2(end_x,0),2,DARK)
		n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	else:
		var turn := t * 5.0 if kind == Projectile.Kind.GROUND else sin(t * 5.0) * 0.30
		match data.theme:
			ClassroomData.ProjectileStyle.SCIENCE:
				n.draw_set_transform(pos,turn - 0.25,Vector2.ONE)
				_bone(n)
			ClassroomData.ProjectileStyle.FRENCH:
				n.draw_set_transform(pos,sin(turn) * 0.30,Vector2.ONE)
				_tower(n, shade)
			ClassroomData.ProjectileStyle.GERMAN:
				n.draw_set_transform(pos,turn,Vector2.ONE)
				_letter(n, LETTERS[kind], shade)
			_:
				n.draw_set_transform(pos,turn,Vector2.ONE)
				_facility(n, data.theme, kind, shade)
		n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)


static func _pencil(n: CanvasItem) -> void:
	n.draw_colored_polygon(PackedVector2Array([
		Vector2(-13, -4), Vector2(6, -4), Vector2(14, 0), Vector2(6, 4), Vector2(-13, 4),
	]), DARK)
	n.draw_rect(Rect2(-12, -3, 5, 6), Color("#e88c9d"))
	n.draw_rect(Rect2(-7, -3, 3, 6), Color("#cdd9de"))
	n.draw_rect(Rect2(-4, -3, 10, 6), Color("#f4b545"))
	n.draw_rect(Rect2(-4, -3, 10, 2), Color("#ffde84"))
	n.draw_colored_polygon(PackedVector2Array([
		Vector2(6, -3), Vector2(12, 0), Vector2(6, 3),
	]), PALE)
	n.draw_colored_polygon(PackedVector2Array([
		Vector2(10, -1), Vector2(13, 0), Vector2(10, 1),
	]), DARK)


static func _bone(n: CanvasItem) -> void:
	for color: Color in [DARK, PALE]:
		var rim := 1.5 if color == DARK else 0.0
		n.draw_line(Vector2(-7,0),Vector2(7,0),color,4 + rim * 2)
		for x: int in [-7,7]:
			for y: int in [-2,2]:
				n.draw_circle(Vector2(x,y),2.7 + rim,color)


static func _tower(n: CanvasItem, tint: Color) -> void:
	# Flared legs leave the arch open, even at projectile size.
	var frame := PackedVector2Array([Vector2(-8,8),Vector2(-4,1),Vector2(-1,-6),Vector2(0,-10),Vector2(1,-6),Vector2(4,1),Vector2(8,8)])
	for color: Color in [DARK, tint]:
		var width := 4.0 if color == DARK else 2.0
		n.draw_polyline(frame,color,width)
		n.draw_line(Vector2(-4,1),Vector2(4,1),color,width)
		n.draw_line(Vector2(-2,-4),Vector2(2,-4),color,width)
		n.draw_line(Vector2(-10,8),Vector2(-5,8),color,width)
		n.draw_line(Vector2(5,8),Vector2(10,8),color,width)


static func _letter(n: CanvasItem, glyph: String, tint: Color) -> void:
	const SIZE := 19
	var font := ThemeDB.fallback_font
	var origin := Vector2(-font.get_string_size(glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE).x / 2.0,7)
	n.draw_string_outline(font,origin,glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE,4,DARK)
	n.draw_string(font,origin,glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE,tint)

# Scalable silhouettes for the specialist rooms. All stay inside roughly ten world pixels.
static func _facility(n: CanvasItem, theme: int, kind: int, tint: Color) -> void:
	match theme:
		ClassroomData.ProjectileStyle.AUDITORIUM:
			if kind == Projectile.Kind.FALL:
				_card(n,tint)
			else:
				n.draw_colored_polygon(PackedVector2Array([Vector2(-10,6),Vector2(-5,-7),Vector2(7,-7),Vector2(10,6)]),DARK)
				n.draw_rect(Rect2(-5,-5,10,7),tint)
				n.draw_circle(Vector2(0,5),4,PALE)
		ClassroomData.ProjectileStyle.TEAM_SPORTS, ClassroomData.ProjectileStyle.CANTEEN:
			if theme == ClassroomData.ProjectileStyle.CANTEEN and kind == Projectile.Kind.FALL:
				n.draw_rect(Rect2(-8,-8,16,16),Color("#8c5944"))
				n.draw_rect(Rect2(-6,-6,12,12),PALE)
			else:
				n.draw_circle(Vector2.ZERO,9,DARK)
				n.draw_circle(Vector2.ZERO,7,tint)
				n.draw_arc(Vector2(-4,0),6,-1.25,1.25,12,Color("#5d6650"),2)
				n.draw_line(Vector2(-7,-3),Vector2(7,3), Color("#5d6650"),2)
		ClassroomData.ProjectileStyle.ATHLETICS:
			n.draw_line(Vector2(-8,7),Vector2(8,-7),DARK,8)
			n.draw_line(Vector2(-7,6),Vector2(7,-6),tint,5)
			n.draw_line(Vector2(3,-1),Vector2(7,-5),PALE,5)
		ClassroomData.ProjectileStyle.SECRETARY, ClassroomData.ProjectileStyle.HEADMASTER:
			if kind == Projectile.Kind.GROUND:
				n.draw_circle(Vector2.ZERO,9,DARK)
				n.draw_arc(Vector2.ZERO,6,0,TAU,16,tint,4)
			else:
				_card(n,tint)
		ClassroomData.ProjectileStyle.INFIRMARY:
			n.draw_rect(Rect2(-10,-6,20,12),DARK)
			n.draw_rect(Rect2(-8,-4,16,8),PALE)
			n.draw_rect(Rect2(-2,-4,4,8),tint.darkened(0.35))
			n.draw_rect(Rect2(-4,-2,8,4),tint.darkened(0.35))
		ClassroomData.ProjectileStyle.JANITOR:
			n.draw_line(Vector2(-6,4),Vector2(7,-3),DARK,5)
			n.draw_line(Vector2(-6,4),Vector2(7,-3),tint,3)
			n.draw_circle(Vector2(6,-3),5,DARK)
			n.draw_arc(Vector2(6,-3),4,0,TAU,12,tint,2)
			n.draw_line(Vector2(-5,3),Vector2(-3,7),tint,3)
		ClassroomData.ProjectileStyle.ALIEN:
			var crystal := PackedVector2Array([Vector2(0,-12),Vector2(8,0),Vector2(0,10),Vector2(-8,0)])
			n.draw_colored_polygon(crystal,Color("#554283"))
			n.draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(5,-1),Vector2(0,7),Vector2(-4,0)]),tint)
			n.draw_line(Vector2.ZERO,Vector2(0,-7),Color.WHITE,2)


static func _card(n: CanvasItem, tint: Color) -> void:
	n.draw_rect(Rect2(-8,-9,16,18),DARK)
	n.draw_rect(Rect2(-6,-7,12,14),PALE)
	n.draw_line(Vector2(-4,-3),Vector2(4,-3),tint.darkened(0.3),2)
	n.draw_line(Vector2(-4,1),Vector2(2,1),tint.darkened(0.3),2)
