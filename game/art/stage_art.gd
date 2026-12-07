extends RefCounted
## Pixel-art scenery and platform paint. The same layout drives drawing and collisions.

const ClassroomData = preload("res://data/classroom_data.gd")
const HALL: Texture2D = preload("res://art/hall.png")
const DARK := Color("#283c42")


const FLOOR_LIGHT := [
	Color.WHITE, Color("#f0ffeb"), Color("#fff4d9"), Color("#fbecfa"), Color("#d0d9c6"), Color("#cdd0ff"),
]


static func hall(n: CanvasItem, size: Vector2, rooms: Array[ClassroomData], cleared: Array[bool],
		t: float, unlocked: Array[bool] = [], floor_index: int = 0) -> void:
	n.draw_texture_rect(HALL, Rect2(Vector2.ZERO, size), false, FLOOR_LIGHT[clampi(floor_index, 0, 5)])
	for i in rooms.size():
		var open := unlocked.is_empty() or unlocked[i]
		_door(n, rooms[i], open, cleared[i])
	for i in 10:
		var pt := Vector2(137.0+i*65+sin(t*0.35+i)*6,150.0+i*15+cos(t*0.42+i)*9)
		n.draw_rect(Rect2(pt,Vector2(2,2)),Color(1,0.95,0.74,0.5))


static func _door(n: CanvasItem, room: ClassroomData, open: bool, won: bool) -> void:
	# Slope the vertical wall plane to meet the tile floor at the room's configured feet.
	var wall := Transform2D(Vector2(1,0.247), Vector2.DOWN, room.door)
	n.draw_set_transform_matrix(wall)
	var paint := room.accent.darkened(0.37) if open else Color("#677170")
	n.draw_rect(Rect2(-30,-112,63,113), DARK)
	n.draw_rect(Rect2(-28,-110,59,109), Color("#e6cca2"))
	n.draw_rect(Rect2(-24,-106,51,106), DARK)
	n.draw_rect(Rect2(-21,-103,45,103), paint)
	n.draw_rect(Rect2(-15,-94,32,38), DARK)
	n.draw_rect(Rect2(-12,-91,26,32), Color("#c8d1b3") if open else Color("#88918e"))
	n.draw_rect(Rect2(-10,-88,5,25), Color("#f4dfac") if open else Color("#a6aaa1"))
	n.draw_rect(Rect2(-15,-40,32,31), paint.darkened(0.23))
	n.draw_rect(Rect2(-13,-38,28,27), paint)
	n.draw_rect(Rect2(15,-51,6,9), Color("#f1cb85"))
	var label := room.subject.to_upper()
	var font := ThemeDB.fallback_font
	var width := maxf(76, font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+14)
	n.draw_rect(Rect2(-width/2,-137,width,22), Color("#f1dcb7"))
	n.draw_rect(Rect2(-width/2+2,-135,width-4,18), DARK)
	n.draw_string(font, Vector2(-width/2+3,-121),label,HORIZONTAL_ALIGNMENT_CENTER,width-6,12, Color("#fff1ce"))
	if won:
		n.draw_circle(Vector2(0,-73),11,DARK)
		n.draw_polyline(PackedVector2Array([Vector2(-6,-73),Vector2(-2,-69),Vector2(7,-78)]),Color("#c1efa5"),3)
	elif not open:
		n.draw_arc(Vector2(0,-76),6,PI,TAU,12,DARK,3)
		n.draw_rect(Rect2(-8,-76,16,12),DARK)
		n.draw_rect(Rect2(-1,-72,3,5),Color("#ffcf85"))
	n.draw_set_transform_matrix(Transform2D.IDENTITY)


static func classroom(n: CanvasItem, size: Vector2, background: Texture2D, camera_x: float) -> void:
	if background:
		var offset := fposmod(camera_x*0.24,size.x)
		n.draw_texture_rect(background,Rect2(Vector2(-offset,0),size), false)
		if offset > 0.0:
			n.draw_texture_rect(background,Rect2(Vector2(size.x-offset,0),size),false)

