class_name PaperCard
extends PanelContainer
## Papperslappen i menyerna: svart rubrik med gul text och hård skugga, samma utseende som tävlingens tavla (ContestCard).

signal hit(i: int) ## En rad smäller fast

const PAD := 34
const TALL := 66.0

var title: Label
var right: Label
var body: VBoxContainer
var _rows: Array[Control] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var st := Style.box(Style.PAPER, Style.PAPER, 0, 14, 0); st.shadow_color = Color(0.05, 0.03, 0.10, 0.65); st.shadow_size = 2; st.shadow_offset = Vector2(12, 16)
	add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new(); v.mouse_filter = MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 0); add_child(v)
	var top := PanelContainer.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(top)
	var ts := Style.box(Style.INK, Style.INK, 0, 14, 0); ts.corner_radius_bottom_left = 0; ts.corner_radius_bottom_right = 0
	ts.content_margin_left = 30; ts.content_margin_right = 30; ts.content_margin_top = 10; ts.content_margin_bottom = 12
	top.add_theme_stylebox_override("panel", ts)
	var h := HBoxContainer.new(); top.add_child(h)
	title = Style.label("", 52, Tagg.YEL); title.uppercase = true; title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(title)
	right = Style.label("", 48, Style.PAPER); h.add_child(right)
	var m := MarginContainer.new(); m.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(m)
	for s: Array in [["left", PAD], ["right", PAD], ["top", 18], ["bottom", 26]]: m.add_theme_constant_override("margin_" + s[0], s[1])
	body = VBoxContainer.new(); body.mouse_filter = MOUSE_FILTER_IGNORE; body.add_theme_constant_override("separation", 4); m.add_child(body)


## Tom lapp med ny rubrik
func fresh(t: String, r := "", wide := 850.0) -> void:
	for c in body.get_children(): body.remove_child(c); c.queue_free()
	_rows.clear()
	title.text = t; right.text = r
	custom_minimum_size.x = wide
	visible = true
	reset_size.call_deferred() # efter att innehållet lagts in, annars blir lappen kvar i fel storlek


func note(t: String, px := 22, col := Style.INK) -> Label:
	var l := Style.label(t, px, col, Style.pen())
	body.add_child(l)
	return l


func gap(h: float) -> void:
	var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = MOUSE_FILTER_IGNORE; body.add_child(c)


## Rubrik inne på lappen
func head(t: String) -> void:
	var l := Style.label(t, 40, Tagg.HOT); l.uppercase = true
	l.add_theme_color_override("font_outline_color", Style.INK); l.add_theme_constant_override("outline_size", 12)
	body.add_child(l)


## En rad som i tävlingens tavla. hot = den rosa raden som sticker ut över kanten. Långa värden krymper så att de får plats.
func line(t: String, value: String, hot := false) -> void:
	var w := custom_minimum_size.x
	var slot := Control.new(); slot.custom_minimum_size = Vector2(0, TALL); slot.mouse_filter = MOUSE_FILTER_IGNORE; body.add_child(slot)
	var r := Control.new(); r.position = Vector2(-PAD, 0); r.size = Vector2(w, TALL); r.pivot_offset = r.size * 0.5; r.mouse_filter = MOUSE_FILTER_IGNORE
	slot.add_child(r); _rows.append(r)
	if hot:
		r.rotation = deg_to_rad(-1.0); slot.z_index = 1
		var sp := TextureRect.new(); sp.texture = PaintRow.SPLATS[1]; sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sp.mouse_filter = MOUSE_FILTER_IGNORE
		sp.size = Vector2(190, 120); sp.position = Vector2(w - 70, -28); r.add_child(sp)
		var p := Panel.new(); p.position = Vector2(-20, 0); p.size = Vector2(w + 46, TALL + 4); p.mouse_filter = MOUSE_FILTER_IGNORE; r.add_child(p)
		p.add_theme_stylebox_override("panel", Style.box(Tagg.HOT, Style.INK, 6, 10, 0))
	var a := Style.label(t, 46, Style.PAPER if hot else Style.INK); r.add_child(a); a.position = Vector2(PAD, 4)
	var room := w - PAD * 2 - a.get_minimum_size().x - 40.0
	var px := mini(46, int(46.0 * room / Style.fat().get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x))
	var b := Style.label(value, px, Tagg.YEL if hot else Style.PURPLE); r.add_child(b)
	b.position = Vector2(w - PAD - b.get_minimum_size().x, 4 + (a.get_minimum_size().y - b.get_minimum_size().y) * 0.5)
	if hot:
		for l: Label in [a, b]: l.add_theme_color_override("font_outline_color", Style.INK); l.add_theme_constant_override("outline_size", 14)


## Raderna slås upp nerifrån, den översta sist
func reveal(delay := 0.0) -> void:
	var n := _rows.size()
	for i in n:
		var r := _rows[i]; var at := delay + 0.10 * (n - 1 - i); var rot := r.rotation
		r.modulate.a = 0.0; r.scale = Vector2.ONE * 1.35; r.rotation = rot + 0.05
		var t := r.create_tween().set_parallel()
		t.tween_property(r, "modulate:a", 1.0, 0.05).set_delay(at)
		t.tween_property(r, "scale", Vector2.ONE, 0.18).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(r, "rotation", rot, 0.18).set_delay(at).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(hit.emit.bind(i)).set_delay(at)
