class_name Town
extends Node3D
## Husen, neonet, lamporna och allt annat runt gatan i Slaskköping. Bara utseende: allt man kan köra in i byggs i street.gd.

const T := preload("res://scripts/world/town_mesh.gd")
const STEP := 60.0 ## Meter gata per nät, så att det som ligger bakom kameran inte ritas
const HOT := Color("ff2f7d"); const CYAN := Color("28e0ff"); const GOLD := Color("ffc42e"); const LIME := Color("9dff3c"); const VIOL := Color("a45bff"); const WARM := Color("ff9a3c")
const WALLS := ["7a3fa0", "b8324a", "2f6fb0", "d9772b", "1f8f8a", "c94f7c", "d8a53a", "5a4bb8", "8c2f5c", "3f8f5a", "cf5a3a", "4a86c8"]
const TRIM := Color("f0dfc4"); const DARK := Color("1b1630"); const WHITE := Color("e6ecfa")
var street: Street
var field: SnowField
var rng := RandomNumberGenerator.new()
var solid_ := {}; var fine := {}; var signs := {}; var glows := {} ## Nät per bit av gatan
var b: TownMesh; var f: TownMesh; var g: TownMesh; var h: TownMesh ## Den bit som byggs just nu: stommar, detaljer, skyltar, sken
var train: Node3D
var train_t := -1.0
var train_wait := 6.0


func build(s: Street) -> void:
	street = s; field = s.field; rng.seed = 11
	_row(-1.0, [["house", {"mural": "m_rat", "tall": 2.0}], ["house", {}], ["house", {"mural": "m_duva", "tall": 5.0}], ["house", {}], ["house", {"sign": "hotell"}],
		["alley"], ["house", {"sign": "grillen", "shop": "s_korv", "mural": "m_le", "tall": 4.0}], ["house", {"shop": "s_frisor"}], ["house", {"sign": "tattoo", "shop": ""}], ["house", {"shop": "s_skor", "sign": "oppet"}], ["alley"], ["house", {"sign": "disko", "mural": "m_nave", "tall": 4.0}],
		["house", {"shop": "s_kond"}], ["house", {"sign": "kebab", "shop": "s_tobak"}], ["house", {"sign": "hagel", "shop": ""}], ["alley"], ["house", {"mural": "m_ol", "tall": 3.0, "shop": "s_blom"}], ["house", {"sign": "casino", "shop": ""}], ["house", {"shop": "s_begr"}]])
	_row(1.0, [["phus"], ["house", {"sign": "video", "shop": "s_radio"}], ["house", {}], ["alley"], ["house", {"mural": "m_hagel", "tall": 4.0}], ["house", {"shop": "s_tvatt"}], ["house", {}], ["house", {"shop": "s_las"}],
		["house", {"sign": "folkol", "shop": "", "mural": "m_le", "tall": 4.0}], ["house", {"shop": "s_optik"}], ["alley"], ["house", {"sign": "slask", "shop": "", "mural": "m_plog", "tall": 3.0}], ["house", {"shop": "s_tand"}], ["house", {"sign": "pizza", "shop": ""}],
		["house", {"shop": "s_blom"}], ["house", {"sign": "duvan", "shop": ""}], ["alley"], ["house", {"sign": "solarium", "shop": "s_tobak", "mural": "m_rat", "tall": 4.0}], ["house", {"sign": "kiosk", "shop": "s_livs"}], ["house", {"sign": "bowling", "shop": ""}]])
	_far()
	_lamps()
	_wires()
	_ledges()
	_strings()
	_square()
	_bridge()
	_harbour()
	_roof()
	_banks()
	for k: int in solid_: solid_[k].commit(self, Street.town_material("town"), true)
	for k: int in fine: fine[k].commit(self, Street.town_material("town"))
	for k: int in signs: signs[k].commit(self, Street.town_material("town_sign"))
	for k: int in glows: glows[k].commit(self, Street.town_material("town_glow"))
	_snowfall()


func use(s: float) -> void:
	var k := int(floor(s / STEP))
	if not solid_.has(k): solid_[k] = TownMesh.new(); fine[k] = TownMesh.new(); signs[k] = TownMesh.new(); glows[k] = TownMesh.new()
	b = solid_[k]; f = fine[k]; g = signs[k]; h = glows[k]


func frame(t: Transform3D) -> void:
	b.at = t; f.at = t; g.at = t; h.at = t


## Ram med z ut från fasaden och x åt höger, i punkten p
func face(p: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out.normalized()), p)