static func platform(n: CanvasItem, rect: Rect2, tint: Color, theme: int, index: int, arena_threshold: bool) -> void:
	if index == 0:
		_floor(n, rect, tint)
		return
	if arena_threshold:
		# This flush threshold marks where the arena starts.
		for i in 5:
			n.draw_rect(Rect2(rect.position+Vector2(i*9,0),Vector2(5,5)),tint)
		return
	var surface := Rect2(rect.position, Vector2(rect.size.x,8))
	n.draw_set_transform(rect.position, 0, Vector2.ONE)
	var w := rect.size.x
	var h := rect.size.y
	var shadow := Color("#3d4c50")
	var wood := Color("#b48b64")
	match theme:
		ClassroomData.ProjectileStyle.TEAM_SPORTS, ClassroomData.ProjectileStyle.ATHLETICS:
			# Padded vaulting box.
			n.draw_rect(Rect2(2,5,w-4,h-5),shadow)
			for y in range(9, int(h)-2, 12):
				n.draw_rect(Rect2(5,y,w-10,9),wood)
				n.draw_rect(Rect2(w/2-9,y+3,18,3),shadow)
		ClassroomData.ProjectileStyle.LITERATURE, ClassroomData.ProjectileStyle.GERMAN, ClassroomData.ProjectileStyle.SECRETARY:
			# A low shelf of books / archived registers.
			n.draw_rect(Rect2(2,6,w-4,h-6),shadow)
			var books := [Color("#8caa93"),Color("#c5a17e"),Color("#b28a8e"),Color("#d3bc8c")]
			for x in range(8, int(w)-10, 10):
				var top := 14 + (x*7)%11
				n.draw_rect(Rect2(x,top,8,h-top-5),books[(x/10)%4])
				n.draw_rect(Rect2(x,top+3,8,2),Color("#e3ca9e"))
		ClassroomData.ProjectileStyle.ALIEN:
			n.draw_colored_polygon(PackedVector2Array([Vector2(0,7),Vector2(w,7),Vector2(w-10,h),Vector2(8,h)]),Color("#343853"))
			for x in range(10,int(w)-10,23):
				n.draw_line(Vector2(x,10),Vector2(x+8,h-7),tint.darkened(0.24),2)
		_:
			# A row of chairs, then a pair of taller school desks. Backrests sit
			# behind the player; the highlighted seat/tabletop is the collision edge.
			if index == 1:
				for x in range(5, int(w)-22, 38):
					n.draw_rect(Rect2(x+2, -15, 3, 18), shadow)
					n.draw_rect(Rect2(x+24, -15, 3, 18), shadow)
					n.draw_rect(Rect2(x, -18, 30, 8), wood.darkened(0.13))
					n.draw_rect(Rect2(x+2, -17, 26, 2), wood.lightened(0.12))
					n.draw_rect(Rect2(x+23, 8, 4, h-8), shadow)
			for x: float in [5.0, w-12.0]:
				n.draw_rect(Rect2(x,7,7,h-7),shadow)
				n.draw_rect(Rect2(x+1,9,3,h-10),wood)
			if index == 2:
				n.draw_rect(Rect2(7,h-16,w-14,6),wood.darkened(0.2))
	n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	n.draw_rect(surface, DARK)
	n.draw_rect(Rect2(rect.position+Vector2(1,1),Vector2(w-2,4)), tint)


static func _floor(n: CanvasItem, rect: Rect2, tint: Color) -> void:
	n.draw_rect(rect,Color("#53645f"))
	n.draw_rect(Rect2(rect.position,Vector2(rect.size.x,5)),tint)
	for y in range(8,int(rect.size.y),24):
		n.draw_rect(Rect2(rect.position+Vector2(0,y),Vector2(rect.size.x,2)),Color("#485653"))
		for x in range((y%48)*4,int(rect.size.x)-4,108):
			n.draw_rect(Rect2(rect.position+Vector2(x,y),Vector2(2,24)),Color("#485653"))
