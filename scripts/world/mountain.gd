class_name Mountain
extends Scenery
## Berget: helt opistat. Klippor, kuddar, ravin, grotta, skog och stuga. Formen ligger i data/berget.json, här blir den sten, trä och is.

const ROCK := [Color("47527c"), Color("5a6792"), Color("39426a"), Color("6d7aa6")]
const SNOW := TownMesh.SNOW
const RED := Color("c03a30")
var rotor: Node3D
var _tiles := {} ## Sten i bitar om 60 meter


func build(c: Course) -> void:
	course = c; field = c.field
	rng.seed = 11
	var root: Node3D = (load("res://assets/models/props.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		if mi.name != "sign_face": dress(mi.mesh)
		meshes[str(mi.name)] = mi.mesh
	root.free()
	for o in field.shapes:
		if o is SnowField.Cliff: _cliff(o)
		elif o is SnowField.Pillow: _pillow(o)
		elif o is SnowField.Cave: _cave(o)
	_outcrops()
	_woods()
	_cabin()
	_heli()
	_flags()
	for k: int in _tiles: (_tiles[k] as TownMesh).commit(self, Street.town_material("town"), true)
	_tiles = {}
	_no_ink()


func _process(dt: float) -> void:
	if rotor: rotor.rotate_object_local(Vector3.UP, dt * 2.6)


func _tile(s: float) -> TownMesh:
	var k := int(floor(s / 60.0))
	if not _tiles.has(k): _tiles[k] = TownMesh.new()
	return _tiles[k]


func spot(u: float, s: float, up := 0.0) -> Vector3:
	var x := field.center(s) + u
	return Vector3(x, field.height(x, -s) + up, -s)


## En trekant sten. Pekar den uppåt ligger det snö på den.
func _face(m: TownMesh, a: Vector3, b: Vector3, c: Vector3, col: Color, cap := 0.62) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.y > cap: m.tri(a, b, c, Color.WHITE, SNOW)
	else: m.tri(a, b, c, col)


func _stone() -> Color:
	return ROCK[rng.randi() % 3 if rng.randf() < 0.85 else 3]


## Kantig sten. r = halva måtten
func rock(p: Vector3, r: Vector3, cap := 0.55) -> void:
	var m := _tile(-p.z); const K := 7; const L := 4
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var ring: Array[Array] = []
	for j in L + 1:
		var a := PI * 0.5 - (PI * 0.72) * j / L; var row := []
		for i in K:
			var b := TAU * (i + 0.5 * (j % 2)) / K; var g := rng.randf_range(0.82, 1.16)
			row.append(p + turn * (Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b)) * g * r) if j else p + Vector3(0, r.y * 1.02, 0))
		ring.append(row)
	for j in L:
		for i in K:
			var k := (i + 1) % K; var col := _stone()
			var a0: Vector3 = ring[j][i]; var a1: Vector3 = ring[j][k]; var b0: Vector3 = ring[j + 1][i]; var b1: Vector3 = ring[j + 1][k]
			if j == 0: _face(m, a0, b0, b1, col, cap)
			elif j % 2 == 1: _face(m, a0, b0, a1, col, cap); _face(m, a1, b0, b1, col, cap)
			else: _face(m, a0, b0, b1, col, cap); _face(m, a0, b1, a1, col, cap)