func light(p: Vector3, col: Color, r: float, e: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col; l.omni_range = r; l.light_energy = e * 0.30; l.omni_attenuation = 0.5; l.light_specular = 0.6
	l.distance_fade_enabled = true; l.distance_fade_begin = 95.0; l.distance_fade_length = 30.0
	add_child(l); l.position = p


## En sida av gatan, uppifrån och ner. Listan säger vad som ska stå där, sedan fylls resten på med vanliga hus.
func _row(side: float, list: Array) -> void:
	var s := 34.6; var i := 0; var last := -1
	while s < 575.0:
		if side > 0.0 and s > 500.0: break # här öppnar sig hamnen
		if s > 388.0 and s < 398.0: s = 407.0; continue # järnvägen går här
		var kind: String = "house"; var d := {}; var l := rng.randf_range(8.0, 11.5)
		if side < 0.0 and absf(s - 98.0) < 0.1: kind = "school"; l = 27.0
		elif side < 0.0 and absf(s - 328.0) < 0.1: kind = "townhall"; l = 21.0
		elif s > 470.0:
			kind = "ware"; l = rng.randf_range(15.0, 20.0)
			if s < 488.0: d = {"sign": "hamnen"}
		else:
			if i < list.size(): kind = list[i][0]; d = list[i][1] if list[i].size() > 1 else {}
			i += 1
			if absf(s - 407.0) < 0.1: kind = "house"; d = {"mural": "m_duva" if side < 0.0 else "m_hagel", "tall": 2.0}
			if kind == "alley": l = 5.5
			elif kind == "phus": l = 22.0
			for stop: float in ([98.0, 328.0, 389.0] if side < 0.0 else [389.0]): # raden ska ta slut precis där skolan, rådhuset och bron börjar
				if s < stop and s + l > stop - 7.0: l = stop - s
		use(s)
		var a := street.edge(s, side, 0.4); var e := street.edge(s + l, side, 0.4)
		var along := (e - a); along.y = 0.0
		var out := along.cross(Vector3.UP).normalized() * (1.0 if along.cross(Vector3.UP).x * side < 0.0 else -1.0)
		var o := a if side < 0.0 else e # nedre vänstra hörnet
		o.y = a.y + 0.2
		frame(face(o, out))
		var up := side > 0.0 # sant: uppför är åt höger
		var w := along.length()
		match kind:
			"alley": _alley(w, up, side, s)
			"school": _school(w)
			"townhall": _townhall(w)
			"phus": _phus(w, up)
			"ware": _ware(w, up, d)
			_:
				var ci := rng.randi() % WALLS.size()
				if ci == last: ci = (ci + 3) % WALLS.size()
				last = ci
				_house(w, up, Color(WALLS[ci]), d)
		s += l


## Ett fönster med karm, spröjs, bleck och snö. Vänster kant x, underkant y.
func _window(x: float, y: float, w: float, t: float, trim: Color, lit: float, style := 0) -> void:
	var sd := rng.randf()
	f.quad(Vector3(x, y, 0.03), Vector3(x + w, y, 0.03), Vector3(x + w, y + t, 0.03), Vector3(x, y + t, 0.03), Color(1, 1, 1, 0.3 if rng.randf() < lit else 0.0), T.GLASS, sd)
	var k := 0.13; var z := 0.13
	f.box(Vector3(x - k, y, 0), Vector3(x, y + t, z), trim, 0, 0, "but"); f.box(Vector3(x + w, y, 0), Vector3(x + w + k, y + t, z), trim, 0, 0, "but")
	f.box(Vector3(x - k, y + t, 0), Vector3(x + w + k, y + t + k, z), trim, 0, 0, "b")
	f.box(Vector3(x - 0.22, y - 0.14, 0), Vector3(x + w + 0.22, y, 0.26), trim, 0, 0, "b")
	f.box(Vector3(x - 0.16, y, 0.03), Vector3(x + w + 0.16, y + rng.randf_range(0.08, 0.17), 0.24), WHITE, T.SNOW, 0, "bu")
	f.box(Vector3(x + w * 0.5 - 0.035, y, 0), Vector3(x + w * 0.5 + 0.035, y + t, 0.08), trim, 0, 0, "but")
	if style != 1: f.box(Vector3(x, y + t * 0.62 - 0.03, 0), Vector3(x + w, y + t * 0.62 + 0.03, 0.08), trim, 0, 0, "bs")
	if style == 2: # fönsterluckor
		var lu := trim.darkened(0.55)
		for q: float in [x - k - 0.52, x + w + k]: f.box(Vector3(q, y, 0), Vector3(q + 0.5, y + t, 0.09), lu, T.WOOD, 0, "b")
	elif style == 3: # överstycke med snö
		f.box(Vector3(x - 0.25, y + t + k, 0), Vector3(x + w + 0.25, y + t + k + 0.16, 0.30), trim, 0, 0, "b")
		f.box(Vector3(x - 0.22, y + t + k + 0.16, 0), Vector3(x + w + 0.22, y + t + k + 0.27, 0.27), WHITE, T.SNOW, 0, "bu")


func _icicles(x0: float, x1: float, y: float, z: float, tight := 1.0) -> void:
	var x := x0 + 0.1
	while x < x1:
		var l := rng.randf_range(0.12, 0.75) * (1.0 if rng.randf() < 0.8 else 1.5)
		f.cyl(Vector3(x, y, z), 0.055, 0.0, -l, 4, Color(0.62, 0.80, 1.0, 0.09)); x += rng.randf_range(0.14, 0.75) * tight


## Snötäcke med mjuk kant: två lager, det övre smalare
func _snowcap(a: Vector3, e: Vector3, t := 0.35) -> void:
	b.box(a, e + Vector3.UP * t * 0.65, WHITE, T.SNOW)
	b.box(a + Vector3(0.18, t * 0.65, 0.18), e + Vector3(-0.18, t, -0.18), WHITE, T.SNOW, 0, "u")


func _neon(id: String, x: float, y: float, w: float) -> void:
	## Skylten sticker ut från väggen så att den syns när man kommer åkande
	var as_ := TownMesh.aspect(id); var t := w / as_
	var keep := g.at; var fr := f.at
	f.beam(Vector3(x, y + t * 0.32, 0), Vector3(x, y + t * 0.32, 0.5), 0.05, DARK); f.beam(Vector3(x, y - t * 0.32, 0), Vector3(x, y - t * 0.32, 0.5), 0.05, DARK)
	f.box(Vector3(x - 0.13, y - t * 0.5 + 0.05, 0.42), Vector3(x + 0.13, y + t * 0.5 - 0.05, 0.40 + w - 0.06), DARK)
	f.box(Vector3(x - 0.17, y + t * 0.5 - 0.05, 0.45), Vector3(x + 0.17, y + t * 0.5 + 0.13, 0.36 + w), WHITE, T.SNOW, 0, "u")
	var c := Vector3(x, y, 0.40 + w * 0.5)
	for sg: float in [-1.0, 1.0]:
		g.at = keep * Transform3D(Basis(Vector3(0, 0, -sg), Vector3.UP, Vector3(sg, 0, 0)), c + Vector3(sg * 0.15, 0, 0))
		g.pic(id, Vector3.ZERO, w, 1.7, rng.randf() if rng.randf() < 0.35 else 0.0)
	g.at = keep
	var col: Color = {"grillen": HOT, "folkol": CYAN, "slask": LIME, "hotell": HOT, "duvan": VIOL, "kiosk": GOLD, "pizza": WARM, "kebab": WARM, "solarium": WARM, "video": CYAN, "tattoo": HOT, "bowling": CYAN, "phus": CYAN, "hamnen": CYAN, "disko": VIOL, "hagel": CYAN, "oppet": HOT, "casino": GOLD}.get(id, HOT)
	h.glow(c, Vector2(w * 0.85 + 0.6, t * 0.5 + w * 0.55), Color(col, 0.42))
	if w > 2.0: light(fr * (c + Vector3(0, -t * 0.5 - 0.4, 0.8)), col, 11.0, 3.2)


func _mural(id: String, side_x: float, up: bool, y0: float, y1: float, d: float) -> void:
	## På gaveln som syns uppifrån gatan
	var as_ := TownMesh.aspect(id); var w := minf(d - 0.6, (y1 - y0 - 0.4) * as_)
	var keep := g.at; var sg := 1.0 if up else -1.0
	g.at = keep * Transform3D(Basis(Vector3(0, 0, -sg), Vector3.UP, Vector3(sg, 0, 0)), Vector3(side_x + sg * 0.03, y1 - 0.2 - w / as_ * 0.5, -0.3 - w * 0.5))
	g.pic(id, Vector3.ZERO, w, 0.55)
	g.at = keep


func _shop(w: float, up: bool, id: String, col: Color) -> void:
	var lit: Color = [Color("ffb347"), Color("ffd27a"), Color("ff8f5a"), Color("9fe8ff"), Color("ffa0c8")][rng.randi() % 5]
	var door := w - 1.75 if up else 0.55 # dörren i den ände där marken är högst
	var x0 := 0.55 if up else 2.1; var x1 := w - 2.1 if up else w - 0.55
	var base := Color(col).darkened(0.45)
	f.box(Vector3(0.1, -4, 0), Vector3(w - 0.1, 0.55, 0.12), base, 0, 0, "bu"); f.box(Vector3(0.1, 2.95, 0), Vector3(w - 0.1, 3.75, 0.16), base, 0, 0, "b")
	f.quad(Vector3(x0, 0.55, 0.05), Vector3(x1, 0.55, 0.05), Vector3(x1, 2.95, 0.05), Vector3(x0, 2.95, 0.05), Color(lit, 0.27), T.SHOP, rng.randf(), Rect2(0, 0, (x1 - x0) / 2.4, 1))
	var k := maxi(1, int((x1 - x0) / 2.0))
	for i in k + 1: f.box(Vector3(lerpf(x0, x1, float(i) / k) - 0.06, 0.55, 0), Vector3(lerpf(x0, x1, float(i) / k) + 0.06, 2.95, 0.15), TRIM, 0, 0, "but")
	f.box(Vector3(x0 - 0.1, 0.45, 0), Vector3(x1 + 0.1, 0.58, 0.28), TRIM, 0, 0, "b"); f.box(Vector3(x0, 0.58, 0.05), Vector3(x1, 0.72, 0.26), WHITE, T.SNOW, 0, "bu")
	_door(door, Color(lit), TRIM)
	if id != "":
		var sw := minf(w - 1.0, 0.72 * TownMesh.aspect(id) * 1.15); g.pic(id, Vector3(w * 0.5, 3.36, 0.18), sw, 0.95)
	var ac: Color = [HOT, CYAN.darkened(0.3), Color("e2541f"), Color("2c9c4f"), VIOL][rng.randi() % 5] # markis
	var z1 := 1.15
	f.quad(Vector3(x0 - 0.2, 2.45, z1), Vector3(x1 + 0.2, 2.45, z1), Vector3(x1 + 0.2, 2.98, 0.17), Vector3(x0 - 0.2, 2.98, 0.17), ac, T.AWNING, 0, Rect2(0, 0, x1 - x0 + 0.4, 1))
	f.quad(Vector3(x1 + 0.2, 2.45, z1 - 0.01), Vector3(x0 - 0.2, 2.45, z1 - 0.01), Vector3(x0 - 0.2, 2.96, 0.16), Vector3(x1 + 0.2, 2.96, 0.16), ac.darkened(0.5), T.AWNING, 0, Rect2(0, 0, x1 - x0 + 0.4, 1))
	f.box(Vector3(x0 - 0.2, 2.22, z1 - 0.03), Vector3(x1 + 0.2, 2.46, z1), ac, T.AWNING, 0, "u")
	f.quad(Vector3(x0 - 0.1, 2.68, 0.80), Vector3(x1 + 0.1, 2.68, 0.80), Vector3(x1 + 0.1, 3.10, 0.17), Vector3(x0 - 0.1, 3.10, 0.17), WHITE, T.SNOW)
	f.box(Vector3(x0 - 0.1, 2.60, 0.72), Vector3(x1 + 0.1, 2.72, 0.84), WHITE, T.SNOW, 0, "b")
	h.glow(Vector3((x0 + x1) * 0.5, 1.6, 0.5), Vector2((x1 - x0) * 0.75, 2.4), Color(lit, 0.26))
	light(f.at * Vector3((x0 + x1) * 0.5, 1.7, 1.6), lit.lerp(WARM, 0.4), 7.0, 1.9)


func _door(x: float, lit: Color, trim: Color) -> void:
	f.box(Vector3(x - 0.14, -0.1, 0), Vector3(x + 1.24, 2.5, 0.12), trim, 0, 0, "b")
	f.box(Vector3(x, -0.05, 0.05), Vector3(x + 1.1, 2.1, 0.17), Color("5c2438"), T.WOOD, 0, "b")
	f.quad(Vector3(x + 0.25, 1.05, 0.18), Vector3(x + 0.85, 1.05, 0.18), Vector3(x + 0.85, 1.85, 0.18), Vector3(x + 0.25, 1.85, 0.18), Color(1, 1, 1, 0.3), T.GLASS, 0.31)
	f.quad(Vector3(x + 0.05, 2.15, 0.13), Vector3(x + 1.05, 2.15, 0.13), Vector3(x + 1.05, 2.42, 0.13), Vector3(x + 0.05, 2.42, 0.13), Color(lit, 0.3))
	f.box(Vector3(x - 0.2, -3, 0), Vector3(x + 1.3, -0.12, 0.34), Color("6d6480")); f.box(Vector3(x - 0.2, -0.12, 0), Vector3(x + 1.3, 0.0, 0.34), WHITE, T.SNOW, 0, "u")


func _house(w: float, up: bool, col: Color, d: Dictionary) -> void:
	var shop: bool = d.has("shop")
	var floors := rng.randi_range(2, 3) + (1 if shop else 0)
	var fh := rng.randf_range(2.9, 3.3); var y0 := 3.95 if shop else 0.0
	var tall := y0 + (floors - (1 if shop else 0)) * fh + 0.5 + float(d.get("tall", 0.0)); var dep := 10.0
	var pat: int = [T.BRICK, T.PLASTER, T.WOOD, T.BRICK][rng.randi() % 4]
	var sd := rng.randf(); var trim: Color = [TRIM, TRIM, Color("d9c9f0"), Color("2a2146")][rng.randi() % 4]
	b.box(Vector3(0, -11, -dep), Vector3(w, tall, 0), col, pat, sd, "ut")
	f.box(Vector3(-0.02, -6, 0), Vector3(w + 0.02, 0.35, 0.10), Color("4b4266"), T.PLASTER, sd, "bu") # sockel
	for x: float in [0.0, w - 0.34]: f.box(Vector3(x, 0.35, 0), Vector3(x + 0.34, tall, 0.09), trim if pat != T.BRICK else col.lightened(0.18), 0, 0, "bu") # hörn
	if shop: _shop(w, up, d.shop, col); f.box(Vector3(-0.05, 3.75, 0), Vector3(w + 0.05, 3.95, 0.24), trim, 0, 0, "b"); f.box(Vector3(0, 3.95, 0), Vector3(w, 4.07, 0.21), WHITE, T.SNOW, 0, "bu")
	# fönster
	var ww := rng.randf_range(1.0, 1.35); var wt := rng.randf_range(1.5, 1.9); var style := rng.randi() % 4
	var k := maxi(2, int((w - 0.9) / (ww + (1.75 if style == 2 else 1.05)))); var pitch := (w - 0.7) / k
	var y := y0; var bal := rng.randi() % 3 if rng.randf() < 0.4 else -1
	while y + fh < tall + 0.4:
		for i in k:
			var cx := 0.35 + pitch * (i + 0.5)
			if y == 0.0 and not shop and i == (k - 1 if up else 0): _door(cx - 0.55, WARM, trim); continue
			_window(cx - ww * 0.5, y + 0.85, ww, wt, trim, 0.60, style)
			if i == bal and y > y0 + 1.0: _balcony(cx - 1.1, y + 0.55, 2.2)
		y += fh
	# tak
	var roof := rng.randi() % 4
	if d.has("tall") and roof == 1: roof = 0
	b.box(Vector3(-0.12, tall - 0.35, -dep - 0.1), Vector3(w + 0.12, tall, 0.34), trim, 0, 0, "") # takfot
	f.box(Vector3(-0.06, tall - 0.62, 0), Vector3(w + 0.06, tall - 0.35, 0.18), trim.darkened(0.25), 0, 0, "b")
	if roof == 1: _gable(w, tall, dep, col, pat, sd, trim)
	elif roof == 2: _mansard(w, tall, dep, trim)
	else:
		if roof == 3: # trappgavel som skylt mot gatan
			var m := w * 0.5
			for i in 3: b.box(Vector3(m - w * (0.36 - i * 0.11), tall + i * 0.75, -0.5), Vector3(m + w * (0.36 - i * 0.11), tall + (i + 1) * 0.75, 0.05), col, pat, sd, "u")
			for i in 3: _snowcap(Vector3(m - w * (0.36 - i * 0.11) - 0.06, tall + (i + 1) * 0.75, -0.56), Vector3(m + w * (0.36 - i * 0.11) + 0.06, tall + (i + 1) * 0.75, 0.12), 0.2)
			_window(m - 0.45, tall + 0.35, 0.9, 1.1, trim, 0.7)
		_snowcap(Vector3(-0.16, tall, -dep - 0.1), Vector3(w + 0.16, tall, 0.42), rng.randf_range(0.34, 0.6))
		_icicles(0.0, w, tall + 0.02, 0.38)
	_stuff_on_roof(w, tall if roof != 1 else tall + 1.0, dep)
	if d.has("mural"): _mural(d.mural, w if up else 0.0, up, 0.5, tall - 0.5, dep)
	if d.has("sign"):
		var id: String = d.sign; var as_ := TownMesh.aspect(id); var sw := 3.9 if as_ > 1.5 else 1.75
		if id == "oppet": sw = 2.0
		_neon(id, w - 0.5 if up else 0.5, maxf(5.9, 4.4 + sw / as_ * 0.5) + rng.randf_range(0.0, 0.9), sw)
	# affischer och klotter vid marken
	if not shop and rng.randf() < 0.75: g.pic("graf_%d" % (rng.randi() % 6), Vector3(w * rng.randf_range(0.42, 0.55), 0.35, 0.12), rng.randf_range(2.2, 3.4), 0.25)
	if rng.randf() < 0.5:
		var ps := ["p_gig", "p_ratta", "p_lift", "p_plog", "p_grin", "p_ol"]; var px := 0.7 if up else w - 1.6
		for i in rng.randi_range(1, 2): g.pic(ps[rng.randi() % 6], Vector3(px + i * 0.8, 1.25 + rng.randf_range(-0.1, 0.1), 0.14), 0.72, 0.3)
	var pipe := 0.18 if up else w - 0.18 # stuprör
	f.beam(Vector3(pipe, -3, 0.17), Vector3(pipe, tall - 0.4, 0.17), 0.06, trim.darkened(0.5))


func _balcony(x: float, y: float, w: float) -> void:
	f.box(Vector3(x, y, 0), Vector3(x + w, y + 0.14, 0.75), DARK.lightened(0.15)); f.box(Vector3(x, y + 0.14, 0.05), Vector3(x + w, y + 0.24, 0.72), WHITE, T.SNOW, 0, "u")
	f.box(Vector3(x, y + 0.95, 0.68), Vector3(x + w, y + 1.02, 0.75), DARK)
	for i in 9: f.box(Vector3(x + w * i / 8.0 - 0.02, y + 0.14, 0.69), Vector3(x + w * i / 8.0 + 0.02, y + 0.97, 0.73), DARK, 0, 0, "but")


func _gable(w: float, y: float, dep: float, col: Color, pat: int, sd: float, trim: Color) -> void:
	var m := w * 0.5; var t := w * 0.62
	b.tri(Vector3(0, y, 0), Vector3(w, y, 0), Vector3(m, y + t, 0), col, pat, sd); b.tri(Vector3(w, y, -dep), Vector3(0, y, -dep), Vector3(m, y + t, -dep), col, pat, sd)
	var o := 0.45; var lx := Vector3(-0.35, y - 0.25, o); var rx := Vector3(w + 0.35, y - 0.25, o); var top := Vector3(m, y + t + 0.25, o); var back := Vector3(0, 0, -dep - o - 0.2); var th := Vector3(0, 0.42, 0)
	for q: Array in [[lx, top], [top, rx]]:
		b.quad(q[0] + th, q[1] + th, q[1] + th + back, q[0] + th + back, WHITE, T.SNOW); b.quad(q[0] + back, q[1] + back, q[1], q[0], trim.darkened(0.4))
		b.quad(q[0] + Vector3(0, 0.12, 0), q[1] + Vector3(0, 0.12, 0), q[1] + th, q[0] + th, WHITE, T.SNOW); b.quad(q[0], q[1], q[1] + Vector3(0, 0.12, 0), q[0] + Vector3(0, 0.12, 0), trim)
	b.quad(lx + back, lx, lx + th, lx + th + back, WHITE, T.SNOW); b.quad(rx, rx + back, rx + back + th, rx + th, WHITE, T.SNOW)
	_window(m - 0.55, y + t * 0.18, 1.1, 1.35, trim, 0.8)
	for i in int(w * 1.5):
		var k := rng.randf(); var x := lerpf(-0.3, w + 0.3, k); var yy := y - 0.2 + (t + 0.5) * (1.0 - absf(k - 0.5) * 2.0) - 0.05
		f.cyl(Vector3(x, yy, o - 0.05), 0.05, 0.0, -rng.randf_range(0.15, 0.6), 4, Color(0.62, 0.80, 1.0, 0.09))


func _mansard(w: float, y: float, dep: float, trim: Color) -> void:
	var t := 2.7; var z := -1.3; var col := Color("4a3f8c")
	b.quad(Vector3(0, y, 0.2), Vector3(w, y, 0.2), Vector3(w, y + t, z), Vector3(0, y + t, z), col, T.TILES, 0, Rect2(0, 0, w, 3.0))
	b.quad(Vector3(w, y, 0.2), Vector3(w, y, -dep), Vector3(w, y + t, -dep), Vector3(w, y + t, z), col, T.TILES, 0, Rect2(0, 0, dep, 3.0)); b.quad(Vector3(0, y, -dep), Vector3(0, y, 0.2), Vector3(0, y + t, z), Vector3(0, y + t, -dep), col, T.TILES, 0, Rect2(0, 0, dep, 3.0))
	_snowcap(Vector3(-0.1, y + t, -dep), Vector3(w + 0.1, y + t, z + 0.2), 0.45)
	f.box(Vector3(0, y, 0), Vector3(w, y + 0.22, 0.4), WHITE, T.SNOW, 0, "u"); _icicles(0.0, w, y + 0.02, 0.36)
	var k := maxi(1, int(w / 3.2)); var keep := f.at
	for i in k:
		var x := w * (i + 0.5) / k
		b.box(Vector3(x - 0.8, y + 0.3, -1.4), Vector3(x + 0.8, y + 2.2, -0.05), trim, 0, 0, "u"); _snowcap(Vector3(x - 0.95, y + 2.2, -1.5), Vector3(x + 0.95, y + 2.2, 0.1), 0.32)
		f.at = keep * Transform3D(Basis(), Vector3(0, 0, -0.05)); _window(x - 0.5, y + 0.6, 1.0, 1.3, trim, 0.7); f.at = keep


func _stuff_on_roof(w: float, y: float, dep: float) -> void:
	for i in rng.randi_range(1, 2): # skorsten
		var x := rng.randf_range(0.8, w - 1.6); var z := rng.randf_range(-dep * 0.6, -2.6); var t := rng.randf_range(1.8, 3.2)
		b.box(Vector3(x, y, z - 0.7), Vector3(x + 0.95, y + t, z), Color("9c3f3a"), T.BRICK, rng.randf(), "u"); b.box(Vector3(x - 0.1, y + t, z - 0.8), Vector3(x + 1.05, y + t + 0.16, z + 0.1), Color("5a4a66"))
		_snowcap(Vector3(x - 0.08, y + t + 0.16, z - 0.78), Vector3(x + 1.03, y + t + 0.16, z + 0.08), 0.22)
	if rng.randf() < 0.45: # antenn
		var x := rng.randf_range(1.0, w - 1.0); var p := Vector3(x, y, -2.0)
		f.beam(p, p + Vector3.UP * 3.4, 0.035, DARK)
		for i in 4: f.beam(p + Vector3(-0.7 + i * 0.1, 2.4 + i * 0.28, 0), p + Vector3(0.7 - i * 0.1, 2.4 + i * 0.28, 0), 0.025, DARK)


## Gränd: ett hus längst in, och en snöig bil, container eller tvättlinor
func _alley(w: float, up: bool, side: float, s: float) -> void:
	var gy := street.edge(s + w * 0.5, side, 3.0).y - f.at.origin.y - 0.1
	b.box(Vector3(-4, -9, -15), Vector3(w + 4, rng.randf_range(9.0, 14.0), -7.0), Color(WALLS[rng.randi() % WALLS.size()]).darkened(0.25), T.BRICK, rng.randf(), "u")
	var keep := f.at; f.at = keep * Transform3D(Basis(), Vector3(0, 0, -7.0))
	for i in 3: for j in 2: _window(0.7 + j * 2.4, 2.0 + i * 3.0, 1.2, 1.7, TRIM, 0.75, 3)
	f.at = keep
	b.box(Vector3(-0.5, gy - 3.0, -7.0), Vector3(w + 0.5, gy + 0.05, 0.3), WHITE, T.SNOW) # marken i gränden
	if rng.randf() < 0.65: _car(Vector3(w * 0.5, gy + 0.05, -3.4), 0.12, [HOT, CYAN.darkened(0.25), GOLD, Color("c8482a"), LIME.darkened(0.3)][rng.randi() % 5])
	else:
		b.box(Vector3(0.6, gy, -3.6), Vector3(3.2, gy + 1.35, -2.0), Color("1f7f6a"), T.METAL); _snowcap(Vector3(0.5, gy + 1.35, -3.7), Vector3(3.3, gy + 1.35, -1.9), 0.3); g.pic("graf_1", Vector3(1.9, gy + 0.7, -1.98), 1.9, 0.3)
	for i in 3: # tvätt mellan husen
		var y := 5.0 + i * 1.8; var z := -1.5 - i * 1.4; f.beam(Vector3(0, y, z), Vector3(w, y - 0.1, z), 0.02, DARK)
		for j in 4:
			var x := 0.7 + j * 1.15; var c := Color(WALLS[rng.randi() % WALLS.size()]).lightened(0.35)
			f.box(Vector3(x, y - rng.randf_range(0.7, 1.1), z - 0.02), Vector3(x + 0.7, y - 0.03, z + 0.02), c)
	light(f.at * Vector3(w * 0.5, 3.6, -3.0), [WARM, HOT, CYAN][rng.randi() % 3], 9.0, 2.6)


func _car(p: Vector3, yaw: float, col: Color) -> void:
	var k0 := b.at; var k1 := f.at; var k2 := h.at
	var t := Transform3D(Basis(Vector3.UP, yaw), p); b.at = k0 * t; f.at = k1 * t; h.at = k2 * t
	b.box(Vector3(-0.85, 0.32, -2.05), Vector3(0.85, 0.92, 2.05), col); b.box(Vector3(-0.74, 0.92, -1.35), Vector3(0.74, 1.45, 0.75), col.darkened(0.15))
	f.quad(Vector3(-0.66, 0.95, 0.77), Vector3(0.66, 0.95, 0.77), Vector3(0.62, 1.38, 0.77), Vector3(-0.62, 1.38, 0.77), Color(1, 1, 1, 0), T.GLASS, 0.4)
	for sg: float in [-1.0, 1.0]:
		f.box(Vector3(sg * 0.75 - 0.01 * sg - 0.01, 0.97, -1.2), Vector3(sg * 0.75 + 0.01, 1.36, 0.6), Color("0c0d2a"))
		for z: float in [-1.3, 1.3]: b.box(Vector3(sg * 0.86 - 0.12, 0.0, z - 0.34), Vector3(sg * 0.86 + 0.10, 0.62, z + 0.34), DARK)
		f.gem(Vector3(sg * 0.58, 0.68, 2.07), 0.15, Color(1.0, 0.9, 0.6, 0.35))
	f.box(Vector3(-0.3, 0.45, 2.05), Vector3(0.3, 0.60, 2.09), TRIM)
	b.box(Vector3(-0.80, 1.45, -1.42), Vector3(0.80, 1.72, 0.82), WHITE, T.SNOW); b.box(Vector3(-0.82, 0.92, 0.80), Vector3(0.82, 1.07, 2.0), WHITE, T.SNOW); b.box(Vector3(-0.82, 0.92, -2.0), Vector3(0.82, 1.09, -1.36), WHITE, T.SNOW)
	b.at = k0; f.at = k1; h.at = k2


func _school(w: float) -> void:
	var col := Color("d8a53a"); var tall := 10.5; var sd := 0.3
	b.box(Vector3(0, -13, -10), Vector3(w, tall, 0), col, T.BRICK, sd, "ut"); f.box(Vector3(0, -9, 0), Vector3(w, 0.4, 0.14), Color("6d6480"), T.PLASTER, 0, "bu")
	b.box(Vector3(-0.2, tall - 0.4, -10.2), Vector3(w + 0.2, tall, 0.4), TRIM); _snowcap(Vector3(-0.25, tall, -10.2), Vector3(w + 0.25, tall, 0.5), 0.5); _icicles(0, w, tall, 0.45)
	var m := w * 0.36
	b.box(Vector3(m - 3.6, -13, -1), Vector3(m + 3.6, tall + 2.2, 0.35), col.lightened(0.12), T.BRICK, 0.7, "bu"); b.box(Vector3(m - 3.9, tall + 2.2, -1.2), Vector3(m + 3.9, tall + 2.5, 0.65), TRIM); _snowcap(Vector3(m - 3.9, tall + 2.5, -1.2), Vector3(m + 3.9, tall + 2.5, 0.65), 0.4)
	for i in 3:
		var y := 0.9 + i * 3.2; var x := 0.7
		while x < w - 2.2:
			if absf(x + 0.9 - m) > 4.6: _window(x, y, 1.8, 2.0, TRIM, 0.55, 3)
			x += 2.6
	var keep := f.at; f.at = keep * Transform3D(Basis(), Vector3(0, 0, 0.35))
	for i in 2: for j in 3: _window(m - 2.9 + j * 2.1, 4.2 + i * 3.1, 1.5, 1.9, TRIM, 0.8, 3)
	_door(m - 1.2, WARM, TRIM); _door(m + 0.1, WARM, TRIM); f.at = keep
	g.pic("s_skola", Vector3(m, 3.45, 0.52), 6.4, 0.8); g.pic("klocka", Vector3(m, tall + 1.2, 0.40), 1.7, 1.0)
	g.pic("graf_5", Vector3(w * 0.66, -1.3, 0.17), 5.2, 0.35); g.pic("graf_0", Vector3(w * 0.88, -2.0, 0.17), 5.6, 0.35)
	light(f.at * Vector3(m, 3.4, 2.2), WARM, 10.0, 3.0)
	f.beam(Vector3(m, tall + 2.5, -0.4), Vector3(m, tall + 8.0, -0.4), 0.05, TRIM); f.quad(Vector3(m + 0.05, tall + 6.3, -0.4), Vector3(m + 2.3, tall + 6.0, -0.4), Vector3(m + 2.3, tall + 7.4, -0.4), Vector3(m + 0.05, tall + 7.7, -0.4), HOT)


## Parkeringshuset till höger: öppna våningsplan med lysrör, bilar och en stor skylt
func _phus(w: float, up: bool) -> void:
	var col := Color("8f8aa6"); var fh := 3.1
	for i in 4:
		var y := i * fh - 3.1
		b.box(Vector3(0, y - 0.35, -10), Vector3(w, y, 0), col, T.PLASTER, 0.2); b.box(Vector3(0, y, -0.25), Vector3(w, y + 0.95, 0), col.lightened(0.08), T.PLASTER, 0.4, "u")
		f.box(Vector3(0, y + 0.95, -0.28), Vector3(w, y + 1.05, 0.03), WHITE, T.SNOW, 0, "u")
		f.quad(Vector3(0, y, -9.5), Vector3(w, y, -9.5), Vector3(w, y + fh - 0.35, -9.5), Vector3(0, y + fh - 0.35, -9.5), Color(0.42, 0.40, 0.50, 0.10))
		for j in 4: f.box(Vector3(2.0 + j * 5.2, y + fh - 0.50, -4.0), Vector3(4.6 + j * 5.2, y + fh - 0.40, -3.7), Color(0.85, 1.0, 0.85, 0.42))
		if i > 0: for j in 4: if rng.randf() < 0.8: _car(Vector3(2.6 + j * 5.2 + rng.randf_range(-0.4, 0.4), y, -3.2), 0.0, [HOT, CYAN.darkened(0.25), GOLD, Color("c8482a"), VIOL][rng.randi() % 5])
	for j in 5: b.box(Vector3(j * (w - 0.6) / 4.0, -13, -0.6), Vector3(j * (w - 0.6) / 4.0 + 0.6, fh * 3.0 + 1.0, 0.05), col.darkened(0.12), T.PLASTER, 0.1, "u")
	var top := fh * 3.0 + 1.0
	_snowcap(Vector3(-0.1, top, -10), Vector3(w + 0.1, top, 0.15), 0.4); _icicles(0, w, top, 0.1)
	b.box(Vector3(0, -13, -10), Vector3(w, top, -9.6), col.darkened(0.3), T.PLASTER, 0.5, "u")
	_neon("phus", w - 0.6 if up else 0.6, 7.2, 3.4)
	light(f.at * Vector3(w * 0.5, 1.6, 0.8), Color(0.75, 1.0, 0.85), 9.0, 1.6)


## Rådhuset med klocktornet
func _townhall(w: float) -> void:
	var col := Color("b8324a"); var tall := 12.0
	b.box(Vector3(0, -8, -10), Vector3(w, tall, 0), col, T.BRICK, 0.6, "ut"); f.box(Vector3(0, -5, 0), Vector3(w, 0.5, 0.16), Color("6d6480"), T.PLASTER, 0, "bu")
	b.box(Vector3(-0.2, tall - 0.4, -10.2), Vector3(w + 0.2, tall, 0.4), TRIM); _snowcap(Vector3(-0.25, tall, -10.2), Vector3(w + 0.25, tall, 0.5), 0.5); _icicles(0, w, tall, 0.45)
	var tx := 1.0; var tw := 5.4; var th := 25.0
	for i in 3:
		var x := 7.2; var y := 1.0 + i * 3.6
		while x < w - 1.6: _window(x, y, 1.4, 2.3, TRIM, 0.72, 3); x += 2.5
	b.box(Vector3(tx, -8, -5.4), Vector3(tx + tw, th, 0.5), col.lightened(0.06), T.BRICK, 0.2, "u")
	for y: float in [12.0, 18.6, 24.4]: b.box(Vector3(tx - 0.2, y, -5.6), Vector3(tx + tw + 0.2, y + 0.4, 0.7), TRIM); f.box(Vector3(tx - 0.15, y + 0.4, 0.5), Vector3(tx + tw + 0.15, y + 0.55, 0.68), WHITE, T.SNOW)
	var keep := f.at; var kg := g.at; f.at = keep * Transform3D(Basis(), Vector3(0, 0, 0.5))
	_window(tx + 1.0, 8.0, 1.2, 2.4, TRIM, 1.0, 3); _window(tx + 3.2, 8.0, 1.2, 2.4, TRIM, 1.0, 3); _window(tx + 1.0, 13.6, 1.2, 2.4, TRIM, 1.0, 3); _window(tx + 3.2, 13.6, 1.2, 2.4, TRIM, 1.0, 3)
	_door(tx + 2.1, WARM, TRIM); f.at = keep
	g.pic("klocka", Vector3(tx + tw * 0.5, 21.6, 0.54), 4.2, 1.25)
	for sg: float in [-1.0, 1.0]: # urtavlor åt sidorna så att den syns uppifrån gatan
		g.at = kg * Transform3D(Basis(Vector3(0, 0, -sg), Vector3.UP, Vector3(sg, 0, 0)), Vector3(tx + tw * 0.5 + sg * (tw * 0.5 + 0.04), 21.6, -2.45)); g.pic("klocka", Vector3.ZERO, 4.2, 1.25)
	g.at = kg
	g.pic("s_radhus", Vector3(tx + tw + 5.0, 4.35, 0.2), 4.6, 0.9)
	h.glow(Vector3(tx + tw * 0.5, 21.6, -2.4), Vector2(6.5, 6.5), Color(1.0, 0.8, 0.4, 0.40))
	var c := Vector3(tx + tw * 0.5, th, -2.45); var gr := Color("2f9c84") # ärgat koppartak
	b.at = keep * Transform3D(Basis(Vector3.UP, PI / 4.0), c); b.cyl(Vector3.ZERO, tw * 0.80, 1.1, 3.4, 4, gr, T.TILES); b.cyl(Vector3(0, 3.4, 0), 1.0, 0.95, 1.6, 4, TRIM); b.cyl(Vector3(0, 5.0, 0), 1.5, 0.0, 6.5, 4, gr, T.TILES)
	b.cyl(Vector3(0, -0.02, 0), tw * 0.84, tw * 0.62, 0.7, 4, WHITE, T.SNOW); b.cyl(Vector3(0, 4.95, 0), 1.6, 1.15, 0.5, 4, WHITE, T.SNOW); b.gem(Vector3(0, 11.6, 0), 0.35, Color(GOLD, 0.3))
	b.at = keep
	light(f.at * Vector3(tx + tw + 5.0, 4.0, 3.0), WARM, 13.0, 3.2)


## Magasin i hamnen: korrugerad plåt, portar och lastlampor
func _ware(w: float, up: bool, d: Dictionary) -> void:
	var col: Color = [Color("a8322a"), Color("2f6fb0"), Color("3f8f5a"), Color("d9772b")][rng.randi() % 4]; var tall := rng.randf_range(7.5, 10.0)
	b.box(Vector3(0, -11, -10), Vector3(w, tall, 0), col, T.METAL, 0.2, "ut"); f.box(Vector3(0, -6, 0), Vector3(w, 0.8, 0.12), Color("5d5677"), T.PLASTER, 0, "bu")
	var t := 2.4 # sågtandstak
	for i in 3:
		var x0 := w * i / 3.0; var x1 := w * (i + 1) / 3.0
		b.tri(Vector3(x0, tall, 0), Vector3(x1, tall, 0), Vector3(x1, tall + t, 0), col, T.METAL); b.quad(Vector3(x1, tall, 0), Vector3(x1, tall, -10), Vector3(x1, tall + t, -10), Vector3(x1, tall + t, 0), Color(1, 0.8, 0.45, 0.16), T.GLASS, 0.9)
		b.quad(Vector3(x0 - 0.1, tall + 0.02, 0.4), Vector3(x1, tall + t, 0.4), Vector3(x1, tall + t, -10), Vector3(x0 - 0.1, tall + 0.02, -10), WHITE, T.SNOW); b.quad(Vector3(x0 - 0.1, tall - 0.25, 0.4), Vector3(x1, tall + t - 0.27, 0.4), Vector3(x1, tall + t, 0.4), Vector3(x0 - 0.1, tall + 0.02, 0.4), WHITE, T.SNOW)
	var k := int(w / 5.5)
	for i in k:
		var x := w * (i + 0.5) / k
		f.box(Vector3(x - 1.6, 0.2, 0), Vector3(x + 1.6, 3.7, 0.12), DARK, 0, 0, "b"); f.box(Vector3(x - 1.4, 0.2, 0.05), Vector3(x + 1.4, 3.5, 0.16), col.lightened(0.25), T.WOOD, 0, "b")
		_window(x - 1.2, 5.0, 2.4, 1.2, TRIM, 0.6)
		f.beam(Vector3(x, 4.4, 0), Vector3(x, 4.5, 0.8), 0.04, DARK); f.cyl(Vector3(x, 4.2, 0.8), 0.34, 0.08, 0.3, 8, DARK); f.gem(Vector3(x, 4.18, 0.8), 0.13, Color(1, 0.85, 0.5, 0.75)); h.glow(Vector3(x, 4.1, 0.8), Vector2(1.7, 1.7), Color(1, 0.7, 0.3, 0.5))
	g.pic("graf_%d" % (rng.randi() % 6), Vector3(w * 0.5, 1.4, 0.18), 4.2, 0.35)
	_icicles(0, w, tall - 0.2, 0.36)
	light(f.at * Vector3(w * 0.5, 3.8, 1.6), WARM, 11.0, 2.6)
	if d.has("sign"): _neon(d.sign, w - 0.6 if up else 0.6, 6.6, 4.8)


## Husen bakom raderna och långt bort
func _far() -> void:
	for k in 110:
		var side := -1.0 if k % 2 == 0 else 1.0
		var s := rng.randf_range(-70.0, 720.0)
		if side > 0.0 and s > 440.0: continue
		use(clampf(s, 0.0, 599.0)); frame(Transform3D())
		var x := side * rng.randf_range(38.0, 105.0); var w := rng.randf_range(9.0, 18.0); var y := field.base(s); var t := rng.randf_range(16.0, 36.0) + absf(x) * 0.12
		var c: Color = [Color("38256e"), Color("2a2a7a"), Color("4a2468"), Color("27356e")][rng.randi() % 4]
		b.box(Vector3(x - w * 0.5, y - 30.0, -s - w * 0.5), Vector3(x + w * 0.5, y + t, -s + w * 0.5), c, T.TOWER, rng.randf(), "ut"); _snowcap(Vector3(x - w * 0.5 - 0.2, y + t, -s - w * 0.5 - 0.2), Vector3(x + w * 0.5 + 0.2, y + t, -s + w * 0.5 + 0.2), 0.8)
		if k % 9 == 0: f.beam(Vector3(x, y + t, -s), Vector3(x, y + t + 9.0, -s), 0.12, DARK); f.gem(Vector3(x, y + t + 9.0, -s), 0.4, Color(1.0, 0.1, 0.15, 0.7)); h.glow(Vector3(x, y + t + 9.0, -s), Vector2(3, 3), Color(1.0, 0.1, 0.2, 0.7))


## Gatlyktor växelvis på båda sidor
func _lamps() -> void:
	var i := 0; var s := 47.0
	while s < 585.0:
		var side := -1.0 if i % 2 == 0 else 1.0
		if absf(s - 401.0) > 7.0: _lamp(s, side, 0.12)
		i += 1; s += 15.5


func _lamp(s: float, side: float, out: float) -> void:
	use(clampf(s, 0.0, 599.0)); var p := street.edge(s, side, out); frame(face(p, Vector3(-side, 0, 0)))
	var c := Color("2b2350"); var y := 5.6
	b.cyl(Vector3(0, -0.6, 0), 0.20, 0.15, 1.5, 8, c); b.cyl(Vector3(0, 0.9, 0), 0.09, 0.075, y - 0.7, 8, c)
	var q := Vector3(0, y + 0.2, 0) # svanhals ut över gatan
	for k in 7:
		var a := PI * k / 6.0; var r := Vector3(0, y + 0.2 + sin(a) * 0.75, 0.8 - cos(a) * 0.8); f.beam(q, r, 0.05, c); q = r
	f.cyl(q + Vector3(0, -0.26, 0), 0.42, 0.10, 0.32, 10, c); f.cyl(q + Vector3(0, 0.02, 0), 0.30, 0.05, 0.14, 8, WHITE, T.SNOW)
	f.gem(q + Vector3(0, -0.32, 0), 0.20, Color(1.0, 0.86, 0.52, 0.95))
	h.glow(q + Vector3(0, -0.35, 0), Vector2(2.7, 2.7), Color(1.0, 0.66, 0.26, 0.85))
	light(f.at * (q + Vector3(0, -0.5, 0.2)), Color("ffa64a"), 13.5, 5.2)


## Kanterna man grindar på: sten med klotter och klistermärken, samma mått som i street.gd
func _ledges() -> void:
	var i := 0
	for r: GrindRail in street.course.rails:
		if r.kind != GrindRail.Kind.BOX: continue
		var a := r.points[0]; var e := r.points[-1]; var l := a.distance_to(e); use(-a.z)
		for sg: float in [-1.0, 1.0]:
			var x := (e - a).normalized() * -sg; var y := Vector3(0, 1, 0); y = (y - x * y.dot(x)).normalized()
			frame(Transform3D(Basis(x, y, x.cross(y)), (a + e) * 0.5))
			var col: Color = [Color("c86a8a"), Color("4f8fc9"), Color("d9954a"), Color("7d6ad0"), Color("4fa890")][i % 5]
			f.quad(Vector3(-l * 0.5, -1.6, 0.305), Vector3(l * 0.5, -1.6, 0.305), Vector3(l * 0.5, -0.02, 0.305), Vector3(-l * 0.5, -0.02, 0.305), Color(col, 0.045), 0)
			var k := int(l / 1.6) # plattor med fog emellan
			for j in range(1, k): f.box(Vector3(-l * 0.5 + l * j / k - 0.02, -1.6, 0.30), Vector3(-l * 0.5 + l * j / k + 0.02, -0.08, 0.312), col.darkened(0.6), 0, 0, "but")
			g.pic("graf_%d" % ((i * 2 + (1 if sg > 0 else 0)) % 6), Vector3(l * rng.randf_range(-0.25, -0.1), -0.30, 0.325), 1.7, 0.35); g.pic("sticker_%d" % (i % 6), Vector3(l * 0.28, -0.26, 0.325), 0.7, 0.35); g.pic("sticker_%d" % ((i + 3) % 6), Vector3(l * 0.40, -0.30, 0.325), 0.6, 0.35)
		i += 1


## Ljusslingor tvärs över gågatan
func _strings() -> void:
	var cols := [HOT, CYAN, GOLD, LIME, VIOL]
	for s: float in [152.0, 164.0, 176.0, 188.0, 200.0, 212.0, 224.0, 236.0, 248.0, 260.0]:
		use(s); frame(Transform3D())
		var a := street.edge(s, -1.0, 0.4) + Vector3.UP * 8.6; var e := street.edge(s + rng.randf_range(-3, 3), 1.0, 0.4) + Vector3.UP * 8.6; var q := a
		for i in range(1, 25):
			var t := i / 24.0; var p := a.lerp(e, t) - Vector3.UP * 1.3 * 4.0 * t * (1.0 - t); f.beam(q, p, 0.018, DARK); q = p
			if i < 24: var c: Color = cols[i % 5]; f.gem(p - Vector3.UP * 0.13, 0.11, Color(c, 0.6)); h.glow(p - Vector3.UP * 0.13, Vector2(0.62, 0.62), Color(c, 0.75))


## Torget: isig fontän, julgran och bodar längs kanterna
func _square() -> void:
	var s := 320.0; use(s); var x := field.center(s); frame(Transform3D(Basis(), Vector3(x, field.ground(x, s) - 0.2, -s)))
	var st := Color("8f86b8")
	b.cyl(Vector3(0, -0.8, 0), 2.6, 2.6, 1.5, 20, st, T.PLASTER); b.cyl(Vector3(0, 0.7, 0), 2.72, 2.72, 0.14, 20, st.lightened(0.2)); b.cyl(Vector3(0, 0.84, 0), 2.6, 2.35, 0.12, 20, WHITE, T.SNOW); f.cyl(Vector3(0, 0.955, 0), 2.1, 2.1, 0.02, 20, Color(0.35, 0.80, 1.0, 0.16))
	b.cyl(Vector3(0, 0.9, 0), 0.30, 0.22, 0.6, 8, st); b.cyl(Vector3(0, 1.5, 0), 0.25, 0.95, 0.22, 12, st); b.cyl(Vector3(0, 1.72, 0), 0.9, 0.2, 0.2, 12, WHITE, T.SNOW)
	for i in 16: var a := TAU * i / 16.0; f.cyl(Vector3(sin(a) * 0.9, 1.68, cos(a) * 0.9), 0.07, 0.0, -rng.randf_range(0.3, 0.72), 4, Color(0.55, 0.90, 1.0, 0.16))
	h.glow(Vector3(0, 1.2, 0), Vector2(4.0, 2.2), Color(0.2, 0.8, 1.0, 0.40)); light(Vector3(x, field.ground(x, s) + 2.2, -s), CYAN, 10.0, 3.2)
	var gs := 341.0; use(gs); var p := street.edge(gs, 1.0, 1.4); frame(Transform3D(Basis(), p)) # granen
	b.cyl(Vector3(0, -1, 0), 0.4, 0.35, 2.4, 8, Color("5a3422"))
	for i in 6: var y := 1.2 + i * 1.75; var r := 3.3 - i * 0.5; b.cyl(Vector3(0, y, 0), r, r * 0.28, 2.3, 9, Color("1f7a52")); b.cyl(Vector3(0, y + 1.05, 0), r * 0.72, r * 0.25, 1.35, 9, WHITE, T.SNOW)
	var cols := [HOT, CYAN, GOLD, WARM, VIOL]
	for i in 90: var t := i / 90.0; var a := t * TAU * 6.5; var r := lerpf(3.3, 0.5, t) + 0.05; var q := Vector3(sin(a) * r, 1.35 + t * 10.3, cos(a) * r); f.gem(q, 0.15, Color(cols[i % 5], 0.6)); h.glow(q, Vector2(0.8, 0.8), Color(cols[i % 5], 0.65))
	f.at = Transform3D(Basis(), p + Vector3(0, 12.8, 0)); f.gem(Vector3.ZERO, 0.65, Color(GOLD, 0.7)); h.glow(Vector3(0, 12.8, 0), Vector2(4, 4), Color(GOLD, 0.8)); light(p + Vector3(-3.6, 3.0, 0), GOLD, 11.0, 2.4)
	for a: Array in [[304.0, -1.0, HOT], [311.0, -1.0, GOLD], [303.0, 1.0, CYAN], [310.0, 1.0, LIME], [317.0, 1.0, HOT], [325.0, 1.0, GOLD]]: _stall(a[0], a[1], a[2])


func _stall(s: float, side: float, col: Color) -> void:
	use(s); frame(face(street.edge(s, side, 0.35), Vector3(-side, 0, 0)))
	var w := 3.6; f.box(Vector3(-w * 0.5, -1, -1.6), Vector3(w * 0.5, 1.0, -0.1), Color("7a4a2a"), T.WOOD); f.box(Vector3(-w * 0.5 - 0.1, 1.0, -1.6), Vector3(w * 0.5 + 0.1, 1.12, 0.1), TRIM)
	for x: float in [-w * 0.5, w * 0.5 - 0.12]: f.box(Vector3(x, 1.1, -0.2), Vector3(x + 0.12, 2.5, -0.08), TRIM)
	f.quad(Vector3(-w * 0.5, 1.1, -1.5), Vector3(w * 0.5, 1.1, -1.5), Vector3(w * 0.5, 2.6, -1.5), Vector3(-w * 0.5, 2.6, -1.5), Color(1.0, 0.72, 0.36, 0.24), T.SHOP, rng.randf(), Rect2(0, 0, 1.6, 1))
	f.quad(Vector3(-w * 0.5 - 0.3, 2.35, 0.4), Vector3(w * 0.5 + 0.3, 2.35, 0.4), Vector3(w * 0.5 + 0.3, 3.2, -1.0), Vector3(-w * 0.5 - 0.3, 3.2, -1.0), col, T.AWNING, 0, Rect2(0, 0, w + 0.6, 1))
	f.box(Vector3(-w * 0.5 - 0.3, 2.1, 0.36), Vector3(w * 0.5 + 0.3, 2.36, 0.4), col, T.AWNING); f.quad(Vector3(-w * 0.5 - 0.2, 2.78, -0.2), Vector3(w * 0.5 + 0.2, 2.78, -0.2), Vector3(w * 0.5 + 0.2, 3.32, -1.0), Vector3(-w * 0.5 - 0.2, 3.32, -1.0), WHITE, T.SNOW)
	for i in 8: var q := Vector3(-w * 0.5 + w * i / 7.0, 2.0, 0.40); f.gem(q, 0.08, Color(1.0, 0.85, 0.5, 0.8))
	h.glow(Vector3(0, 1.7, 0.2), Vector2(2.8, 1.8), Color(1.0, 0.65, 0.3, 0.35)); light(f.at * Vector3(0, 2.0, 1.2), WARM, 6.5, 2.0)


## Bron över gatan, stationsskylten och tåget
func _bridge() -> void:
	var s := 401.0; use(s); var x := field.center(s); var y := field.ground(x, 394.0) + 7.0; var st := Color("4d3f8f")
	frame(Transform3D(Basis(), Vector3(x, y, -s)))
	b.box(Vector3(-60, 0.0, -2.6), Vector3(60, 1.0, 2.6), st, 0)
	for z: float in [2.62, -2.72]:
		f.box(Vector3(-60, 0.92, z), Vector3(60, 1.06, z + 0.1), TRIM); f.box(Vector3(-60, -0.06, z), Vector3(60, 0.08, z + 0.1), TRIM)
		for i in 60: f.box(Vector3(-59.0 + i * 2.0, 0.05, z), Vector3(-58.9 + i * 2.0, 0.95, z + 0.07), st.darkened(0.3)); f.gem(Vector3(-58.0 + i * 2.0, 0.5, z + (0.05 if z > 0.0 else 0.05)), 0.07, st.lightened(0.3))
		f.box(Vector3(-60, 1.06, z - 0.2), Vector3(60, 1.24, z + 0.25), WHITE, T.SNOW)
	_icicles(-15, 15, -0.02, 2.5); _icicles(-15, 15, -0.02, -2.5)
	for side: float in [-1.0, 1.0]:
		var u := side * (field.half(s) + 0.9)
		b.box(Vector3(u - 0.6, -14, -0.8), Vector3(u + 0.6, 0, 0.8), Color("9c4a4a"), T.BRICK, 0.5, "ut"); b.box(Vector3(u - 0.8, -0.5, -1.0), Vector3(u + 0.8, 0, 1.0), TRIM)
		for i in 3: var v := side * (24.0 + i * 13.0); b.box(Vector3(v - 0.9, -26, -1.4), Vector3(v + 0.9, 0, 1.4), Color("9c4a4a"), T.BRICK, 0.5, "ut")
		for z: float in [3.0, -3.0]: f.gem(Vector3(side * 5.0, -0.25, z * 0.7), 0.16, Color(1.0, 0.85, 0.5, 0.9)); h.glow(Vector3(side * 5.0, -0.3, z * 0.7), Vector2(1.6, 1.6), Color(1.0, 0.65, 0.3, 0.6))
	light(Vector3(x, y - 0.8, -s), WARM, 13.0, 3.6)
	var kg := g.at; g.pic("station", Vector3(0, 0.42, 2.80), 8.6, 1.35); f.box(Vector3(-4.3, -0.5, 2.62), Vector3(4.3, 1.36, 2.76), DARK); f.box(Vector3(-4.3, 1.36, 2.6), Vector3(4.3, 1.52, 2.85), WHITE, T.SNOW)
	g.at = kg * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO); g.pic("graf_1", Vector3(0, 0.5, 2.75), 3.2, 0.4); g.at = kg
	h.glow(Vector3(0, 0.4, 3.0), Vector2(6.0, 2.2), Color(0.4, 0.6, 1.0, 0.35))
	for i in 13: f.beam(Vector3(-60 + i * 10, 1.0, -2.2), Vector3(-60 + i * 10, 6.2, -2.2), 0.09, DARK); f.beam(Vector3(-60 + i * 10, 5.9, -2.2), Vector3(-60 + i * 10, 5.9, 0.2), 0.05, DARK)
	f.beam(Vector3(-60, 5.8, 0), Vector3(60, 5.8, 0), 0.025, DARK)
	# tåget
	train = Node3D.new(); add_child(train); train.position = Vector3(x, y + 1.05, -s); train.visible = false
	var m := TownMesh.new(); var gl := TownMesh.new(); var pi := TownMesh.new(); var red := Color("e2342c")
	for i in 4:
		var x0 := -30.0 + i * 15.2; var x1 := x0 + 14.6
		m.box(Vector3(x0, 0.55, -1.45), Vector3(x1, 3.5, 1.45), red); m.box(Vector3(x0 + 0.1, 3.5, -1.25), Vector3(x1 - 0.1, 3.75, 1.25), Color("5d5677")); m.box(Vector3(x0 + 0.2, 3.75, -1.15), Vector3(x1 - 0.2, 3.95, 1.15), WHITE, T.SNOW)
		m.box(Vector3(x0 + 0.6, 0.1, -1.2), Vector3(x1 - 0.6, 0.55, 1.2), DARK)
		for z: float in [1.0, -1.0]:
			m.at = Transform3D(Basis(Vector3(z, 0, 0), Vector3.UP, Vector3(0, 0, z)), Vector3((x0 + x1) * 0.5, 0, z * 1.46))
			m.box(Vector3(-7.3, 1.35, 0), Vector3(7.3, 1.62, 0.02), Color("ffe9b8")); pi.at = m.at
			for j in 7: m.quad(Vector3(-6.6 + j * 1.95, 1.85, 0.02), Vector3(-5.2 + j * 1.95, 1.85, 0.02), Vector3(-5.2 + j * 1.95, 2.95, 0.02), Vector3(-6.6 + j * 1.95, 2.95, 0.02), Color(1.0, 0.80, 0.42, 0.32))
			for j in 7: if (i + j) % 3 == 0: m.box(Vector3(-6.2 + j * 1.95, 1.85, 0.03), Vector3(-5.75 + j * 1.95, 2.45, 0.035), DARK)
			if i % 2 == 0: pi.pic("graf_%d" % (i + (1 if z > 0 else 4)), Vector3(-1.0, 1.5, 0.05), 4.6, 0.4)
			m.at = Transform3D(); gl.glow(Vector3((x0 + x1) * 0.5, 2.3, z * 1.6), Vector2(8.5, 2.4), Color(1.0, 0.65, 0.25, 0.30))
	for e: float in [-30.05, 30.25]: for z: float in [-0.9, 0.9]: m.gem(Vector3(e, 1.2, z), 0.2, Color(1.0, 0.95, 0.75, 0.95)); gl.glow(Vector3(e, 1.2, z), Vector2(3.4, 3.4), Color(1.0, 0.9, 0.6, 0.8))
	m.commit(train, Street.town_material("town")); pi.commit(train, Street.town_material("town_sign")); gl.commit(train, Street.town_material("town_glow"))


