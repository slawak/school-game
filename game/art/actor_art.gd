extends RefCounted
## Renders three-frame sprite sheets using the character's feet as the origin.

const STUDENT: Texture2D = preload("res://art/student.png")


static func actor(n: CanvasItem, feet: Vector2, facing: float, time: float, moving: bool = false, teacher: Texture2D = null, height_scale := 1.0) -> void:
	var img := teacher if teacher != null else STUDENT
	if img == null:
		return
	var frame := 1 + (int(time*8)%2) if moving else 0
	var height := 72.0 if teacher != null else 46.0
	var width := height*0.8
	var bob := -1.0 if moving and frame == 1 else 0.0
	n.draw_set_transform(feet.round(),0.0,Vector2(-1.0 if facing < 0 else 1.0,height_scale))
	var frame_width := img.get_width() / 3.0
	n.draw_texture_rect_region(img, Rect2(-width*0.5,-height+bob,width,height), Rect2(frame*frame_width,0,frame_width,img.get_height()))
	n.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
