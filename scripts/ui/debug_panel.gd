class_name DebugPanel
extends CanvasLayer
## F1: alla värden i RideTuning som reglage, live, plus råa spakvärden.

var rider: RiderBody
var _root: PanelContainer
var _stats: Label
var _sticks: Control
var _sliders := {}
var _msg: Label


func _ready() -> void:
	layer = 50
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = PanelContainer.new()
	_root.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_root.custom_minimum_size.x = 560
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.08, 0.09, 0.9)
	bg.set_content_margin_all(12)
	_root.add_theme_stylebox_override("panel", bg)
	add_child(_root)
	var col := VBoxContainer.new()
	_root.add_child(col)
	_stats = Label.new()
	col.add_child(_stats)
	_sticks = Control.new()
	_sticks.custom_minimum_size = Vector2(0, 150)
	_sticks.draw.connect(_draw_sticks)
	col.add_child(_sticks)
	var row := HBoxContainer.new()
	col.add_child(row)
	for d: Array in [["Save", _save], ["Reload saved", _reload.bind(false)], ["Factory values", _reload.bind(true)]]:
		var b := Button.new()
		b.text = d[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(d[1])
		row.add_child(b)
	_msg = Label.new()
	row.add_child(_msg)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for p in Game.tuning.get_property_list():
		if p.usage & PROPERTY_USAGE_GROUP and p.name != "Resource":
			var h := Label.new()
			h.text = p.name
			h.add_theme_color_override("font_color", Color("e0b32c"))
			list.add_child(h)
		elif p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.type == TYPE_FLOAT:
			_add_slider(list, p)


func _add_slider(list: Control, p: Dictionary) -> void:
	var hint: PackedStringArray = str(p.hint_string).split(",")
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = p.name
	l.custom_minimum_size.x = 200
	var s := HSlider.new()
	s.min_value = float(hint[0]); s.max_value = float(hint[1]); s.step = float(hint[2])
	s.value = Game.tuning.get(p.name)
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := Label.new()
	val.custom_minimum_size.x = 70
	val.text = str(s.value)
	s.value_changed.connect(func(v: float) -> void:
		Game.tuning.set(p.name, v)
		val.text = str(v))
	for c: Control in [l, s, val]:
		row.add_child(c)
	list.add_child(row)
	_sliders[p.name] = s


func _save() -> void:
	_msg.text = "Saved" if Game.save_tuning() == OK else "Could not save"


func _reload(factory: bool) -> void:
	Game.load_tuning(factory)
	for k: String in _sliders:
		(_sliders[k] as HSlider).value = Game.tuning.get(k)
	_msg.text = "Loaded"


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("debug_panel"):
		visible = not visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible or get_tree().paused else Input.MOUSE_MODE_HIDDEN


func _process(_dt: float) -> void:
	if not visible or rider == null:
		return
	_stats.text = "%d fps   %s   %.1f km/h   slip %.0f°   s=%.0f x=%.1f\nspin %.0f°  flip %.0f°  eta %.2f  balance %.2f  switch %s" % [
		Engine.get_frames_per_second(), RiderBody.State.keys()[rider.state], rider.speed() * 3.6,
		rad_to_deg(rider.slip), -rider.global_position.z, rider.global_position.x,
		rad_to_deg(rider.spin), rad_to_deg(rider.flip), rider.land_eta, rider.grind.balance, rider.switch_stance]
	_sticks.queue_redraw()


func _draw_sticks() -> void:
	var font := ThemeDB.fallback_font
	var t := Game.tuning
	var data: Array = [[RiderInput.raw_left(), Vector2(75, 75), t.stick_deadzone], [RiderInput.raw_right(), Vector2(330, 75), t.grab_deadzone]]
	for d: Array in data:
		var c: Vector2 = d[1]
		_sticks.draw_circle(c, 65, Color(1, 1, 1, 0.08))
		_sticks.draw_arc(c, 65.0 * (d[2] as float), 0, TAU, 40, Color("d85a30"), 1.5)
		if c.x > 200:
			for i in 8:
				var a := deg_to_rad(i * 45.0 + 22.5)
				_sticks.draw_line(c + Vector2.from_angle(a) * 65.0 * t.grab_deadzone, c + Vector2.from_angle(a) * 65, Color(1, 1, 1, 0.25))
		var v: Vector2 = d[0]
		_sticks.draw_circle(c + v * 65, 6, Color("e0b32c"))
		_sticks.draw_string(font, c + Vector2(75, -20), "x %.3f" % v.x)
		_sticks.draw_string(font, c + Vector2(75, 0), "y %.3f" % v.y)
	var g := RiderInput.zone(data[1][0], t.grab_deadzone, t.grab_zone_margin_deg)
	_sticks.draw_string(font, Vector2(405, 100), "zone: " + (RiderInput.GRAB_NAMES[g] if g >= 0 else "-"))
	_sticks.draw_string(font, Vector2(405, 125), "LT %.2f  RT %.2f" % [Input.get_action_raw_strength("tweak_left"), Input.get_action_raw_strength("tweak_right")])