## Hamnen: kaj, vatten, båt, kran och containrar på höger sida
func _harbour() -> void:
	var y := field.ground(field.center(505), 505) - 3.6
	var wa := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(900, 900); wa.mesh = pm; wa.material_override = Street.town_material("water"); wa.layers = 2; wa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wa); wa.position = Vector3(field.center(505) + 13.8 + 450.0, y, -505.0 - 100.0)
	var s := 501.0
	while s < 640.0: # kajkanten
		use(minf(s, 599.0)); var p := street.edge(s, 1.0, 0.2); var q := street.edge(s + 6.0, 1.0, 0.2); frame(Transform3D())
		b.box(Vector3(p.x, y - 6.0, -s - 6.05), Vector3(p.x + 1.3, maxf(p.y, q.y) + 0.35, -s), Color("7d749c"), T.PLASTER, 0.3); _snowcap(Vector3(p.x - 0.05, maxf(p.y, q.y) + 0.35, -s - 6.05), Vector3(p.x + 1.35, maxf(p.y, q.y) + 0.35, -s), 0.25)
		b.cyl(Vector3(p.x + 0.65, p.y + 0.4, -s - 3.0), 0.22, 0.30, 0.65, 8, Color("e0b13a")); b.cyl(Vector3(p.x + 0.65, p.y + 1.05, -s - 3.0), 0.30, 0.1, 0.12, 8, WHITE, T.SNOW)
		s += 6.0
	# båten
	use(545.0); var bx := field.center(545) + 25.0; frame(Transform3D(Basis(Vector3.UP, -0.06), Vector3(bx, y, -546.0)))
	var hull := Color("1f5fa8")
	for q: Array in [[-4.2, 4.2, -20.0, 17.0, -1.5, 3.4]]: b.box(Vector3(q[0], q[4], q[2]), Vector3(q[1], q[5], q[3]), hull)
	for sg: float in [-1.0, 1.0]: # stäven
		var a0 := Vector3(sg * 4.2, -1.5, -20.0); var a1 := Vector3(sg * 4.2, 3.4, -20.0); var t0 := Vector3(0, -1.5, -26.0); var t1 := Vector3(0, 4.6, -28.0)
		if sg > 0: b.quad(a0, t0, t1, a1, hull)
		else: b.quad(t0, a0, a1, t1, hull)
	b.tri(Vector3(-4.2, 3.4, -20.0), Vector3(4.2, 3.4, -20.0), Vector3(0, 4.6, -28.0), WHITE, T.SNOW)
	b.box(Vector3(-4.3, 2.5, -20.0), Vector3(4.3, 2.8, 17.0), Color("f0dfc4")); _snowcap(Vector3(-4.2, 3.4, -20), Vector3(4.2, 3.4, 17), 0.25)
	b.box(Vector3(-3.4, 3.4, 5.0), Vector3(3.4, 9.6, 14.0), Color("f0dfc4"), 0); _snowcap(Vector3(-3.6, 9.6, 4.8), Vector3(3.6, 9.6, 14.2), 0.4); b.cyl(Vector3(0, 9.6, 11.0), 1.1, 1.0, 3.6, 10, Color("c8482a"))
	for i in 3: for j in 5: f.quad(Vector3(-3.42, 4.2 + i * 1.8, 6.0 + j * 1.6), Vector3(-3.42, 4.2 + i * 1.8, 6.9 + j * 1.6), Vector3(-3.42, 5.2 + i * 1.8, 6.9 + j * 1.6), Vector3(-3.42, 5.2 + i * 1.8, 6.0 + j * 1.6), Color(1, 0.78, 0.4, 0.32))
	for j in 4: f.quad(Vector3(-2.8 + j * 1.5, 7.8, 14.02), Vector3(-1.7 + j * 1.5, 7.8, 14.02), Vector3(-1.7 + j * 1.5, 8.8, 14.02), Vector3(-2.8 + j * 1.5, 8.8, 14.02), Color(1, 0.78, 0.4, 0.32))
	var cc := [HOT.darkened(0.2), Color("2f9c84"), GOLD, Color("c8482a"), VIOL]
	for i in 4: for j in 2: b.box(Vector3(-3.6, 3.7 + j * 2.5, -18.0 + i * 5.6), Vector3(3.6, 6.1 + j * 2.5, -13.0 + i * 5.6), cc[(i * 2 + j) % 5], T.METAL); _snowcap(Vector3(-3.6, 6.1 + j * 2.5, -18.0 + i * 5.6), Vector3(3.6, 6.1 + j * 2.5, -13.0 + i * 5.6), 0.18)
	g.at = f.at * Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(-4.32, 1.2, -6.0)); g.pic("graf_1", Vector3.ZERO, 8.0, 0.5)
	h.glow(Vector3(-3.6, 6.5, 9.5), Vector2(9, 6), Color(1, 0.65, 0.3, 0.35)); light(f.at * Vector3(-6.5, 6.0, 9.0), WARM, 16.0, 3.0)
	# kranen
	use(590.0); frame(Transform3D(Basis(Vector3.UP, 0.25), Vector3(field.center(590) + 30.0, y, -612.0))); var kc := Color("f2a41d")
	for x: float in [-4.0, 4.0]: for z: float in [-4.0, 4.0]: b.beam(Vector3(x, -3, z), Vector3(x * 0.5, 24, z * 0.5), 0.45, kc)
	for i in 4: var yy := 3.0 + i * 5.5; for z: float in [-3.6, 3.6]: b.beam(Vector3(-3.6, yy, z), Vector3(3.2, yy + 5.0, z * 0.85), 0.2, kc); b.beam(Vector3(z, yy, -3.6), Vector3(z * 0.85, yy + 5.0, 3.2), 0.2, kc)
	b.box(Vector3(-3, 24, -3), Vector3(3, 27.5, 3), kc); _snowcap(Vector3(-3.1, 27.5, -3.1), Vector3(3.1, 27.5, 3.1), 0.4); f.box(Vector3(-3.05, 25.2, -2.2), Vector3(-3.0, 26.8, 2.2), Color(1, 0.8, 0.45, 0.32)); f.box(Vector3(-2.2, 25.2, 3.0), Vector3(2.2, 26.8, 3.05), Color(1, 0.8, 0.45, 0.32))
	var e0 := Vector3(0, 27, 0); var e1 := Vector3(-27, 39, 6); b.beam(e0 + Vector3(0, 0, 1), e1, 0.3, kc); b.beam(e0 + Vector3(0, 0, -1), e1, 0.3, kc); b.beam(e0 + Vector3(0, 6, 0), e1, 0.12, DARK); b.beam(e0, e0 + Vector3(0, 6, 0), 0.35, kc); b.beam(e0, Vector3(9, 30, -2), 0.5, kc); b.box(Vector3(7.5, 27.5, -4), Vector3(11, 31, 0), DARK)
	f.beam(e1, e1 - Vector3.UP * 18.0, 0.06, DARK); b.box(e1 + Vector3(-3, -21, -1.3), e1 + Vector3(3, -18.4, 1.3), HOT.darkened(0.15), T.METAL); f.gem(e1, 0.5, Color(1.0, 0.1, 0.15, 0.8)); h.glow(e1, Vector2(4, 4), Color(1, 0.1, 0.2, 0.8)); h.glow(Vector3(0, 26, 3), Vector2(6, 4), Color(1, 0.7, 0.35, 0.5))
	# staden på andra sidan vattnet
	for k in 26:
		var t := rng.randf_range(12.0, 40.0); var w := rng.randf_range(10.0, 20.0); var px := 60.0 + k * 11.0 + rng.randf_range(-3, 3); var pz := -760.0 + k * 9.0 + rng.randf_range(-15, 15); frame(Transform3D())
		b.box(Vector3(px - w * 0.5, y - 4, pz - w * 0.5), Vector3(px + w * 0.5, y + t, pz + w * 0.5), [Color("38256e"), Color("2a2a7a"), Color("4a2468")][k % 3], T.TOWER, rng.randf(), "ut"); _snowcap(Vector3(px - w * 0.5, y + t, pz - w * 0.5), Vector3(px + w * 0.5, y + t, pz + w * 0.5), 0.8)
	# hus tvärs över i slutet
	use(599.0); var hx := field.center(598) - 25.0; var gy := field.ground(field.center(588), 588); var ends := [{"shop": "s_livs", "sign": "oppet"}, {"shop": ""}, {"shop": "s_korv"}, {"shop": "s_kond"}, {"shop": "s_tobak"}]
	for i in 4: frame(face(Vector3(hx + i * 9.6, gy, -599.0), Vector3(0, 0, 1))); _house(9.5, true, Color(WALLS[(i * 5 + 1) % WALLS.size()]), ends[i])
	frame(face(Vector3(hx + 9.6 + 4.8, gy + 11.5, -598.3), Vector3(0, 0, 1))); g.pic("hagel", Vector3(0, 0, 0.5), 9.0, 1.6); f.box(Vector3(-4.5, -1.5, 0.1), Vector3(4.5, 1.5, 0.4), DARK); h.glow(Vector3(0, 0, 0.8), Vector2(7, 3.5), Color(CYAN, 0.45)); light(f.at * Vector3(0, -3.0, 4.0), CYAN, 16.0, 4.0)
	# slutet av gatan: en plogvall med skyltar
	use(589.0); var ex := field.center(588); frame(face(Vector3(ex, field.ground(ex, 588), -588.6), Vector3(0, 0, 1)))
	var vp: Array[Vector3] = []; var vr: Array[float] = []
	for i in 40: vp.append(Vector3(-14.5 + i * 0.75, -0.7, 0.35 * sin(i * 0.7))); vr.append(2.3 + 0.55 * sin(i * 0.9) + 0.35 * sin(i * 2.3))
	b.ridge(vp, vr, WHITE, T.SNOW)
	for q: Array in [[-3.4, "v_ratta"], [0.0, "v_forbud"], [3.4, "v_rail"]]: f.beam(Vector3(q[0], 0, 2.2), Vector3(q[0], 3.6, 2.2), 0.06, DARK); g.pic(q[1], Vector3(q[0], 3.5, 2.3), 1.8, 0.8)


