## UI helpers and palette. Text is Oxanium (D-116), medium weight. Sizes are in
## the 1920x1080 base canvas, still in multiples of 12 as the layouts were
## drawn for (the pixel font before it needed whole pixels).
extends RefCounted

const FONT = preload("res://assets/fonts/ui_font.tres")

const CYAN := Color("3ef0ff")
const MAGENTA := Color("ff3eb4")
const YELLOW := Color("ffd23e")
const RED := Color("ff4f5e")
const WHITE := Color("ffffff")
const GREY := Color(0.55, 0.55, 0.62)
const DARK := Color(0.03, 0.02, 0.07)


static func pixel_size(size: int) -> int:
	return maxi(18, roundi(size / 12.0) * 12)   # 12 was readable in the pixel font; Oxanium needs 18 (D-116)


static func label(text: String, size: int, color: Color = WHITE,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, shadow: Color = DARK) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	var ps := pixel_size(size)
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", ps)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", shadow)
	l.add_theme_constant_override("shadow_offset_x", ps / 12)
	l.add_theme_constant_override("shadow_offset_y", ps / 12)
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l


static func set_color(l: Label, color: Color) -> void:
	l.add_theme_color_override("font_color", color)


static func rect(color: Color, at: Vector2, size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = at
	r.size = size
	return r
