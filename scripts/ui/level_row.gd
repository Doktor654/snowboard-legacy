class_name LevelRow
extends Control
## Tävlingens svårighetsgrader på väggen: fyra taggar på rad. Den valda är stor, färgad och understruken med spray.

signal picked(l: int)

var _tags: Array[Label] = []
var _line: Control
var _t := 1.0 ## 0-1: strecket dras


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_line = Control.new(); _line.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_line)
	_line.draw.connect(_draw_line)
	for i in Contest.LEVELS.size():
		var l := Style.label(Contest.LEVELS[i].name, 46, Style.PAPER)
		l.add_theme_color_override("font_outline_color", Tagg.NAVY); l.add_theme_constant_override("outline_size", 16)
		l.mouse_filter = MOUSE_FILTER_STOP; l.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		l.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: picked.emit(i))
		add_child(l); _tags.append(l)


func show_level(slam := false) -> void:
	var now := Contest.level(); var x := 0.0
	for i in _tags.size():
		var l := _tags[i]; var on := i == now
		l.size = l.get_minimum_size(); l.pivot_offset = l.size * 0.5
		l.position = Vector2(x, 0.0); x += l.size.x + 46.0
		l.add_theme_color_override("font_color", Color(Contest.LEVELS[i].color) if on else Color(Style.PAPER, 0.62))
		l.rotation = deg_to_rad(-2.5) if on else 0.0
		l.scale = Vector2.ONE * (1.18 if on else 0.86)
	_t = 1.0
	if slam:
		var l := _tags[now]
		l.scale = Vector2.ONE * 1.7; _t = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(l, "scale", Vector2.ONE * 1.18, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void: _t = v; _line.queue_redraw(), 0.0, 1.0, 0.16)
	_line.queue_redraw()


## Ett tjockt spraystreck under den valda, med rinn
func _draw_line() -> void:
	var l := _tags[Contest.level()]; var col := Color(Contest.LEVELS[Contest.level()].color)
	var a := Vector2(l.position.x - 8.0, l.size.y + 6.0); var b := a + Vector2((l.size.x + 16.0) * _t, -5.0)
	for p: Array in [[17.0, Tagg.NAVY], [9.0, col]]:
		_line.draw_line(a, b, p[1], p[0]); _line.draw_circle(a, p[0] * 0.5, p[1]); _line.draw_circle(b, p[0] * 0.5, p[1])
	if _t < 1.0: return
	for i in 2:
		var d := a.lerp(b, 0.28 + 0.45 * i); var e := d + Vector2(0, 18.0 + 9.0 * i)
		_line.draw_line(d, e, col, 5.0); _line.draw_circle(e, 4.0, col)
