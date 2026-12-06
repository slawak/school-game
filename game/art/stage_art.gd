extends RefCounted
## Pixel-art scenery and platform paint. The same layout drives drawing and collisions.

const ClassroomData = preload("res://data/classroom_data.gd")
const HALL: Texture2D = preload("res://art/hall.png")
const DARK := Color("#283c42")


static func hall(n: CanvasItem, size: Vector2, rooms: Array[ClassroomData], cleared: Array[bool], t: float) -> void:
	n.draw_texture_rect(HALL, Rect2(Vector2.ZERO, size), false)
	for i in range(rooms.size()):
		if cleared[i]:
			var pos: Vector2 = rooms[i].door + Vector2(51,-64)
			n.draw_circle(pos, 7.0, DARK)
			n.draw_line(pos+Vector2(-4,0),pos+Vector2(-1,3),rooms[i].accent,2)
			n.draw_line(pos+Vector2(-1,3),pos+Vector2(4,-4),rooms[i].accent,2)
	# Drifting motes near the sill gently mark a live scene.
	for i in range(10):
		var pt := Vector2(137.0+i*65+sin(t*0.35+i)*6,150.0+i*15+cos(t*0.42+i)*9)
		n.draw_rect(Rect2(pt,Vector2(2,2)),Color(1,0.95,0.74,0.5))

static func classroom(n: CanvasItem, size: Vector2, background: Texture2D, camera_x: float) -> void:
	if background:
		var offset := fposmod(camera_x*0.24,size.x)
		n.draw_texture_rect(background,Rect2(Vector2(-offset,0),size), false)
		if offset > 0.0:
			n.draw_texture_rect(background,Rect2(Vector2(size.x-offset,0),size),false)

static func platform(n: CanvasItem, rect: Rect2, tint: Color) -> void:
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