## Klippväggen: kantiga block från krönet och ner, snö på hyllorna och en rundad snökant överst
func _cliff(c: SnowField.Cliff) -> void:
	var half_ := field.half(c.s)
	var u := maxf(c.u0, -half_ - 24.0); var end := minf(c.u1 + c.soft * 0.42, half_ + 24.0)
	const STEP := 1.5
	var levels := maxi(3, int(c.fall / 1.7))
	var last: Array[Vector3] = []; var lip: Array[Vector3] = []; var wide: Array[float] = []; var foot: Array[Vector3] = []; var fr: Array[float] = []
	while u < end + STEP:
		var e := c.edge(u); var x := field.center(c.s) + u
		var top := field.height(x, -(e - 0.12)); var bot := field.height(x, -(e + c.run_at(u) + 0.8)) - 2.0
		var col: Array[Vector3] = []
		var bulge := 0.5 + 0.5 * sin(u * 0.55 + c.s) + rng.randf() * 0.5
		for j in levels + 1:
			var t := float(j) / levels
			var out := 0.05 + (t * 1.5 + bulge * smoothstep(0.0, 0.35, t) + (rng.randf() - 0.5) * 0.9 * smoothstep(0.0, 0.2, t)) * minf(c.fall / 7.0, 1.0)
			col.append(Vector3(x + (rng.randf() - 0.5) * 0.7 * smoothstep(0.0, 0.2, t), lerpf(top, bot, t) + (rng.randf() - 0.5) * 0.5 * (1.0 if j > 0 and j < levels else 0.0), -(e + out)))
		if last.size():
			var m := _tile(c.s)
			for j in levels:
				var shade := _stone()
				_face(m, last[j], col[j + 1], last[j + 1], shade, 0.5); _face(m, last[j], col[j], col[j + 1], shade if rng.randf() < 0.5 else _stone(), 0.5)
		last = col
		var r := rng.randf_range(0.42, 0.72) * minf(c.fall / 6.0 + 0.35, 1.0)
		lip.append(Vector3(x, top - r * 0.66, -(e - 0.05))); wide.append(r)
		var f := rng.randf_range(0.9, 1.7) * minf(c.fall / 8.0 + 0.3, 1.0)
		var fs := e + 0.6 + 1.6 * minf(c.fall / 7.0, 1.0)
		foot.append(Vector3(x, minf(field.height(x, -fs), field.height(x, -(fs + f * 0.7))) - f * 0.30, -fs)); fr.append(f)
		u += STEP
	_tile(c.s).ridge(lip, wide, Color.WHITE, SNOW)
	_tile(c.s).ridge(foot, fr, Color.WHITE, SNOW)


## Stenen under kudden sticker fram på framsidan
func _pillow(p: SnowField.Pillow) -> void:
	if p.h < 1.9: return
	var m := _tile(p.s); const K := 9; var last: Array[Vector3] = []
	for i in K + 1: # en bred stenyta under snölocket, från sida till sida
		var a := lerpf(-1.12, 1.12, float(i) / K); var out := p.front * (cos(a) * 0.97 + 0.10); var b := sin(a) * p.w * 0.95
		var foot := field.height(field.center(p.s) + p.u + b, -(p.s + out + 0.5)); var h := p.h * (0.62 + rng.randf_range(-0.10, 0.12)) * cos(a * 0.92)
		var x := field.center(p.s) + p.u + b; var col: Array[Vector3] = []
		for j in 4:
			var t := j / 3.0
			col.append(Vector3(x + rng.randf_range(-0.2, 0.2), foot + lerpf(h, -0.5, t), -(p.s + out * lerpf(0.80, 1.0, t) + rng.randf_range(0.0, 0.35) + 0.12 * t)))
		if last.size():
			for j in 3: _face(m, last[j], col[j + 1], last[j + 1], _stone(), 0.9); _face(m, last[j], col[j], col[j + 1], _stone(), 0.9)
		last = col


