class_name Poster
extends Button
## En tejpad affisch för en bana. Vald: sprejramen kommer fram, affischen reser sig och får en stjärna.

const SIZE := Vector2(660, 690)
const INFO := { # rubrik, underrad, färg, lutning
	"hill": ["THE HILL", "Sun, snow and stupid big jumps", Tagg.CYAN, -3.0],
	"street": ["SLASKKÖPING", "by night. Yellow means ride it", Tagg.HOT, 2.0],
	"berget": ["BERGET", "Nobody grooms up here. Good luck", Tagg.LIME, -1.5],
}
const BIG := 0.94
const SMALL := 0.74
const DIR := "res://assets/textures/menu/"

var id := ""
var rest := Vector2.ZERO ## mittpunkten på väggen
var _spray: TextureRect
var _star: TextureRect
var _name: Tagg
var _best: Label
var _runs: Control
var _card: Control
var _t := 0.0
var _tilt := 0.0
var _tw: Tween


func _init(id_: String) -> void:
	id = id_
	var info: Array = INFO.get(id, [str(Course.LIST[id].name).to_upper(), "", Tagg.LIME, 1.0])
	text = info[0]
	size = SIZE; pivot_offset = SIZE * 0.5
	_tilt = deg_to_rad(info[3]); rotation = _tilt
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		add_theme_color_override(c, Color.TRANSPARENT)
	_runs = _plain(self); _runs.draw.connect(_draw_runs)
	_spray = _pic(self, "spray", Rect2(SIZE * 0.5 - Vector2(470, 485), Vector2(940, 970)))
	_spray.pivot_offset = _spray.size * 0.5
	_card = _plain(self); _card.size = SIZE; _card.pivot_offset = SIZE * 0.5
	_card.draw.connect(_draw_card)
	var p := _pic(_card, "post_" + id, Rect2(22, 22, SIZE.x - 44, 438))
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var frame := _plain(_card); frame.draw.connect(func() -> void: frame.draw_rect(Rect2(22, 22, SIZE.x - 44, 438), Style.INK, false, 8.0))
	_name = Tagg.new(info[0], 112, info[2], 0.0, false, 3)
	_name.scale = Vector2.ONE * minf(1.0, (SIZE.x - 70.0) / _name.size.x)
	_name.position = Vector2(SIZE.x * 0.5 - _name.size.x * 0.5, 476)
	_card.add_child(_name)
	_centered(Style.label(info[1], 27, Style.INK, Style.pen()), 588)
	_best = _centered(Style.label("", 38, Style.PURPLE), 630)
	for i in 2: # tejp i hörnen
		var t := _pic(_card, "tape_%d" % (0 if id == "hill" or i == 0 else 1), Rect2(Vector2(-58 if i == 0 else SIZE.x - 142, -36), Vector2(200, 80)))
		t.pivot_offset = Vector2(100, 40); t.rotation = deg_to_rad(-36.0 if i == 0 else 35.0)
	_star = _pic(self, "star", Rect2(SIZE.x - 98, -84, 170, 170))
	_star.pivot_offset = Vector2(85, 85)
	_spray.visible = false; _star.visible = false; _runs.visible = false
	focus_entered.connect(_lift)
	focus_exited.connect(_drop)


func _plain(to: Node) -> Control:
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; to.add_child(c); return c


func _pic(to: Node, n: String, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(DIR + n + ".png") if ResourceLoader.exists(DIR + n + ".png") else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = MOUSE_FILTER_IGNORE
	to.add_child(t)
	t.position = r.position; t.size = r.size
	return t


func _centered(l: Label, y: float) -> Label:
	_card.add_child(l)
	l.position = Vector2(0, y); l.size = Vector2(SIZE.x, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func best(points: int) -> void:
	_best.text = "Best run  %s" % Hud.num(points) if points > 0 else "No run yet"


## Affischen i tävlingen: bästa placeringen här
func finish(d: Dictionary) -> void:
	_best.text = "Best finish  %s   %s" % [Contest.nth(int(d.place)), Hud.num(int(d.score))] if d.has("place") else "No contest yet"


## Slås upp på väggen
func slap_up(delay: float) -> void:
	modulate.a = 0.0; scale = Vector2.ONE * 1.5; rotation = _tilt + 0.16
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 1.0, 0.05).set_delay(delay)
	t.tween_property(self, "scale", Vector2.ONE * _size_now(), 0.22).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "rotation", _tilt, 0.26).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw = t


## Tre banor eller fler får plats bredvid varandra genom att alla är lite mindre
func _size_now() -> float:
	return BIG if has_focus() else SMALL


func _lift() -> void:
	z_index = 1
	for c: CanvasItem in [_spray, _star, _runs]: c.visible = true
	_t = 0.0
	if _tw and _tw.is_running() and modulate.a < 1.0: return
	_spray.scale = Vector2.ONE * 0.80; _star.scale = Vector2.ONE * 0.1; _star.rotation = -1.6; _spray.modulate.a = 0.0
	_name.slam()
	if _tw: _tw.kill()
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "scale", Vector2.ONE * BIG, 0.20)
	_tw.tween_property(self, "rotation", _tilt * 0.6, 0.20)
	_tw.tween_property(_spray, "scale", Vector2.ONE, 0.22)
	_tw.tween_property(_spray, "modulate:a", 1.0, 0.06)
	_tw.tween_property(_star, "scale", Vector2.ONE, 0.26).set_delay(0.08)
	_tw.tween_property(_star, "rotation", 0.10, 0.30).set_delay(0.08)


func _drop() -> void:
	z_index = 0
	for c: CanvasItem in [_spray, _star, _runs]: c.visible = false
	if _tw: _tw.kill()
	modulate.a = 1.0
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(self, "scale", Vector2.ONE * SMALL, 0.16); _tw.tween_property(self, "rotation", _tilt, 0.16)


func punch() -> void:
	_star.scale = Vector2.ONE * 1.9
	_card.scale = Vector2.ONE * 0.96
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_star, "scale", Vector2.ONE, 0.24); t.tween_property(_card, "scale", Vector2.ONE, 0.20)


func _process(dt: float) -> void:
	position = rest - SIZE * 0.5
	if _runs.visible:
		_t += dt; _runs.queue_redraw()


func _draw_card() -> void:
	_card.draw_rect(Rect2(Vector2(10, 16), SIZE), Color(0.05, 0.03, 0.10, 0.62))
	_card.draw_rect(Rect2(Vector2.ZERO, SIZE), Style.PAPER)


func _draw_runs() -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(id)
	for i in 13:
		var x := r.randf_range(20, SIZE.x - 20); var l := r.randf_range(30, 120) * (1.0 - exp(-1.3 * maxf(0.0, _t - 0.15 - r.randf() * 0.4))); var w := r.randf_range(8, 14)
		var y := SIZE.y + 20.0
		_runs.draw_line(Vector2(x, y), Vector2(x, y + 24 + l), Tagg.HOT, w, true)
		_runs.draw_circle(Vector2(x, y + 24 + l), w * 0.66, Tagg.HOT, true, -1.0, true)
