class_name KeyHint
extends Control
## Knapp och vad den gör, nere i menyn. Namnet kommer från Pad, eller från tangentbordet om det var det senaste som rördes.

static var keys := false ## senaste knappen var på tangentbordet
var _pad := ""
var _key := ""
var _what := ""
var _col: Color
var _cb: Callable
var _seen := ""


func _init(pad_name: String, key_name: String, what: String, col: Color, cb := Callable()) -> void:
	_pad = pad_name; _key = key_name; _what = what; _col = col; _cb = cb
	mouse_filter = MOUSE_FILTER_STOP if cb.is_valid() else MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_process(0.0)


func shown() -> String:
	return _key if keys else (Pad.text("{%s}" % _pad) if _pad.length() < 3 else _pad)


func _process(_dt: float) -> void:
	if shown() == _seen: return
	_seen = shown()
	custom_minimum_size = Vector2(_wide() + 14.0 + Style.fat().get_string_size(_what, HORIZONTAL_ALIGNMENT_LEFT, -1, 31).x, 48)
	queue_redraw()


func _wide() -> float:
	return maxf(46.0, Style.fat().get_string_size(_seen, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 28.0)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _cb.is_valid():
		accept_event(); _cb.call()


func _draw() -> void:
	var w := _wide(); var f := Style.fat()
	var b := Style.box(_col if not keys else Style.PAPER, Style.INK, 4, 23 if not keys else 9, 0)
	draw_style_box(b, Rect2(0, 1, w, 46))
	draw_string(f, Vector2(0, 34), _seen, HORIZONTAL_ALIGNMENT_CENTER, w, 27, Style.INK)
	draw_string_outline(f, Vector2(w + 14, 35), _what, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, 10, Tagg.NAVY)
	draw_string(f, Vector2(w + 14, 35), _what, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, Style.PAPER)
