class_name ContestCard
extends Control
## Resultattavlan efter en tävling. Raderna slås upp nerifrån, vinnaren sist, och spelarens rad får färg.

signal hit(i: int) ## En rad smäller fast

const W := 850.0
const ROW := 74.0

var _rows: Array[Control] = []
var _spray: TextureRect
var _says: SpeechBubble ## Vinnaren eller den som ville ha revansch får sista ordet
var _hold := 0.0


func fill(title: String, result: Dictionary) -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	_rows.clear(); _says = null
	var n: int = result.rows.size()
	size = Vector2(W, 118 + ROW * n + 26); custom_minimum_size = size; pivot_offset = size * 0.5; mouse_filter = MOUSE_FILTER_IGNORE
	var bg := Panel.new(); bg.mouse_filter = MOUSE_FILTER_IGNORE; bg.size = size; add_child(bg)
	var st := Style.box(Style.PAPER, Style.PAPER, 0, 14, 0); st.shadow_color = Color(0.05, 0.03, 0.10, 0.65); st.shadow_size = 2; st.shadow_offset = Vector2(12, 16)
	bg.add_theme_stylebox_override("panel", st)
	var top := Panel.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; top.size = Vector2(W, 88); add_child(top)
	var ts := Style.box(Style.INK, Style.INK, 0, 14, 0); ts.corner_radius_bottom_left = 0; ts.corner_radius_bottom_right = 0
	top.add_theme_stylebox_override("panel", ts)
	var ti := _text(self, title, 52, Tagg.YEL, Vector2(30, 10), false)
	if result.has("level"):
		var lv: Dictionary = Contest.LEVELS[result.level]
		_text(self, lv.name, 34, Color(lv.color), Vector2(46 + ti.get_minimum_size().x, 24), false)
	_text(self, Contest.clock(Contest.LENGTH), 48, Style.PAPER, Vector2(W - 30, 12), true)
	var tags: Dictionary = result.tags if result.has("tags") else Grudges.tags()
	for i in n:
		var d: Dictionary = result.rows[i]
		var r := Control.new(); r.position = Vector2(0, 106 + ROW * i); r.size = Vector2(W, ROW); r.pivot_offset = r.size * 0.5; r.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(r); _rows.append(r)
		if d.you:
			r.rotation = deg_to_rad(-1.0); r.z_index = 1
			var p := Panel.new(); p.position = Vector2(-20, 0); p.size = Vector2(W + 46, ROW); p.mouse_filter = MOUSE_FILTER_IGNORE; r.add_child(p)
			p.add_theme_stylebox_override("panel", Style.box(Tagg.HOT, Style.INK, 6, 10, 0))
			var sp := TextureRect.new(); sp.texture = load("res://assets/textures/menu/splat_1.png"); sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sp.mouse_filter = MOUSE_FILTER_IGNORE
			sp.size = Vector2(190, 120); sp.position = Vector2(W - 70, -26); r.add_child(sp); r.move_child(sp, 0)
		var num := _text(r, str(i + 1), 50, Tagg.YEL if i < 3 else (Style.PAPER if d.you else Color("8d8577")), Vector2(62, 5), false, i < 3 or d.you)
		num.position.x = 62 - num.get_minimum_size().x * 0.5
		var who := _text(r, d.name, 48, Style.PAPER if d.you else Style.INK, Vector2(112, 6), false, d.you)
		var tag: String = tags.get(d.name, "")
		if tag: _stamp(r, tag, Vector2(112 + who.get_minimum_size().x + 26, 18))
		_text(r, Hud.num(d.score), 48, Tagg.YEL if d.you else Style.PURPLE, Vector2(W - 34, 6), true, d.you)
	if result.get("quote", {}): _quote(result.quote)


## Stämpeln för den som vill ha revansch, eller just har fått den
func _stamp(to: Control, t: String, at: Vector2) -> void:
	var hot := t.begins_with("REVENGE")
	var p := PanelContainer.new(); p.name = "Stamp"; p.mouse_filter = MOUSE_FILTER_IGNORE; p.position = at; p.rotation = deg_to_rad(-4.0)
	var st := Style.box(Style.RED if hot else Style.TEAL, Style.INK, 4, 6, 0); st.content_margin_left = 12; st.content_margin_right = 12; st.content_margin_top = 1; st.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", st)
	p.add_child(Style.label(t, 27, Style.PAPER)); to.add_child(p)


func _quote(q: Dictionary) -> void:
	_says = SpeechBubble.new(); _says.visible = false; add_child(_says); _hold = INF # reveal() bestämmer när
	var col := Style.PAPER
	for r in RivalCrew.LIST:
		if r.name == q.who: col = Color(r.color)
	_says.say(q.text, q.who, col, q.get("rev", false), q.get("rev", false), 9999.0); _says.visible = false
	var at := Vector2(W - _says.size.x * 0.5 + 34.0, size.y + 48.0)
	_says.put(at, at + Vector2(_says.size.x * 0.30, -_says.size.y * 0.5 - 14.0), 1.0)


func _process(dt: float) -> void:
	if _says == null or not visible: return
	_hold -= dt
	if _hold > 0.0: return
	_says.visible = true; _says.step(dt); _says.scale = Vector2.ONE * _says.grow


func _text(to: Node, t: String, px: int, col: Color, at: Vector2, right: bool, ink := false) -> Label:
	var l := Style.label(t, px, col)
	if ink: l.add_theme_color_override("font_outline_color", Style.INK); l.add_theme_constant_override("outline_size", 14)
	to.add_child(l)
	l.position = at - Vector2(l.get_minimum_size().x if right else 0.0, 0.0)
	return l


## Sista platsen först. Ger tiden tills vinnaren sitter.
func reveal(delay := 0.0) -> float:
	var n := _rows.size()
	for i in n:
		var r := _rows[i]; var at := delay + 0.13 * (n - 1 - i) + (0.35 if i == 0 else 0.0) # en liten paus före vinnaren
		var rot := r.rotation
		r.modulate.a = 0.0; r.scale = Vector2.ONE * 1.35; r.rotation = rot + 0.05
		var t := create_tween().set_parallel()
		t.tween_property(r, "modulate:a", 1.0, 0.05).set_delay(at)
		t.tween_property(r, "scale", Vector2.ONE, 0.18).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(r, "rotation", rot, 0.18).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(hit.emit.bind(i)).set_delay(at)
	_hold = delay + 0.13 * n + 1.1
	return delay + 0.13 * n + 0.35


## Mitt i tävlingen: klockan i rubriken visar tiden som är kvar
func left(t: float) -> void:
	for c in get_children():
		if c is Label and c.text == Contest.clock(Contest.LENGTH):
			c.text = "%s left" % Contest.clock(t); c.uppercase = true
			c.position.x = W - 30 - c.get_minimum_size().x