## Taket på parkeringshuset där åket börjar: murar, lyktor, skylten över staden
func _roof() -> void:
	for side: float in [-1.0, 1.0]:
		var s := -20.0
		while s < 34.0:
			use(maxf(s, 0.0)); var p := street.edge(s, side, 0.05); var q := street.edge(s + 6.0, side, 0.05); frame(Transform3D()); var x := p.x if side > 0 else p.x - 0.5
			var t := minf(p.y, q.y) + 1.15
			b.box(Vector3(x, p.y - 18.0, -minf(s + 6.0, 34.3)), Vector3(x + 0.5, t, -s), Color("8f8aa6"), T.PLASTER, 0.4); _snowcap(Vector3(x - 0.06, t, -minf(s + 6.0, 34.3)), Vector3(x + 0.56, t, -s), 0.26); s += 6.0
		_lamp(4.0, side, 0.3); _lamp(24.0, side, 0.3)
	use(0.0); var y := field.ground(0, -14); frame(face(Vector3(0, y, 14.2), Vector3(0, 0, -1)))
	b.box(Vector3(-13.5, -6, -4), Vector3(13.5, 3.2, 0), Color("8f8aa6"), T.PLASTER, 0.2); _snowcap(Vector3(-13.6, 3.2, -4), Vector3(13.6, 3.2, 0.1), 0.35); g.pic("graf_5", Vector3(4, 1.6, 0.05), 5.0, 0.35); g.pic("graf_0", Vector3(-4, 1.7, 0.05), 5.0, 0.35)
	# stadens skylt på ett tak längre ner, vänd mot starten
	use(66.0); var p := street.edge(66.0, -1.0, 6.0); var t := p.y + 20.0; frame(face(Vector3(p.x - 2.0, t, -66.0), Vector3(0.35, 0, 1)))
	b.box(Vector3(-10.5, -30, -4), Vector3(10.5, 0, 0), Color("5a4bb8"), T.TOWER, 0.7, "u"); _snowcap(Vector3(-10.7, 0, -4), Vector3(10.7, 0, 0.2), 0.5)
	for i in 6: f.beam(Vector3(-8.5 + i * 3.4, 0, -0.4), Vector3(-8.5 + i * 3.4, 4.0, -0.4), 0.09, DARK); f.beam(Vector3(-8.5 + i * 3.4, 0, -2.6), Vector3(-8.5 + i * 3.4, 3.2, -0.4), 0.07, DARK)
	f.beam(Vector3(-9, 1.6, -0.4), Vector3(9, 1.6, -0.4), 0.07, DARK); f.beam(Vector3(-9, 3.6, -0.4), Vector3(9, 3.6, -0.4), 0.07, DARK)
	g.pic("stad", Vector3(0, 3.4, 0), 19.5, 1.5); h.glow(Vector3(0, 3.6, 0.5), Vector2(14, 7), Color(HOT, 0.42))


