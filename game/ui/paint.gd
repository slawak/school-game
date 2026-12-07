extends RefCounted
## Shared typography and chips for the HUD and menus.

const TEXT := Color("#fff1d2")
const INK := Color("#182432")


static func label(canvas: CanvasItem, pos: Vector2, message: String, font_size: int, color: Color = TEXT) -> void:
	canvas.draw_string(ThemeDB.fallback_font, pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func middle(canvas: CanvasItem, pos: Vector2, message: String, font_size: int, color: Color = TEXT) -> void:
	var width := ThemeDB.fallback_font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	canvas.draw_string(ThemeDB.fallback_font, pos - Vector2(roundf(width * 0.5), 0), message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func chip(canvas: CanvasItem, rect: Rect2, message: String, font_size: int) -> void:
	canvas.draw_rect(rect, Color(0.06, 0.11, 0.16, 0.90))
	canvas.draw_rect(rect, Color(0.95, 0.91, 0.77, 0.30), false, 1)
	middle(canvas, rect.get_center() + Vector2(0, font_size * 0.34), message, font_size)


static func menu_button(canvas: CanvasItem, pos: Vector2, radius: float, stats: bool) -> void:
	var caption := "Stats" if stats else "Start"
	canvas.draw_circle(pos, radius, INK)
	canvas.draw_arc(pos, radius - 1, 0, TAU, 48, Color("#94b5b3"), 2, true)
	var icon := pos - Vector2(0, radius * 0.19)
	var size := radius * 0.35
	if stats:
		for i in range(-1, 2):
			var line := icon + Vector2(0, i * size * 0.55)
			canvas.draw_line(line - Vector2(size, 0), line + Vector2(size, 0), TEXT, maxf(2, radius * 0.07), true)
	else:
		canvas.draw_colored_polygon(PackedVector2Array([
			icon + Vector2(size, 0), icon + Vector2(-size * 0.65, -size), icon + Vector2(-size * 0.65, size)
		]), TEXT)
	middle(canvas, pos + Vector2(0, radius * 0.63), caption, roundi(radius * 0.38))
