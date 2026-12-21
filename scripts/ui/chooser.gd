class_name Chooser
extends Button
## En rad i garderoben: vänster/höger byter, låsta saker visar vilken utmaning som krävs

var _cat: String
var _i: int
var _menu: Menu
var _done: Callable


func _init(m: Menu, cat: String, changed: Callable) -> void:
	_menu = m; _cat = cat; _done = changed
	_i = Looks.current(cat)
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.x = 520
	add_theme_font_override("font", Style.fat())
	add_theme_font_size_override("font_size", 34)
	for st: String in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(st, Style.box(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 0, 8, 10))
	add_theme_stylebox_override("focus", Style.sticker_box(Style.RED, 12, 10))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(c, Style.PAPER)
	pressed.connect(_step.bind(1))
	focus_entered.connect(func() -> void: _menu.sound.play("tick", 0.5))
	mouse_entered.connect(grab_focus)
	_show()


func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left"):
		_step(-1); accept_event()
	elif e.is_action_pressed("ui_right"):
		_step(1); accept_event()


func _step(d: int) -> void:
	_i = posmod(_i + d, Looks.ITEMS[_cat].size())
	if Looks.unlocked(_cat, _i):
		Game.data.look[_cat] = _i
		_done.call()
	_menu.sound.play("tick", 0.8)
	_show()


func _show() -> void:
	var it: Dictionary = Looks.ITEMS[_cat][_i]
	var open := Looks.unlocked(_cat, _i)
	text = "%s\n<  %s  >" % [Looks.TITLES[_cat], it.name]
	if not open:
		for c in Challenges.LIST:
			if c.id == it.lock:
				text = "%s  (locked: %s)\n<  %s  >" % [Looks.TITLES[_cat], c.name, it.name]
