extends RefCounted
## Shared typography and chips for the HUD and menus.

const TEXT := Color("#fff1d2")
const INK := Color("#182432")


static func label(canvas: CanvasItem, pos: Vector2, message: String, font_size: int, color: Color = TEXT) -> void:
	canvas.draw_string(ThemeDB.fallback_font, pos, message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func middle(canvas: CanvasItem, pos: Vector2, message: String, font_size: int, color: Color = TEXT) -> void:
	canvas.draw_string(ThemeDB.fallback_font, pos - Vector2(160, 0), message, HORIZONTAL_ALIGNMENT_CENTER, 320, font_size, color)


static func chip(canvas: CanvasItem, rect: Rect2, message: String, font_size: int) -> void:
	canvas.draw_rect(rect, Color(0.06, 0.11, 0.16, 0.90))
	canvas.draw_rect(rect, Color(0.95, 0.91, 0.77, 0.30), false, 1)
	middle(canvas, rect.get_center() + Vector2(0, font_size * 0.34), message, font_size)
