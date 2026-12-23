class_name PaintRow
extends Button
## En rad i huvudmenyn och i pausen. Vald rad: en färgfläck smäller fast, bokstäverna slår i och färgen rinner.

const TALL := 122.0
const LOW := 74.0
const SPLATS := [preload("res://assets/textures/menu/splat_0.png"), preload("res://assets/textures/menu/splat_1.png"), preload("res://assets/textures/menu/splat_2.png")] ## redan lästa när man pausar

var id := ""
var k := 1.0 ## storlek, 1 = huvudmenyn
var on := 0.0 ## 0 = vanlig, 1 = vald, fjädrar
var _v := 0.0
var _small: Tagg
var _big: Tagg
var _splat: TextureRect
var _runs: Control
var _sub: Label
var _t := 0.0
var _r := PackedVector3Array() ## rinn från fläcken: x, längd, bredd
static var _n := 0


func _init(id_: String, t: String, k_ := 1.0) -> void:
	id = id_; text = t; k = k_
	size = Vector2(720, LOW) * k; custom_minimum_size.x = size.x
	focus_mode = Control.FOCUS_ALL
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		add_theme_color_override(c, Color.TRANSPARENT)
	_runs = Control.new(); _runs.mouse_filter = MOUSE_FILTER_IGNORE; _runs.draw.connect(_draw_runs); add_child(_runs)
	_splat = TextureRect.new(); _splat.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_splat)
	_big = Tagg.new(t.to_upper(), roundi(104 * k), Tagg.YEL); _big.position = Vector2(0, -6) * k; add_child(_big)
	_small = Tagg.new(t.to_upper(), roundi(62 * k), Style.PAPER, 0.0, false); _small.position = Vector2(4, 5) * k; add_child(_small)
	_sub = Style.label("", 32, Style.PAPER, Style.pen())
	_sub.add_theme_color_override("font_outline_color", Tagg.NAVY); _sub.add_theme_constant_override("outline_size", 14)
	add_child(_sub)
	_splat.visible = false; _runs.visible = false; _big.visible = false; _sub.visible = false
	focus_entered.connect(_hit)
	focus_exited.connect(_dry)


func say(s: String) -> void:
	_sub.text = s


func _hit() -> void:
	_n += 1
	_splat.texture = SPLATS[_n % 3]
	var w := maxf(_big.size.x + 330.0 * k, 620.0 * k)
	_splat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_splat.size = Vector2(w, 300.0 * k)
	_splat.position = Vector2(_big.size.x * 0.5 - w * 0.47, -78 * k)
	_splat.pivot_offset = Vector2(w * 0.47, 142 * k)
	_splat.rotation = randf_range(-0.03, 0.03)
	_splat.scale = Vector2(0.25, 0.45)
	_splat.modulate.a = 1.0
	_r.clear()
	for i in 6: _r.append(Vector3(randf_range(0.02, 0.98) * _big.size.x, randf_range(26, 92) * k, randf_range(7, 13) * k))
	_t = 0.0
	for c: CanvasItem in [_splat, _runs, _big, _sub]: c.visible = true
	_small.visible = false
	_big.slam(0.02)
	_sub.position = Vector2(_big.size.x + 46, 24)
	_sub.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_splat, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sub, "modulate:a", 1.0, 0.16).set_delay(0.12)
	tw.tween_property(_sub, "position:x", _big.size.x + 62.0, 0.22).set_delay(0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _dry() -> void:
	for c: CanvasItem in [_splat, _runs, _big, _sub]: c.visible = false
	_small.visible = true
	_small.slam()


## Ett tryck till när raden väljs
func punch() -> void:
	_splat.scale = Vector2(1.18, 1.25)
	_big.scale = Vector2.ONE * 0.90
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_splat, "scale", Vector2.ONE, 0.22); tw.tween_property(_big, "scale", Vector2.ONE, 0.22)


func _process(dt: float) -> void:
	dt = minf(dt, 0.033)
	var go := 1.0 if has_focus() else 0.0
	_v += ((go - on) * 420.0 - _v * 30.0) * dt
	on += _v * dt
	custom_minimum_size.y = lerpf(LOW, TALL, clampf(on, 0.0, 1.2)) * k # först, annars kan raden aldrig bli lägre
	size.y = custom_minimum_size.y
	if _runs.visible:
		_t += dt; _runs.queue_redraw()


func _draw_runs() -> void:
	for r in _r:
		var l := 60.0 * k + r.y * (1.0 - exp(-1.5 * maxf(0.0, _t - 0.12)))
		var x := r.x
		for c: Array in [[Tagg.HOT.darkened(0.3), 1.5], [Tagg.HOT, 0.0]]:
			_runs.draw_line(Vector2(x + c[1], 40 * k), Vector2(x + c[1], 40 * k + l), c[0], r.z, true)
			_runs.draw_circle(Vector2(x + c[1], 40 * k + l), r.z * 0.68, c[0], true, -1.0, true)