## Plogad snö längs väggarna, så att husen står i snön i stället för på den
func _banks() -> void:
	for side: float in [-1.0, 1.0]:
		var s := 35.2; var p: Array[Vector3] = []; var r: Array[float] = []
		while s < 587.0:
			var hole := (s > 109.0 and s < 119.0) or (s > 477.0 and s < 495.5) or (s > 394.2 and s < 397.0) # trapporna och stupen
			if not hole:
				p.append(street.edge(s, side, 0.42) - Vector3.UP * 0.12)
				r.append((0.62 + 0.30 * sin(s * 0.83 + side) + 0.22 * sin(s * 2.1 + side * 3.0)) * (0.35 if hole else 1.0))
			if p.size() > 1 and (hole or p.size() >= 45 or s > 586.0):
				use(minf(s, 599.0)); frame(Transform3D())
				if hole: r[-1] = 0.05
				b.ridge(p, r, WHITE, T.SNOW)
				p = [p[-1]] as Array[Vector3]; r = [r[-1]] as Array[float]
			if hole: p.clear(); r.clear()
			s += 0.55


## Lampor på vajrar mitt över gatan
func _wires() -> void:
	for s: float in [62.0, 86.0, 132.0, 158.0, 182.0, 206.0, 230.0, 254.0, 280.0, 366.0, 424.0, 448.0, 510.0, 536.0, 562.0]:
		use(s); frame(Transform3D())
		var a := street.edge(s, -1.0, 0.4) + Vector3.UP * 9.6; var e := street.edge(s, 1.0, 0.4) + Vector3.UP * 9.6
		if s > 500.0: e = street.edge(s, 1.0, 0.8) + Vector3.UP * 9.0; b.beam(e, e - Vector3.UP * 10.0, 0.11, Color("2b2350"))
		var m := (a + e) * 0.5 - Vector3.UP * 0.9
		f.beam(a, m, 0.025, DARK); f.beam(m, e, 0.025, DARK)
		f.cyl(m + Vector3(0, -0.42, 0), 0.52, 0.12, 0.36, 10, Color("2b2350")); f.cyl(m + Vector3(0, -0.10, 0), 0.40, 0.08, 0.14, 8, WHITE, T.SNOW); f.gem(m + Vector3(0, -0.48, 0), 0.24, Color(1.0, 0.86, 0.52, 0.95))
		h.glow(m + Vector3(0, -0.5, 0), Vector2(3.0, 3.0), Color(1.0, 0.66, 0.26, 0.8)); light(m - Vector3.UP * 0.9, Color("ffa64a"), 17.5, 5.6)


func _snowfall() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	mm.mesh = QuadMesh.new(); mm.instance_count = 3200
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = Street.town_material("snowfall"); mi.extra_cull_margin = 16000.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.layers = 2
	add_child(mi)


## Tåget kör när åkaren närmar sig bron, och annars då och då
func _process(dt: float) -> void:
	if train == null: return
	var r := street.rider_s()
	if train_t < 0.0:
		train_wait -= dt
		if train_wait <= 0.0 or (r > 318.0 and r < 345.0): train_t = 0.0; train.visible = true
		return
	train_t += dt; train.visible = true
	train.position.x = field.center(401.0) - 105.0 + train_t * 21.0
	if train_t > 10.0: train_t = -1.0; train.visible = false; train_wait = 14.0
