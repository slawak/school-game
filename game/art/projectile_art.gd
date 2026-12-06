extends RefCounted
## Paints projectile silhouettes without owning any combat state.

const ClassroomData = preload("res://data/classroom_data.gd")
const Projectile = preload("res://classroom/projectile.gd")
const DARK := Color("#283c42")
const PALE := Color("#fff0cc")


static func shot(n: CanvasItem, pos: Vector2, data: ClassroomData, kind: Projectile.Kind, t: float) -> void:
	if kind == Projectile.Kind.PLANE:
		var tip := pos+Vector2(10,-2)
		var upper := pos+Vector2(-9,-7)
		var base := pos+Vector2(-5,5)
		n.draw_colored_polygon(PackedVector2Array([tip,upper,base,pos+Vector2(-1,3)]), PALE)
		n.draw_line(base,tip,Color("#81978f"),2)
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
	else:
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
