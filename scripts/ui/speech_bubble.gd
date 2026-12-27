class_name SpeechBubble
extends Control
## En pratbubbla som i en serietidning: papper, tusch med vingliga kanter, svans mot munnen och en namnlapp.
## Skrik får taggar i stället för runda kanter. Ritas om bara när svansen flyttar sig.

const PX := 34
const LINE := 43.0

var tip := Vector2.ZERO ## Svansens spets, i samma rum som position
var text := ""
var who := ""
var color := Style.PAPER
var shout := false
var angry := false ## Hämnd: rosa kant innanför tuschen
var life := 0.0
var grow := 1.0 ## Popp in och ut, gångras med avståndets storlek
var far := 1.0
var _lines: PackedStringArray = []
var _t := 0.0
var _edge: PackedVector2Array = [] ## Kanten, runt mitten
var _tag := Vector2.ZERO
var _seed := 1


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func say(t: String, name_: String, col: Color, loud := false, rev := false, time := 0.0) -> void:
	text = t; who = name_; color = col; shout = loud; angry = rev
	life = time if time > 0.0 else 1.5 + 0.05 * t.length()
	_t = 0.0; _seed = hash(t + name_)
	_wrap()
	_shape()
	visible = true
	_pose()
	queue_redraw()


## Så jämna rader som möjligt: två ord på sista raden ser slarvigt ut
func _wrap() -> void:
	var f := Style.pen(); var words := text.split(" ")
	var w_of := func(s: String) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
	var total: float = w_of.call(text)
	var n := clampi(ceili(total / 370.0), 1, 4)
	var room := total / n
	while true:
		_lines = PackedStringArray(); var row := ""
		for q in words:
			var more := q if row == "" else row + " " + q
			if row != "" and w_of.call(more) > room: _lines.append(row); row = q
			else: row = more
		_lines.append(row)
		if _lines.size() <= n: break
		room += 12.0
	var wide := 0.0
	for l in _lines: wide = maxf(wide, w_of.call(l))
	_tag = Vector2(Style.fat().get_string_size(who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 20.0, 32.0) if who else Vector2.ZERO
	var pad := Vector2(52, 40) if shout else Vector2(28, 20)
	size = Vector2(maxf(wide, _tag.x + 10.0), LINE * _lines.size()) + pad * 2.0
	pivot_offset = size * 0.5


func _shape() -> void:
	var r := RandomNumberGenerator.new(); r.seed = _seed
	_edge = PackedVector2Array()
	var h := size * 0.5
	if shout:
		var n := 22 + 2 * int(size.x / 90.0)
		for i in n:
			var a := TAU * (i + r.randf_range(-0.18, 0.18)) / n
			var d := Vector2(cos(a), sin(a))
			var box := pow(pow(absf(d.x), 3.0) + pow(absf(d.y), 3.0), -1.0 / 3.0) # mellan oval och ruta
			_edge.append(d * box * h * (r.randf_range(1.0, 1.10) if i % 2 == 0 else 0.84))
	else:
		for i in 40:
			var a := TAU * i / 40.0
			var d := Vector2(cos(a), sin(a))
			var box := pow(pow(absf(d.x), 4.2) + pow(absf(d.y), 4.2), -1.0 / 4.2)
			_edge.append(d * box * h * (1.0 + 0.012 * sin(a * 3.0 + r.randf() * 0.7) + r.randf_range(-0.005, 0.005)))


## Vidare i tiden. Sant så länge bubblan lever.
func step(dt: float) -> bool:
	_t += dt
	_pose()
	if _t > life + 0.13: visible = false
	return visible


func _pose() -> void:
	var c := clampf(_t / 0.17, 0.0, 1.0) - 1.0
	var e := 1.0 + 2.9 * c * c * c + 1.9 * c * c # slår över och fjädrar tillbaka
	var out := clampf((_t - life) / 0.13, 0.0, 1.0)
	grow = lerpf(0.35, 1.0, e) * (1.0 - 0.5 * out)
	modulate.a = clampf(_t / 0.05, 0.0, 1.0) * (1.0 - out)
	rotation = sin(_t * 38.0) * 0.022 * maxf(0.0, 1.0 - _t * 2.2) if shout else 0.0


func put(at: Vector2, to: Vector2, k: float) -> void:
	far = k; scale = Vector2.ONE * far * grow
	position = at - pivot_offset
	if (to - at).distance_squared_to(tip) > 1.0:
		tip = to - at
		queue_redraw()


func _draw() -> void:
	if text == "": return
	var mid := size * 0.5
	var to := tip / maxf(far, 0.1) # i bubblans egen skala
	var tail := PackedVector2Array()
	var d := to.normalized()
	var on_edge := 0.0
	for p in _edge: on_edge = maxf(on_edge, p.dot(d) if p.normalized().dot(d) > 0.93 else 0.0)
	if on_edge == 0.0: on_edge = minf(mid.x, mid.y)
	var len_ := to.length() - on_edge
	if len_ > 6.0:
		var end := d * (on_edge + minf(len_, 88.0)); var s := d.orthogonal()
		var root := d * on_edge * 0.72; var w := 17.0
		var bend := s * minf(len_, 88.0) * 0.12
		tail = PackedVector2Array([root + s * w, d * (on_edge + minf(len_, 88.0) * 0.45) + s * w * 0.42 + bend, end, d * (on_edge + minf(len_, 88.0) * 0.45) - s * w * 0.42 + bend, root - s * w])
	var moved := func(l: PackedVector2Array, off: Vector2) -> PackedVector2Array:
		var o := PackedVector2Array()
		for p in l: o.append(p + mid + off)
		return o
	var ring := func(l: PackedVector2Array, off: Vector2, w: float, col: Color) -> void: # en linje runt om är alltid jämntjock
		var o: PackedVector2Array = moved.call(l, off); o.append(o[0]); o.append(o[1])
		draw_polyline(o, col, w, true)
	var shade := Color(0.07, 0.04, 0.13, 0.55)
	draw_colored_polygon(moved.call(_edge, Vector2(8, 11)), shade)
	ring.call(_edge, Vector2.ZERO, 11.0, Style.INK)
	if tail: ring.call(tail, Vector2.ZERO, 11.0, Style.INK)
	var fill := Color("fff3c4") if shout else Color("fbf7ea")
	draw_colored_polygon(moved.call(_edge, Vector2.ZERO), fill)
	if angry: ring.call(_edge, Vector2.ZERO, 5.0, Tagg.HOT)
	if tail: draw_colored_polygon(moved.call(tail, Vector2.ZERO), fill)
	# rasterprickar nere till höger, som tryckt på dåligt papper
	var dot := Color(color, 0.42)
	for y in 4:
		for x in 7:
			var q := Vector2(mid.x * (0.86 if not shout else 0.62) - x * 11.0 - (y % 2) * 5.5, mid.y * (0.80 if not shout else 0.62) - y * 9.0)
			var rad := 3.4 - 0.40 * x - 0.35 * y
			if rad > 0.6: draw_circle(q + mid, rad, dot, true, -1.0, true)
	var f := Style.pen(); var y0 := mid.y - LINE * _lines.size() * 0.5 + LINE * 0.74
	for i in _lines.size():
		var w := f.get_string_size(_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
		draw_string(f, Vector2(mid.x - w * 0.5, y0 + i * LINE), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, PX, Style.INK)
	if who:
		var at := Vector2(16.0, -17.0)
		if tip.y < -mid.y and tip.x < 0.0: at.x = size.x - _tag.x - 16.0 # svansen uppåt: namnet på andra sidan
		draw_set_transform(at, deg_to_rad(-3.0))
		draw_rect(Rect2(-4, -4, _tag.x + 8, _tag.y + 8), Style.INK)
		draw_rect(Rect2(0, 0, _tag.x, _tag.y), color)
		draw_string(Style.fat(), Vector2(10, 26), who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.on(color))
		draw_set_transform(Vector2.ZERO)