## Klippblock och taggar längs åsarna, alltid utanför åket
func _outcrops() -> void:
	for i in 210:
		var s := rng.randf_range(-40.0, field.length + 40.0); var side := -1.0 if rng.randf() < 0.5 else 1.0
		var out := 5.0 + pow(rng.randf(), 0.8) * 46.0
		var u := side * (field.half(s) + out)
		if absf(field.center(s) + u) > 96.0 or s > field.ice.x - 20.0 and out < 14.0: continue
		var big := lerpf(0.9, 3.4, rng.randf() * smoothstep(5.0, 30.0, out))
		var p := spot(u, s)
		rock(p, Vector3(big * rng.randf_range(0.8, 1.5), big * rng.randf_range(0.8, 1.9), big * rng.randf_range(0.8, 1.4)))
		if out < 11.0: solid(p - Vector3.UP, Vector3(big * 1.5, big * 2.0 + 1.0, big * 1.5))
	for a: Array in [[-23.5, 596, 1.4], [13.0, 604, 1.2], [-24.0, 655, 1.6], [23.0, 742, 1.5]]: # några ensamma stenar bredvid ravinen, aldrig i en linje
		var p := spot(a[0], a[1]); var r: float = a[2]
		rock(p + Vector3.UP * 0.1, Vector3(r, r * 0.95, r)); solid(p - Vector3.UP * 0.5, Vector3(r * 1.5, r * 1.2 + 0.5, r * 1.5))


# ---------------------------------------------------------------- grottan

## Tunneln under klippan: sten runt om, och ett tak av snö som bär den som åker ovanpå
func _cave(c: SnowField.Cave) -> void:
	var s0 := c.roof.x; var s1 := c.roof.y; const STEP := 2.6; const K := 9
	var m := TownMesh.new(); var last := []; var s := s0
	var cover := PackedVector3Array(); var row0 := PackedVector3Array()
	while s <= s1 + 0.1:
		var u := c.mid(s); var x := field.center(s) + u; var floor_ := field.height(x, -s)
		var sky := floor_ - c.at(s, u) # marken som den var
		var tall := minf(5.6, sky - floor_ - 0.5); var w := c.w + 0.15
		var ring := []
		for i in K + 1:
			var a := PI * i / K; var g := 1.0 if i == 0 or i == K else rng.randf_range(0.88, 1.06)
			ring.append(Vector3(x - cos(a) * w * g, floor_ - 0.5 + (tall + 0.5) * pow(sin(a), 0.75) * g, -s + rng.randf_range(-0.4, 0.4)))
		if last.size():
			for i in K:
				var col: Color = _stone().darkened(0.25) if i > 0 and i < K - 1 else _stone().darkened(0.1)
				var ice := rng.randf() < 0.16
				if ice: col = Color("7fc4f2")
				m.tri(last[i], last[i + 1], ring[i + 1], Color(col, 0.10 if ice else 1.0)); m.tri(last[i], ring[i + 1], ring[i], Color(col, 0.10 if ice else 1.0))
		else: _mouth(ring, sky, false)
		last = ring
		var row := PackedVector3Array()
		for i in 13:
			var du := (float(i) / 12.0 - 0.5) * 2.0 * (c.w + 1.8); var q := Vector3(x + du, 0, -s)
			q.y = field.height(q.x, q.z) - c.at(s, u + du) + (0.03 if i > 0 and i < 12 else -0.25)
			row.append(q)
		if row0.size():
			for i in 12: cover.append_array([row0[i], row[i], row[i + 1], row0[i], row[i + 1], row0[i + 1]])
		row0 = row
		s += STEP
	_mouth(last, last[4].y + 1.0, true)
	m.commit(self, Street.town_material("town"), true)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for p in cover: st.set_color(Color.BLACK); st.add_vertex(p)
	st.generate_normals()
	var lid := MeshInstance3D.new(); lid.mesh = st.commit()
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/snow.gdshader")
	for n: String in ["fine", "wind", "broken"]: sm.set_shader_parameter(n + "_tex", load("res://assets/textures/snow_%s.png" % n))
	sm.set_shader_parameter("track_rect", Vector4(9000, 9000, 1, 1)); sm.set_shader_parameter("sun_dir", Atmosphere.sun_dir())
	lid.material_override = sm
	add_child(lid)
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0
	var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.set_faces(cover); cs.shape = sh
	b.add_child(cs); add_child(b)
	var cols := [Color("ff7a2a"), Color("ff3f8a"), Color("35d0ff")]
	for i in 3: # lyktor någon glömt, så att man hittar igenom
		var q := lerpf(s0 + 8.0, s1 - 8.0, i / 2.0); var side := -1.0 if i % 2 else 1.0
		var p := spot(c.mid(q) + side * (c.w - 0.9), q, 1.7)
		var g := TownMesh.new(); g.gem(p, 0.22, Color(cols[i], 0.7)); g.beam(p + Vector3.DOWN * 1.9, p + Vector3.DOWN * 0.2, 0.05, Color("2a2430")); g.commit(self, Street.town_material("town"))
		var l := OmniLight3D.new(); l.light_color = cols[i]; l.light_energy = 5.0; l.omni_range = 15.0; l.shadow_enabled = false
		l.distance_fade_enabled = true; l.distance_fade_begin = 90.0; l.distance_fade_length = 30.0
		add_child(l); l.global_position = p - Vector3(side * 0.6, -0.4, 0)
	for a: Array in [[0.25, -1.0, "graf_2"], [0.5, 1.0, "graf_0"], [0.75, -1.0, "graf_5"]]:
		var q := lerpf(s0, s1, a[0])
		_decal(a[2], spot(c.mid(q) + a[1] * (c.w - 0.2), q, 1.9), Vector3(-a[1], 0, 0), 4.2, 2.1)


