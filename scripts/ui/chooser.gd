class_name Chooser
extends Button
## En rad i garderoben: vänster/höger byter

signal shown(chooser: Chooser) ## raden är vald eller fick ett nytt föremål

var cat: String
var _i: int
var _menu: Menu
var _done: Callable
var _count: Label


func _init(m: Menu, c: String, changed: Callable) -> void:
	_menu = m; cat = c; _done = changed
	_i = Looks.current(cat)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.x = 520
	clip_text = true
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_theme_font_override("font", Style.fat())
	add_theme_font_size_override("font_size", 30)
	for st: String in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(st, Style.box(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 0, 8, 7))
	add_theme_stylebox_override("focus", Style.brush())
	for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(k, Style.PAPER)
	_count = Style.label("", 24, Style.PAPER)
	_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count.offset_right = -18; _count.offset_top = 10
	add_child(_count)
	set_meta("step", step)
	pressed.connect(step.bind(1))
	focus_entered.connect(func() -> void: _menu.sound.play("tick", 0.5); shown.emit(self))
	gui_input.connect(_menu.hover.bind(self))
	_show()


func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left"):
		step(-1); accept_event()
	elif e.is_action_pressed("ui_right"):
		step(1); accept_event()


func step(d: int) -> void:
	_i = posmod(_i + d, Looks.ITEMS[cat].size())
	Game.data.look[cat] = _i
	_done.call()
	if cat == "hat": # passformen heter olika på olika mössor
		for c in get_parent().get_children(): if c is Chooser and c.cat == "hatfit": c._show()
	_menu.sound.play("tick", 0.8)
	_show()
	shown.emit(self)


func item_name() -> String:
	return Looks.shown_name(cat, _i)


func _show() -> void:
	text = "%s\n<  %s  >" % [Looks.TITLES[cat], item_name()]
	_count.text = "%d / %d" % [_i + 1, Looks.ITEMS[cat].size()]
