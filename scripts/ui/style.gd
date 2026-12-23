class_name Style
extends RefCounted
## Färger, typsnitt och klistermärkesform som alla menyer delar

const PAPER := Color("f3ecd9")
const INK := Color("1d1b1c")
const RED := Color("c4482a")
const GOLD := Color("d9a62c")
const TEAL := Color("2f7a76")
const PURPLE := Color("5d4585")
static var _fat: SystemFont
static var _pen: SystemFont


static func free_shared() -> void:
	_fat = null; _pen = null


static func fat() -> Font:
	if _fat == null:
		_fat = SystemFont.new()
		_fat.font_names = PackedStringArray(["Impact", "Haettenschweiler", "Arial Black"])
		_fat.multichannel_signed_distance_field = false
	return _fat


static func pen() -> Font:
	if _pen == null:
		_pen = SystemFont.new()
		_pen.font_names = PackedStringArray(["Segoe Print", "Comic Sans MS"])
		_pen.font_weight = 700
	return _pen


static func box(bg: Color, border := Color.TRANSPARENT, bw := 0, radius := 14, pad := 16.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(bw); s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 1.0
	return s


static func sticker_box(bg: Color, radius := 18, pad := 14.0) -> StyleBoxFlat:
	var s := box(bg, Color("fbf8ee"), 6, radius, pad)
	s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 5; s.shadow_offset = Vector2(3, 5)
	return s


## Penseldraget bakom den valda raden
static func brush() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/textures/menu/brush.png")
	s.texture_margin_left = 60; s.texture_margin_right = 110; s.texture_margin_top = 14; s.texture_margin_bottom = 30
	s.expand_margin_left = 34; s.expand_margin_right = 46; s.expand_margin_top = 2; s.expand_margin_bottom = 4
	s.set_content_margin_all(7)
	return s


static func label(t: String, size: int, col := INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font if font else fat())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


static func on(bg: Color) -> Color:
	return INK if bg.get_luminance() > 0.28 else PAPER