## Block runt grottans mynningar
func _mouth(ring: Array, top: float, exit_: bool) -> void:
	for i in ring.size():
		var p: Vector3 = ring[i]; var mid := (ring[0] + ring[-1]) * 0.5 as Vector3
		var d := (p - mid); d.z = 0.0; d = d.normalized()
		var r := rng.randf_range(0.9, 1.5)
		rock(p + d * r * 0.75 + Vector3(0, 0, -0.4 if exit_ else 0.4), Vector3(r, r, r * 0.9), 0.5)


# ---------------------------------------------------------------- skogen

## Tre fria vägar genom skogen: u för den galna, den i mitten och den lugna
static func lanes(s: float) -> Array[float]:
	return [-17.0 + 5.0 * sin(s / 22.0), 0.5 + 3.5 * sin(s / 26.0 + 1.0), 21.0 + 3.5 * sin(s / 34.0)]


func _woods() -> void:
	var inst := {}; var taken := {}
	var body := StaticBody3D.new(); body.collision_layer = 2; body.collision_mask = 0
	add_child(body)
	var cyl := CylinderShape3D.new(); cyl.radius = 0.32; cyl.height = 6.0
	var cabin: float = course.kicker_by_id.stugan.lip
	for i in 5200:
		var s := rng.randf_range(380.0, field.length + 60.0)
		var u := rng.randf_range(-92.0, 92.0); var half_ := field.half(s); var out := absf(u) - half_
		var want := 0.0 # hur tät skogen är här
		if out > 3.0: want = lerpf(0.10, 0.75, smoothstep(560.0, 960.0, s))
		if s > 948.0 and s < 1165.0 and out <= 3.0:
			want = 0.62 * smoothstep(948.0, 975.0, s) * (1.0 - smoothstep(1140.0, 1165.0, s))
			for l in lanes(s):
				if absf(u - l) < 3.1: want = 0.0
			if s < 1000.0 and absf(u - lerpf(11.0, lanes(s)[2], smoothstep(925.0, 992.0, s))) < 4.6: want = 0.0 # vägen ut ur grottan
		elif out <= 3.0: continue
		if s > field.ice.x - 12.0 and out < 6.0 or rng.randf() > want: continue
		if absf(s - cabin - 8.0) < 26.0 and absf(u + 4.0) < 16.0: continue
		var x := field.center(s) + u
		if absf(x) > 97.0: continue
		var near := false; var gap := 2.7 if out <= 3.0 else 2.2
		var cell := Vector2i(int(floor(x / 3.0)), int(floor(s / 3.0)))
		for a in 3:
			for b in 3:
				for q: Vector2 in taken.get(cell + Vector2i(a - 1, b - 1), []):
					if q.distance_to(Vector2(x, s)) < gap: near = true
		if near: continue
		if not taken.has(cell): taken[cell] = []
		taken[cell].append(Vector2(x, s))
		var kind: String = "tree_a" if rng.randf() < 0.5 else ("tree_b" if rng.randf() < 0.6 else "tree_c")
		var key := "%s|%d|%d" % [kind, int(floor(s / 40.0)), 0 if u < 0.0 else 1]
		if not inst.has(key): inst[key] = []
		var sc := rng.randf_range(0.75, 1.3); var p := Vector3(x, field.height(x, -s) - 0.35, -s)
		inst[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.15), sc)), p))
		if out < 22.0:
			var cs := CollisionShape3D.new(); cs.shape = cyl
			body.add_child(cs); cs.position = p + Vector3.UP * 2.5
	for key: String in inst:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = meshes[key.get_slice("|", 0)]; mm.instance_count = inst[key].size()
		for i in inst[key].size(): mm.set_instance_transform(i, inst[key][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
		add_child(mi)


# ---------------------------------------------------------------- stugan

## Röd stuga mitt i åket. Taket är snö man kan landa och åka på.
func _cabin() -> void:
	var k: SnowField.Kicker = course.kicker_by_id.stugan
	const W := 4.6; const D := 3.6 ## halva bredden och djupet
	var s := k.lip + 9.5; var x := k.x
	var low := field.height(x, -(s + D)); var eave := field.height(x, -(s - D)) + 1.9; var ridge := eave + 2.1
	var m := TownMesh.new(); m.at = Transform3D(Basis(Vector3.UP, PI), Vector3(x, low - 0.6, -s)) # ramens z = uppför, så +z är baksidan
	m.at = Transform3D(Basis(), Vector3(x, low - 0.6, -s))
	var h := eave - low + 0.6; var wood := Color("a3342a"); var trim := Color("f0e6d4"); var logs := TownMesh.WOOD
	m.box(Vector3(-W, 0, -D), Vector3(W, h, D), wood, logs, 0.3, "tu")
	for e: float in [-1.0, 1.0]: # gavlarna
		m.tri(Vector3(e * W, h, e * D), Vector3(e * W, h, -e * D), Vector3(e * W, h + ridge - eave, 0), wood.darkened(0.08), logs)
		for z: float in [-1.0, 1.0]: m.box(Vector3(e * W - 0.14, 0, z * D - 0.14), Vector3(e * W + 0.14, h, z * D + 0.14), trim)
	for q: float in [-2.7, 2.7]: _window(m, q, h - 1.65, -D, trim)
	m.box(Vector3(-0.55, h - 2.35, -D - 0.08), Vector3(0.55, h - 0.25, -D), Color("2c4a3c")); m.box(Vector3(-0.68, h - 0.25, -D - 0.12), Vector3(0.68, h - 0.12, -D), trim)
	for e: float in [-1.0, 1.0]: # fönster i gavlarna
		m.quad(Vector3(e * (W + 0.03), h - 1.5, e * 0.6), Vector3(e * (W + 0.03), h - 1.5, -e * 0.6), Vector3(e * (W + 0.03), h - 0.5, -e * 0.6), Vector3(e * (W + 0.03), h - 0.5, e * 0.6), Color(0.5, 0.4, 0.2, 0.5), TownMesh.GLASS, 0.31)
	var rise := ridge - eave; var over := 0.75; var drop := rise * over / D; var th := 0.65
	for z: float in [-1.0, 1.0]: # snön på taket
		var a := Vector3(-W - 0.6, h - drop, z * (D + over)); var b := Vector3(W + 0.6, h - drop, z * (D + over)); var c := Vector3(W + 0.6, h + rise, 0); var d := Vector3(-W - 0.6, h + rise, 0); var up := Vector3.UP * th
		if z < 0.0: var t := a; a = b; b = t; t = c; c = d; d = t
		m.quad(a + up, b + up, c + up, d + up, Color.WHITE, SNOW); m.quad(a + Vector3.UP * 0.02, b + Vector3.UP * 0.02, b + up, a + up, Color.WHITE, SNOW)
		m.quad(b, a, d, c, Color("5a3a2c"))
		for e: Array in [[b, c], [d, a]]: m.quad(e[0], e[1], e[1] + up, e[0] + up, Color.WHITE, SNOW)
	m.box(Vector3(2.4, h + rise * 0.3, 0.9), Vector3(3.2, h + rise + 1.3, 1.7), Color("8c4a3a"), TownMesh.BRICK, 0.2); m.box(Vector3(2.3, h + rise + 1.3, 0.8), Vector3(3.3, h + rise + 1.55, 1.8), Color.WHITE, SNOW)
	m.commit(self, Street.town_material("town"), true)
	solid(Vector3(x, low - 1.0, -s), Vector3(W * 2.0, h - 0.3, D * 2.0))
	solid(Vector3(x + 2.8, eave, -s + 1.3), Vector3(0.9, 3.6, 0.9))
	var f := PackedVector3Array(); var o := m.at.origin + Vector3.UP * th
	for z: float in [-1.0, 1.0]:
		var a := o + Vector3(-W - 0.6, h - drop, z * (D + over)); var b := o + Vector3(W + 0.6, h - drop, z * (D + over)); var c := o + Vector3(W + 0.6, h + rise, 0); var d := o + Vector3(-W - 0.6, h + rise, 0)
		f.append_array([a, b, c, a, c, d] if z > 0.0 else [b, a, d, b, d, c])
	var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0
	var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.set_faces(f); cs.shape = sh; body.add_child(cs); add_child(body)


func _window(m: TownMesh, x: float, y: float, z: float, trim: Color) -> void:
	m.box(Vector3(x - 0.62, y - 0.12, z - 0.09), Vector3(x + 0.62, y + 1.12, z), trim)
	m.quad(Vector3(x + 0.5, y, z - 0.1), Vector3(x - 0.5, y, z - 0.1), Vector3(x - 0.5, y + 1.0, z - 0.1), Vector3(x + 0.5, y + 1.0, z - 0.1), Color(0.5, 0.4, 0.2, 0.5), TownMesh.GLASS, rng.randf())
	m.box(Vector3(x - 0.03, y, z - 0.14), Vector3(x + 0.03, y + 1.0, z - 0.1), trim); m.box(Vector3(x - 0.5, y + 0.47, z - 0.14), Vector3(x + 0.5, y + 0.53, z - 0.1), trim)


# ---------------------------------------------------------------- toppen

func _blob(m: TownMesh, p: Vector3, r: Vector3, col: Color, from := 0.0, to := PI) -> void:
	const K := 14; const L := 8
	for j in L:
		for i in K:
			var q := []
			for e: Vector2 in [Vector2(i, j + 1), Vector2(i + 1, j + 1), Vector2(i + 1, j), Vector2(i, j)]:
				var a := lerpf(from, to, e.y / L); var b := TAU * e.x / K
				q.append(p + Vector3(sin(a) * sin(b), cos(a), sin(a) * cos(b)) * r)
			m.quad(q[0], q[1], q[2], q[3], col)


## Helikoptern som släppte av en
func _heli() -> void:
	var at_ := spot(-10.0, 12.0)
	var root := Node3D.new(); add_child(root); root.global_position = at_ + Vector3.UP * 0.1; root.rotation.y = 0.75
	var m := TownMesh.new(); var dark := Color("23242c"); var cream := Color("f2e4c8")
	_blob(m, Vector3(0, 1.55, 0.2), Vector3(1.05, 1.02, 1.95), RED)
	_blob(m, Vector3(0, 1.62, 1.02), Vector3(0.93, 0.86, 1.30), Color("8fd2ee"))
	m.box(Vector3(-0.05, 1.55, 1.7), Vector3(0.05, 1.70, 2.345), RED)
	_blob(m, Vector3(0, 2.45, -0.2), Vector3(0.55, 0.38, 1.1), cream)
	m.beam(Vector3(0, 1.85, -1.4), Vector3(0, 2.15, -5.2), 0.17, RED)
	m.box(Vector3(-0.05, 2.0, -5.6), Vector3(0.05, 3.25, -4.95), cream); m.box(Vector3(-0.8, 2.12, -4.9), Vector3(0.8, 2.19, -4.5), RED)
	m.box(Vector3(0.12, 1.55, -5.33), Vector3(0.17, 2.85, -5.22), dark)
	for e: float in [-1.0, 1.0]:
		m.beam(Vector3(e * 0.95, 0.12, -1.5), Vector3(e * 0.95, 0.12, 1.9), 0.06, dark); m.beam(Vector3(e * 0.95, 0.12, 1.9), Vector3(e * 0.95, 0.38, 2.25), 0.06, dark)
		for z: float in [-0.8, 1.0]: m.beam(Vector3(e * 0.95, 0.12, z), Vector3(e * 0.5, 0.95, z), 0.05, dark)
	m.cyl(Vector3(0, 2.75, -0.1), 0.09, 0.09, 0.42, 6, dark)
	m.commit(root, Street.town_material("town"), true)
	rotor = Node3D.new(); root.add_child(rotor); rotor.position = Vector3(0, 3.18, -0.1); rotor.rotation = Vector3(0.03, 0.4, 0)
	var r := TownMesh.new(); r.box(Vector3(-4.6, 0, -0.16), Vector3(4.6, 0.05, 0.16), dark); r.box(Vector3(-0.16, 0.03, -4.6), Vector3(0.16, 0.08, 4.6), dark); r.box(Vector3(4.0, 0, -0.17), Vector3(4.62, 0.06, 0.17), Color("ffb21a")); r.box(Vector3(-4.62, 0, -0.17), Vector3(-4.0, 0.06, 0.17), Color("ffb21a"))
	r.commit(rotor, Street.town_material("town"), true)
	solid(root.position, Vector3(2.4, 2.6, 3.6), 0.75)
	solid(root.position + root.basis * Vector3(0, 1.6, -3.4), Vector3(0.5, 1.2, 4.0), 0.75)


## Käppar vid de stora kanterna, så att man ser var man ska hoppa mot vit snö. Målet är en båge på isen.
func _flags() -> void:
	var m := TownMesh.new()
	var list: Array[Vector2] = []
	for id: String in ["klippan", "stugan"]:
		var k: SnowField.Kicker = course.kicker_by_id[id]
		for e: float in [-1.0, 1.0]: list.append(Vector2(k.x - field.center(k.lip) + e * (k.width + 0.7), k.lip - 0.6))
	for u: float in [-14.0, 5.0]: list.append(Vector2(u, 45.5))
	for q in list:
		var p := spot(q.x, q.y)
		m.beam(p + Vector3.DOWN * 0.5, p + Vector3.UP * 2.4, 0.035, Color("d8a24a"))
		m.tri(p + Vector3(0, 2.35, 0), p + Vector3(0, 1.75, 0), p + Vector3(0.95, 2.0, 0.1), Color("ff5a1f")); m.tri(p + Vector3(0, 1.75, 0), p + Vector3(0, 2.35, 0), p + Vector3(0.95, 2.0, 0.1), Color("ff5a1f"))
	m.commit(self, Street.town_material("town"), true)
	var x := field.center(course.finish_s)
	put("arch", x, course.finish_s); put("banner", x, course.finish_s)
	for side: float in [-5.2, 5.2]: solid(Vector3(x + side, field.height(x + side, -course.finish_s), -course.finish_s), Vector3(0.4, 5, 0.7))


## Naturliga hopp har inga målade linjer, men Comic vill ha en nod att slå av och på
func _no_ink() -> void:
	ink = MeshInstance3D.new()
	add_child(ink)
