class_name Tagg
extends Control
## Graffititext: skugga, papperskant, tusch och färg i lager, varje bokstav lite sned, med färg som rinner.

const HOT := Color("ff2f7d")
const CYAN := Color("28e0ff")
const YEL := Color("ffc42e")
const LIME := Color("9dff3c")
const NAVY := Color("14102b")
## Var i bokstaven det finns färg som kan rinna, som andel av bredden
const STEMS := {"A": [0.14, 0.86], "B": [0.25, 0.6], "C": [0.5], "D": [0.25, 0.55], "E": [0.25, 0.7], "F": [0.25], "G": [0.5, 0.8], "H": [0.22, 0.78], "I": [0.5], "J": [0.45], "K": [0.22, 0.85],
	"L": [0.25, 0.7], "M": [0.15, 0.85], "N": [0.2, 0.82], "O": [0.5], "P": [0.25], "Q": [0.55], "R": [0.22, 0.82], "S": [0.5], "T": [0.5], "U": [0.5], "V": [0.5], "W": [0.3, 0.7], "X": [0.15, 0.85], "Y": [0.5], "Z": [0.3, 0.75], "Ö": [0.5], "Ä": [0.14, 0.86], "Å": [0.14, 0.86]}
const DIGITS := [0.5, 0.55, 0.3, 0.5, 0.65, 0.5, 0.5, 0.35, 0.5, 0.5] ## samma för siffrorna, när texten är en poäng

var text := ""
var px := 100
var fill := YEL
var edge := Style.PAPER
var ink := Color("17131c")
var paper := true ## ljus kant och tung skugga; annars bara tusch
var drip := 0.0 ## 0 = torr, 1 = rinner rejält
var wild := 1.0 ## hur snett bokstäverna står
var tilt := 0.0
var _x: PackedFloat32Array = []
var _j: Array[Vector3] = [] ## förskjutning och vridning per bokstav
var _run: Array[Vector4] = [] ## rinn: x, start i höjdled, längd, bredd
var _t := 9.0
var _done := 9.0


func _init(t: String, size_px: int, col := YEL, drips := 0.0, with_paper := true, seed_ := 1) -> void:
	px = size_px; fill = col; drip = drips; paper = with_paper
	mouse_filter = MOUSE_FILTER_IGNORE
	put(t, seed_)
	set_process(false)


func put(t: String, seed_ := 1) -> void:
	text = t
	var f := Style.fat(); var r := RandomNumberGenerator.new(); r.seed = hash(t) + seed_
	_x.clear(); _j.clear(); _run.clear()
	var points := t.length() > 1 and t.replace(" ", "").is_valid_int()
	var x := 0.0
	for i in t.length():
		_x.append(x)
		var w := f.get_char_size(t.unicode_at(i), px).x
		_j.append(Vector3(0, r.randf_range(-0.022, 0.022) * px, r.randf_range(-0.035, 0.035)) * wild)
		var stems: Array = [DIGITS[int(t[i])]] if points and t[i] != " " else STEMS.get(t[i], [])
		if stems:
			for s: float in stems:
				if r.randf() < 0.75: _run.append(Vector4(x + w * s + r.randf_range(-0.03, 0.03) * px, i, r.randf_range(0.10, 0.42) * px, r.randf_range(0.030, 0.052) * px))
		x += w + px * (0.035 if paper else 0.012)
	custom_minimum_size = Vector2(x, px * 1.12)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	queue_redraw()


## Bokstäverna smäller fast en i taget
func slam(delay := 0.0) -> void:
	_t = -delay; _done = 0.028 * text.length() + 2.4
	set_process(true); queue_redraw()


func still() -> void:
	_t = 99.0; set_process(false); queue_redraw()


func _process(dt: float) -> void:
	_t += minf(dt, 0.05)
	queue_redraw()
	if _t > _done: set_process(false)


func _draw() -> void:
	var f := Style.fat(); var ci := get_canvas_item()
	var base := px * 0.92
	var at := func(i: int, off: Vector2) -> bool:
		var t := clampf((_t - i * 0.028) / 0.20, 0.0, 1.0)
		if t <= 0.0: return false
		var c := t - 1.0
		var e := 1.0 + 2.9 * c * c * c + 1.9 * c * c # slår över och fjädrar tillbaka
		var w := f.get_char_size(text.unicode_at(i), px).x
		var j := _j[i]; var mid := Vector2(_x[i] + w * 0.5, base - px * 0.38)
		var s := lerpf(1.75, 1.0, e)
		draw_set_transform(mid + off + Vector2(j.x, j.y), j.z + (1.0 - e) * 0.35, Vector2(s, s))
		return true
	var put_ := func(off: Vector2, out: float, col: Color) -> void:
		for i in text.length():
			if text[i] == " " or not at.call(i, off): continue
			var w := f.get_char_size(text.unicode_at(i), px).x
			var p := Vector2(-w * 0.5, px * 0.38)
			if out > 0.0: f.draw_char_outline(ci, p, text.unicode_at(i), px, roundi(out * px), col)
			else: f.draw_char(ci, p, text.unicode_at(i), px, col)
	if paper:
		put_.call(Vector2(0.075, 0.095) * px, 0.24, Color(ink, 0.92)); put_.call(Vector2(0.04, 0.05) * px, 0.24, Color(ink, 0.92))
		put_.call(Vector2.ZERO, 0.20, edge)
	else:
		put_.call(Vector2(0.03, 0.045) * px, 0.17, ink)
	put_.call(Vector2.ZERO, 0.10 if paper else 0.17, ink)
	put_.call(Vector2.ZERO, 0.0, fill.darkened(0.26))
	put_.call(Vector2(-0.016, -0.022) * px, 0.0, fill)
	draw_set_transform(Vector2.ZERO)
	if drip > 0.0:
		for r in _run:
			var t := _t - 0.30 - r.y * 0.028
			if t <= 0.0: continue
			var l := r.z * drip * (1.0 - exp(-1.7 * t))
			var top := base + _j[int(r.y)].y - px * 0.05
			draw_line(Vector2(r.x, top), Vector2(r.x, top + l), fill, r.w, true)
			draw_circle(Vector2(r.x, top + l), r.w * 0.72, fill, true, -1.0, true)
