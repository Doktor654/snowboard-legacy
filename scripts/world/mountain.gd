class_name Mountain
extends Scenery
## Berget: helt opistat. Klippor, kuddar, ravin, grotta, skog och stuga. Formen ligger i data/berget.json, här blir den sten, trä och is.

const SHORE := 1536.0 ## Här slutar sjön
const ROCK := [Color("47527c"), Color("5a6792"), Color("39426a"), Color("6d7aa6")]
const SNOW := TownMesh.SNOW
const RED := Color("c03a30")
var rotor: Node3D
static var left := PackedVector2Array() ## Den aktiva linjen till vänster: s, u
var _tiles := {} ## Sten i bitar om 60 meter
var _full: Array[Vector3] = [] ## x, s, radie: här står det sten eller något annat, inga granar


func build(c: Course) -> void:
	course = c; field = c.field
	rng.seed = 11
	var root: Node3D = (load("res://assets/models/props.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		if mi.name != "sign_face": dress(mi.mesh)
		meshes[str(mi.name)] = mi.mesh
	root.free()
	left = PackedVector2Array()
	for p: Array in course.data.wild.get("left", []): left.append(Vector2(p[0], p[1]))
	for o in field.shapes:
		if o is SnowField.Cliff: _cliff(o)
		elif o is SnowField.Drift: _drift(o)
		elif o is SnowField.Pillow: _pillow(o)
		elif o is SnowField.Cave: _cave(o)
	_crags()
	_outcrops()
	_logs()
	_lake()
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


## Kantig sten med ett tjockt lock av snö. r = halva måtten
func rock(p: Vector3, r: Vector3, bare := false) -> void:
	var m := _tile(-p.z); const K := 7; const L := 4
	var turn := Basis(Vector3.UP, rng.randf() * TAU); var tone := _stone()
	var ring: Array[Array] = []
	for j in L + 1:
		var a := PI * 0.5 - (PI * 0.72) * j / L; var row := []
		for i in K:
			var b := TAU * (i + 0.5 * (j % 2)) / K; var g := rng.randf_range(0.84, 1.14)
			row.append(p + turn * (Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b)) * g * r) if j else p + Vector3(0, r.y * 1.02, 0))
		ring.append(row)
	for j in range(0 if bare else 1, L):
		for i in K:
			var k := (i + 1) % K; var col := tone.lerp(_stone(), 0.55)
			var a0: Vector3 = ring[j][i]; var a1: Vector3 = ring[j][k]; var b0: Vector3 = ring[j + 1][i]; var b1: Vector3 = ring[j + 1][k]
			if j == 0: m.tri(a0, b0, b1, col)
			elif j % 2 == 1: m.tri(a0, b0, a1, col); m.tri(a1, b0, b1, col.darkened(0.12))
			else: m.tri(a0, b0, b1, col); m.tri(a0, b1, a1, col.darkened(0.12))
	if not bare: _cap(m, p + Vector3.UP * r.y * 0.42, turn, Vector3(r.x * 1.03, r.y * 0.72, r.z * 1.03))


## Rundat snölock: kanten hänger ner lite olika mycket, undersidan är öppen
func _cap(m: TownMesh, p: Vector3, turn: Basis, r: Vector3) -> void:
	const K := 10; const L := 3
	var i0 := m.v.size(); var droop: Array[float] = []
	for i in K: droop.append(rng.randf_range(-0.30, 0.12))
	for j in L + 1:
		var a := PI * 0.5 * (1.0 - float(j) / L)
		for i in K:
			var b := TAU * i / K; var d := Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b))
			var q := d * r
			if j == L: q.y += droop[i] * r.y; q.x *= 0.97; q.z *= 0.97
			m.v.append(p + turn * q); m.n.append((turn * (d / r)).normalized()); m.c.append(Color.WHITE); m.u.append(Vector2(q.x, q.z)); m.u2.append(Vector2(SNOW, 0))
	for j in L:
		for i in K:
			var k := (i + 1) % K; var a := i0 + j * K + i; var b := i0 + j * K + k
			m.ix.append_array([a, a + K, b, b, a + K, b + K])


## En snöyta mellan raderna, med mjuka normaler uppåt
func _sheet(m: TownMesh, rows: Array[Array]) -> void:
	var k := rows[0].size(); var i0 := m.v.size(); var nr := PackedVector3Array(); nr.resize(rows.size() * k)
	for row in rows:
		for q: Vector3 in row: m.v.append(q); m.c.append(Color.WHITE); m.u.append(Vector2(q.x, q.z)); m.u2.append(Vector2(SNOW, 0))
	for r in range(1, rows.size()):
		for i in range(1, k):
			var a := r * k + i
			for f: Array in [[a - k - 1, a - k, a], [a - k - 1, a, a - 1]]:
				var n := (m.v[i0 + f[1]] - m.v[i0 + f[0]]).cross(m.v[i0 + f[2]] - m.v[i0 + f[0]]); var flip := n.y < 0.0
				if flip: n = -n
				for q: int in f: nr[q] += n
				m.ix.append_array([i0 + f[0], i0 + f[1], i0 + f[2]] if flip else [i0 + f[0], i0 + f[2], i0 + f[1]])
	for n in nr: m.n.append(n.normalized())


## Bergvägg av stora block i skikt, en tjock snökudde på varje hylla. line(t) ger [punkt på krönet, höjd nertill]; to = hitåt
## vetter väggen, run = så långt ut backens egen kant går.
func _blocks(line: Callable, t0: float, t1: float, to: Vector3, fall: float, run: float) -> void:
	var bands := clampi(roundi(fall / 2.9), 1, 4); var size := clampf(fall / 7.0, 0.42, 1.0)
	for b in bands:
		var t := t0 - rng.randf() * 3.0
		while t < t1:
			var wide := rng.randf_range(2.4, 6.4) * lerpf(0.55, 1.0, size); var a := maxf(t, t0); var c := minf(t + wide, t1); t += wide
			if c - a < 0.5: continue
			var pts: Array[Vector3] = []; var hs: Array[float] = []; var dev := 0.0; const N := 5
			for i in N:
				var l: Array = line.call(lerpf(a, c, i / float(N - 1))); pts.append(l[0]); hs.append((l[0] as Vector3).y - float(l[1]))
			if minf(hs[0], hs[-1]) < 0.6: continue
			for i in N: dev = maxf(dev, (pts[i] - pts[0].lerp(pts[-1], i / float(N - 1))).dot(to))
			var m := _tile(-pts[0].z); var jig := rng.randf_range(-0.42, 0.34) + 0.22 * sin(a * 0.23 + fall) if b > 0 else 0.0; var f0 := (b + jig) / bands; var f1 := minf((b + 1.45) / bands, 1.0)
			var o := dev + maxf(0.16 + b * 1.15 * size, run * f1 + 0.12) + rng.randf_range(0.0, 0.9) * size
			var tone := _stone().lerp(_stone(), rng.randf() * 0.6).darkened(0.05 * b); var tilt := rng.randf_range(-0.10, 0.10) * (c - a); var pinch := 0.03 if b == 0 else rng.randf_range(0.06, 0.16)
			var top: Array[Vector3] = []; var low: Array[Vector3] = []; var cut := [0.0, rng.randf_range(0.18, 0.42), rng.randf_range(0.55, 0.82), 1.0]
			for i in 4: # fyra hörn uppe och nere, aldrig rakt under varandra
				var f: float = cut[i]; var out := o + ([0.0, rng.randf_range(0.15, 0.55), rng.randf_range(0.15, 0.55), 0.0][i] as float) * size
				var ft := lerpf(pinch, 1.0 - pinch, f); var p := pts[0].lerp(pts[-1], ft); var h := lerpf(hs[0], hs[-1], ft)
				if b == 0: p.y = (line.call(lerpf(a, c, ft))[0] as Vector3).y - 0.05
				top.append(p + to * out + Vector3.DOWN * (h * f0 + (tilt * (ft - 0.5) if b > 0 else 0.0)))
				var fl := clampf(f + ([0.0, rng.randf_range(-0.14, 0.14), rng.randf_range(-0.14, 0.14), 0.0][i] as float), 0.0, 1.0); p = pts[0].lerp(pts[-1], fl)
				low.append(p + to * (out + rng.randf_range(0.15, 0.45) * size) + Vector3.DOWN * (lerpf(hs[0], hs[-1], fl) * f1 + 0.4))
			for i in 3: _quad_to(m, low[i], low[i + 1], top[i + 1], top[i], to, tone.darkened([0.0, 0.10, 0.22][i]) if i < 2 else tone.darkened(0.22))
			var back := to * (o + 0.6)
			_quad_to(m, low[0] - back, low[0], top[0], top[0] - back, pts[0] - pts[-1], tone.lightened(0.05)); _quad_to(m, low[3], low[3] - back, top[3] - back, top[3], pts[-1] - pts[0], tone.darkened(0.30))
			var th := rng.randf_range(0.75, 1.25) * size; var rows: Array[Array] = [[], [], [], [], []] # snön på hyllan: en kudde som väller ut över kanten
			for i in 9:
				var f := i / 8.0 * 3.0; var k := mini(int(f), 2); var p := top[k].lerp(top[k + 1], f - k); var e := sin(PI * lerpf(0.10, 0.90, i / 8.0)); var d := rng.randf_range(0.45, 1.5)
				if b == 0: e = lerpf(0.75, 1.0, e)
				for r in 5:
					var q: Vector3 = p + to * [0.03, 0.30, 0.24, -0.30, -o / size - 0.6][r] * size + Vector3.UP * th * e * ([-1.0 * d, -0.30, 0.36, 0.72, 0.80][r] if b else [-1.15 * d, -0.62, -0.10, 0.10, -0.10][r])
					rows[r].append(q)
			_sheet(m, rows)


func _quad_to(m: TownMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, to: Vector3, col: Color) -> void:
	_aim(m, a, b, c, to, col); _aim(m, a, c, d, to, col)


## Snövallen längs krönet och drivan vid foten
func _edges(line: Callable, t0: float, t1: float, to: Vector3, fall: float) -> void:
	var lip: Array[Vector3] = []; var wide: Array[float] = []; var foot: Array[Vector3] = []; var fr: Array[float] = []; var t := t0; var size := clampf(fall / 7.0, 0.35, 1.0)
	while t < t1 + 0.75:
		var l: Array = line.call(minf(t, t1)); var p: Vector3 = l[0]; var h := clampf((p.y - float(l[1])) / 2.0, 0.1, 1.0)
		var r := rng.randf_range(0.34, 0.5) * lerpf(0.65, 1.0, size) * h
		lip.append(p + Vector3.DOWN * r * 0.66); wide.append(r)
		var f := (1.1 + 0.8 * sin(t * 0.55 + fall) + rng.randf_range(-0.3, 0.6)) * lerpf(0.5, 1.15, size) * h; var q := p + to * (0.6 + 1.9 * size + f * 0.2)
		q.y = minf(field.height(q.x, q.z), field.height(q.x + to.x * f * 0.7, q.z + to.z * f * 0.7)) - f * 0.30; foot.append(q); fr.append(f)
		t += 1.5
	if lip.size() < 2: return
	_tile(-lip[0].z).ridge(lip, wide, Color.WHITE, SNOW); _tile(-lip[0].z).ridge(foot, fr, Color.WHITE, SNOW)


## Klippväggen under en kant tvärs över banan
func _cliff(c: SnowField.Cliff) -> void:
	var half_ := field.half(c.s)
	var u := maxf(c.u0, -half_ - 24.0); var end := minf(c.u1 + c.soft * 0.42, half_ + 24.0)
	for o in field.shapes: # klippan runt tunneln tar vid där gången går igenom
		if o is SnowField.Cave and c.s > o.s0 and c.s < o.s1: end = minf(end, (o as SnowField.Cave).mid(c.s) - o.w - 1.6)
	var line := func(t: float) -> Array:
		var e := c.edge(t); var x := field.center(c.s) + t
		return [Vector3(x, field.height(x, -(e - 0.12)), -(e - 0.05)), field.height(x, -(e + c.run_at(t) + 0.8)) - 0.6]
	_blocks(line, u, end, Vector3.FORWARD, c.fall, 0.5); _edges(line, u, end, Vector3.FORWARD, c.fall)


## Hyllan under en driva, och stenar som sticker upp vid sidan så att man ser den uppifrån
func _drift(d: SnowField.Drift) -> void:
	var half_ := field.half(d.s); var a := maxf(d.u - d.l + d.soft * 0.3, -half_ - 22.0); var b := d.u + d.r - d.soft * 0.35; var fall := d.up + d.kick
	var line := func(t: float) -> Array:
		var e := d.edge(t); var x := field.center(e) + t
		return [Vector3(x, field.height(x, -(e - 0.12)), -(e - 0.05)), field.height(x, -(e + d.run_() + 0.8)) - 0.5]
	_blocks(line, a, b, Vector3.FORWARD, fall, d.run_()); _edges(line, a, b, Vector3.FORWARD, fall)
	if fall < 2.6: return
	var r := clampf(fall * 0.26, 0.8, 1.9)
	for q: Array in [[d.u + d.r - d.soft * 0.10, 0.6, 1.0], [d.u + d.r - d.soft * 0.45, 2.6, 0.62], [d.u + d.r + 0.4, -2.2, 0.55]]:
		var s: float = d.s + q[1]; var k: float = r * q[2]; var p := spot(q[0], s, k * 0.15); rock(p, Vector3(k, k * 0.95, k)); _full.append(Vector3(p.x, s, k + 1.5))


## Stenen under kudden sticker fram på framsidan
func _pillow(p: SnowField.Pillow) -> void:
	if p.h < 1.9: return
	var m := _tile(p.s); const K := 9; var last: Array[Vector3] = []
	for i in K + 1: # en bred stenyta under snölocket, från sida till sida
		var a := lerpf(-1.12, 1.12, float(i) / K); var out := p.front * (cos(a) * 0.97 + 0.10); var b := sin(a) * p.w * 0.95
		var foot := field.height(field.center(p.s) + p.u + b, -(p.s + out + 0.5)); var h := p.h * (0.62 + rng.randf_range(-0.10, 0.12)) * cos(a * 1.36)
		var x := field.center(p.s) + p.u + b; var col: Array[Vector3] = []
		for j in 4:
			var t := j / 3.0
			col.append(Vector3(x + rng.randf_range(-0.2, 0.2), foot + lerpf(h, -0.5, t), -(p.s + out * lerpf(0.80, 1.0, t) + rng.randf_range(0.0, 0.35) + 0.12 * t)))
		if last.size():
			var tone := _stone()
			for j in 3: m.tri(last[j], col[j + 1], last[j + 1], tone); m.tri(last[j], col[j], col[j + 1], tone.darkened(0.14))
		last = col


## Hällar i dalsidorna: långa bergväggar i skikt som vetter ner mot åket, med backens snö ovanpå. Alltid utanför kanterna.
func _crags() -> void:
	var s := -26.0
	while s < field.ice.x - 10.0:
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.22: continue
			var h := rng.randf_range(2.6, 7.5) * (0.8 if s > 940.0 else 1.0); var long := h * rng.randf_range(1.9, 3.2); var s0 := s + rng.randf_range(0.0, 24.0)
			var out := rng.randf_range(9.0, 15.0) if rng.randf() < 0.55 else rng.randf_range(17.0, 34.0)
			if s0 < 20.0: out = maxf(out, 13.0)
			var to := Vector3(-side, 0, -rng.randf_range(0.25, 0.75)).normalized(); var seed_ := rng.randf() * 9.0
			var line := func(t: float) -> Array:
				var q := s0 + t; var x := field.center(s0) + side * (field.half(s0) + out + t * to.z / -absf(to.x))
				var g := field.height(x, -q); var f := t / long
				return [Vector3(x, g + h * pow(maxf(sin(PI * f), 0.0), 0.55) * (0.86 + 0.14 * sin(t * 0.7 + seed_)), -q), minf(g, field.height(x + to.x * 2.5, -q + to.z * 2.5)) - 0.6]
			if absf((line.call(long)[0] as Vector3).x) > 92.0: continue
			_blocks(line, 0.0, long, to, h, 0.0); _edges(line, 0.0, long, to, h)
			var rows: Array[Array] = [[], [], [], []]; var n := maxi(4, int(long / 1.8)); var m := _tile(s0)
			for i in n + 1: # snön från krönet och in i backen bakom
				var p: Vector3 = line.call(long * i / n)[0]; var d := 0.5
				while d < 16.0 and field.height(p.x - to.x * d, p.z - to.z * d) < p.y - 0.15: d += 0.5
				var e := p - to * (d + 0.4); e.y = field.height(e.x, e.z) - 0.3
				rows[0].append(p + to * 0.12 + Vector3.DOWN * 0.1); rows[1].append(p + Vector3.UP * 0.30); rows[2].append(p.lerp(e, 0.5) + Vector3.UP * 0.35); rows[3].append(e)
				_full.append(Vector3(p.x, -p.z, 2.6)); _full.append(Vector3(p.lerp(e, 0.5).x, -p.lerp(e, 0.5).z, 2.2))
				if out < 13.0 and i < n: solid(p + to * -0.8 + Vector3.DOWN * (h + 0.5), Vector3(2.0, h + 0.4, long / n + 0.6))
			_sheet(m, rows)
			for i in rng.randi_range(1, 3): # block som ramlat ner nedanför
				var p: Vector3 = line.call(long * rng.randf())[0] + to * rng.randf_range(2.6, 5.0); var k := rng.randf_range(0.5, 1.3)
				if absf(p.x - field.center(-p.z)) < field.half(-p.z) + 3.5: continue
				p.y = field.height(p.x, p.z) + k * 0.1; rock(p, Vector3(k, k * 0.85, k * 1.1)); _full.append(Vector3(p.x, -p.z, k + 1.0))
		s += rng.randf_range(38.0, 56.0)


## Lösa block längs åsarna, alltid utanför åket
func _outcrops() -> void:
	for i in 90:
		var s := rng.randf_range(-40.0, field.length + 20.0); var side := -1.0 if rng.randf() < 0.5 else 1.0
		var out := 5.0 + pow(rng.randf(), 0.8) * 46.0
		var u := side * (field.half(s) + out)
		if absf(field.center(s) + u) > 94.0 or s > field.ice.x - 20.0 and out < 14.0: continue
		var big := lerpf(0.9, 2.8, rng.randf() * smoothstep(5.0, 30.0, out))
		var p := spot(u, s)
		if _full.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.y - s).length() < q.z + big): continue
		rock(p, Vector3(big * rng.randf_range(0.9, 1.4), big * rng.randf_range(0.7, 1.3), big * rng.randf_range(0.9, 1.3))); _full.append(Vector3(p.x, s, big + 1.0))
		if out < 11.0: solid(p - Vector3.UP, Vector3(big * 1.5, big * 2.0 + 1.0, big * 1.5))
	for a: Array in [[-26.5, 598, 1.4], [13.0, 604, 1.2], [23.5, 742, 1.5]]: # några ensamma stenar bredvid ravinen, aldrig i en linje
		var p := spot(a[0], a[1]); var r: float = a[2]
		rock(p + Vector3.UP * 0.1, Vector3(r, r * 0.95, r)); solid(p - Vector3.UP * 0.5, Vector3(r * 1.5, r * 1.2 + 0.5, r * 1.5)); _full.append(Vector3(p.x, a[1], r + 1.5))


# ---------------------------------------------------------------- stockar

const BARK := [Color("5b4336"), Color("6d5140"), Color("4a362e")]

## En omkullfallen gran: stam med kvistar, spretiga ändar och snö i fläckar ovanpå
func _trunk(a: Vector3, b: Vector3, r0: float, r1: float, snow := 1.0) -> void:
	var m := _tile(-a.z); var f := (b - a).normalized(); var side := f.cross(Vector3.UP).normalized(); var up := side.cross(f); var long := a.distance_to(b)
	var n := maxi(3, int(long / 1.6)); const K := 8; var last: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / n; var c := a.lerp(b, t); var r := lerpf(r0, r1, t); var row: Array[Vector3] = []
		for k in K:
			var w := TAU * (k + 0.5) / K; row.append(c + (side * cos(w) + up * sin(w)) * r * (1.0 if sin(w) > 0.7 else rng.randf_range(0.9, 1.08)))
		if last.size():
			for k in K:
				var q := (k + 1) % K; var w := TAU * (k + 1.0) / K; var out := side * cos(w) + up * sin(w)
				_quad_to(m, last[k], last[q], row[q], row[k], out, BARK[k % 3])
		last = row
		if i > 0 and i < n and rng.randf() < 0.75: # avbrutna kvistar åt sidorna
			var w := rng.randf_range(-0.5, 0.35); var s_ := side * (1.0 if rng.randf() < 0.5 else -1.0); var d := (s_ + up * w + f * 0.4).normalized()
			m.beam(c + d * r * 0.7, c + d * (r + rng.randf_range(0.25, 0.9)), 0.045, BARK[2])
	for e: Array in [[a, -f, r0], [b, f, r1]]: # ändarna: ljus ved
		for k in K:
			var w0 := TAU * (k + 0.5) / K; var w1 := TAU * (k + 1.5) / K; var c: Vector3 = e[0]; var r: float = e[2]
			_aim(m, c + (e[1] as Vector3) * 0.12, c + (side * cos(w0) + up * sin(w0)) * r, c + (side * cos(w1) + up * sin(w1)) * r, e[1], Color("d9a55c"))
	if snow <= 0.0: return
	var g := 0.4
	while g < long - 1.0:
		var l := minf(rng.randf_range(1.2, 3.4), long - 0.3 - g); var pts: Array[Vector3] = []; var rs: Array[float] = []
		for i in 5:
			var c := a.lerp(b, (g + l * i / 4.0) / long); var r := lerpf(r0, r1, (g + l * i / 4.0) / long); pts.append(c + up * r * 0.62); rs.append(r * [0.35, 0.85, 0.95, 0.8, 0.3][i] * snow)
		m.ridge(pts, rs, Color.WHITE, SNOW); g += l + rng.randf_range(0.3, 1.2)


## Stockarna man kan åka på, och några som ligger i skydd under kanterna
func _logs() -> void:
	for r in course.rails:
		var a := r.points[0]; var b := r.points[-1]; var up := Vector3.DOWN * 0.30
		_trunk(a + up, b + up, 0.31, 0.25, 0.0)
		var d := 1.5
		while d < r.length: # snö i flankerna och under, så att den ligger på något
			var p := r.at(d); var h := p.y - field.height(p.x, p.z)
			if h > 0.45: _trunk(Vector3(p.x - 0.9, p.y - 0.62, p.z + 0.1), Vector3(p.x + 0.95, p.y - 0.66, p.z - 0.25), 0.14, 0.11)
			d += 5.5
	for id: String in ["puckeln", "gläntan", "skogsstupet"]:
		for o in field.shapes:
			if o is SnowField.Drift and (o as SnowField.Drift).id == id:
				var q := o as SnowField.Drift; var a := spot(q.u - q.r * 0.75, q.s + 2.0, 0.28); var b := spot(q.u + q.r * 1.15, q.s + 2.9, 0.34)
				_trunk(a, b, 0.36, 0.24); _full.append(Vector3(b.x, q.s + 3.0, 2.0))


# ---------------------------------------------------------------- tunneln

## En triangel vars framsida pekar åt hållet to
func _aim(m: TownMesh, a: Vector3, b: Vector3, c: Vector3, to: Vector3, col: Color, pat := 0) -> void:
	if (b - a).cross(c - a).dot(to) < 0.0: m.tri(a, c, b, col, pat)
	else: m.tri(a, b, c, col, pat)


## Mjuk snöyta mellan raderna. Normalerna räknas ur formen, to = en punkt på den sida man ser ytan från
func _skin(m: TownMesh, rows: Array[Array], to: Array[Vector3]) -> void:
	var k := rows[0].size(); var i0 := m.v.size(); var nr := PackedVector3Array(); nr.resize(rows.size() * k); var arc := 0.0
	for r in rows.size():
		for i in k:
			if i == 0: arc = 0.0
			else: arc += (rows[r][i] as Vector3).distance_to(rows[r][i - 1])
			m.v.append(rows[r][i]); m.c.append(Color.BLACK); m.u.append(Vector2(arc, -(rows[r][i] as Vector3).z)); m.u2.append(Vector2.ZERO)
	for r in range(1, rows.size()):
		for i in range(1, k):
			var a := r * k + i
			for t: Array in [[a - k - 1, a - k, a], [a - k - 1, a, a - 1]]:
				var p: Vector3 = m.v[i0 + t[0]]; var n := (m.v[i0 + t[1]] - p).cross(m.v[i0 + t[2]] - p)
				var flip := n.dot(to[r] - p) < 0.0
				if flip: n = -n
				for q: int in t: nr[q] += n
				m.ix.append_array([i0 + t[0], i0 + t[1], i0 + t[2]] if flip else [i0 + t[0], i0 + t[2], i0 + t[1]])
	for n in nr: m.n.append(n.normalized())


## Hemlig tunnel, helt i snö: från ravinen syns bara ett hål i sidan. Längre in öppnar den sig till en sal med istappar
## och blått ljus genom snön.
func _cave(c: SnowField.Cave) -> void:
	const K := 28; const L := 20
	var m := TownMesh.new(); var front := TownMesh.new(); var ice := TownMesh.new(); var n := int(roundf(c.roof.y - c.roof.x))
	var inn: Array[Array] = []; var hub: Array[Vector3] = []; var mids: Array[Vector3] = []
	var lid := PackedVector3Array(); var row0 := PackedVector3Array(); var roofs: Array[float] = []
	for r in n + 1:
		var s := lerpf(c.roof.x + 0.02, c.roof.y - 0.02, float(r) / n); var u := c.mid(s); var x := field.center(s) + u; var floor_ := field.height(x, -s)
		var w := c.wide(s); var tall := c.tall(s); var a_: Array[Vector3] = []
		for i in K + 1:
			var a := PI * i / K; var sn := sin(a); var up := pow(sn, 0.72)
			var lump := 0.10 * sin(s * 0.55 + a * 3.0) * sin(a * 2.0 - s * 0.21) + 0.05 * sin(s * 1.3 - a * 5.0) # hoptryckt snö, aldrig helt slätt
			var foot := 1.25 * exp(-pow(up * tall / 0.9, 1.3)) # väggen rinner ut i golvet som en driva
			var px := -cos(a) * (w + 0.3) * (1.0 - lump * 0.35); px -= signf(px) * foot * smoothstep(0.5, 2.0, absf(px))
			a_.append(Vector3(x + px, floor_ - 0.12 + (tall + 0.12) * up * (1.0 - lump * 0.45 * sn), -s))
		inn.append(a_); mids.append(Vector3(x, floor_, -s)); hub.append(Vector3(x, floor_ + tall * 0.45, -s))
		var row := PackedVector3Array(); var span := w + 3.0; var top := INF
		for i in L + 1: # taket som man åker på: marken som den var
			var du := lerpf(-span, span, float(i) / L); var q := Vector3(x + du, 0, -s); q.y = field.height(q.x, q.z) - c.at(s, u + du)
			if absf(du) < w + 0.6: top = minf(top, q.y)
			q.y += 0.03 if i > 0 and i < L else -0.25
			row.append(q)
		roofs.append(top)
		if row0.size():
			for i in L: lid.append_array([row0[i], row[i], row[i + 1], row0[i], row[i + 1], row0[i + 1]])
		row0 = row
	_skin(m, inn, hub)
	for e: Array in [[0, 1.0], [n, -1.0]]: # snöväggen runt hålet, rundad mot öppningen och mot krönet
		var r: int = e[0]; var way := Vector3(0, 0, e[1]); var s := -mids[r].z; var face: Array[Array] = []; var to: Array[Vector3] = []; var half_ := c.w + 2.6
		for j in 7:
			var t := j / 6.0; var row: Array[Vector3] = []
			for i in K + 1:
				var p: Vector3 = inn[r][i]; var f := float(i) / K; var fx := clampf((f - 0.25) * 4.0 - 1.0, -1.0, 1.0); var bx := mids[r].x + fx * half_
				var ty := field.height(bx, -s) - c.at(s, bx - field.center(s)) + 0.04
				var q := Vector3(bx, lerpf(mids[r].y - 0.3, ty, smoothstep(0.0, 1.0, minf(minf(f, 1.0 - f) * 4.0, 1.0))), -s)
				row.append(p.lerp(q, t) + way * (0.75 * pow(sin(t * PI), 0.6)))
			face.append(row); to.append(mids[r] + way * 80.0 + Vector3.UP * 4.0)
		_skin(front, face, to)
	for r in range(8, n - 5): # istappar i klungor, sittande fast en bit in i taket
		var s := -mids[r].z; var hall := c.hall(s)
		if hall < 0.25 or sin(s * 0.9) < -0.1: continue
		for side: float in [-1.0, 1.0]:
			var i0 := K / 2 + int(side * rng.randi_range(2, 6))
			for k in rng.randi_range(2, 4):
				var p := (inn[r][i0] as Vector3).lerp(inn[r + 1][i0 + int(side)], rng.randf()) + Vector3(rng.randf_range(-0.25, 0.25), 0.75, 0)
				var w := rng.randf_range(0.13, 0.30); var tip := p + Vector3(0, -0.95 - rng.randf_range(0.6, 2.4) * (w / 0.30) * hall, 0)
				p.y = minf(p.y, roofs[r] - 0.5)
				for j in 6:
					var a := TAU * j / 6.0; var b := TAU * (j + 1) / 6.0; var d0 := Vector3(cos(a), 0, sin(a)) * w; var d1 := Vector3(cos(b), 0, sin(b)) * w
					_aim(ice, p + d0, p + d1, tip, d0 + d1, Color([Color("d8f3ff"), Color("9ad6fb"), Color("6db4f0")][j % 3], 0.045))
	ice.commit(self, Street.town_material("town"))
	var mat := _snow_mat()
	front.commit(self, mat, true)
	var cm: ShaderMaterial = _mats.get("cave"); var glow: Array[Vector4] = []
	if cm == null:
		cm = ShaderMaterial.new(); cm.shader = load("res://shaders/snow_cave.gdshader"); cm.set_shader_parameter("fine_tex", load("res://assets/textures/snow_fine.png")); _mats["cave"] = cm
	cm.set_shader_parameter("ends", Vector2(-c.roof.x, -c.roof.y))
	m.commit(self, cm, true)
	_lid(lid, mat)
	for a: Array in [[0.36, -2.0, 6.0], [0.50, 1.5, 7.0], [0.66, -1.0, 5.5]]: # dagsljus som tränger genom snön i salen
		var s := lerpf(c.roof.x, c.roof.y, a[0]); var l := OmniLight3D.new()
		l.light_color = Color("58d2ff"); l.light_energy = 5.0; l.omni_range = 9.5; l.omni_attenuation = 1.0; l.shadow_enabled = false; l.light_cull_mask = 0xFFFFF & ~4
		l.distance_fade_enabled = true; l.distance_fade_begin = 80.0; l.distance_fade_length = 30.0
		add_child(l); l.global_position = spot(c.mid(s) + a[1], s, c.tall(s) - 3.2)
		var g := spot(c.mid(s) + a[1] * 1.3, s, c.tall(s)); glow.append(Vector4(g.x, g.y, g.z, a[2]))
	glow.append(Vector4(0, 9999, 0, 1)); cm.set_shader_parameter("thin", glow)
	for r in range(0, n, 2): # väggar och tak att slå i, alltid under snötaket
		var q := mini(r + 2, n); var a := mids[r]; var b := mids[q]; var mid := (a + b) * 0.5; var len_ := absf(a.z - b.z) + 0.3; var yaw := atan2(a.x - b.x, a.z - b.z)
		var s := -mid.z; var w := c.wide(s); var low := minf(a.y, b.y) - 1.0; var top := minf(roofs[r], roofs[q]) - 0.7; var up := maxf(a.y, b.y) + c.tall(s) - 0.1
		for side: float in [-1.0, 1.0]: solid(Vector3(mid.x + side * (w + 1.35), low, mid.z), Vector3(1.8, maxf(top - low, 0.5), len_), yaw)
		solid(Vector3(mid.x, up, mid.z), Vector3((w + 1.0) * 2.0, maxf(top - up, 0.1), len_), yaw)


## Samma snö som resten av berget
func _snow_mat() -> ShaderMaterial:
	if _mats.has("cave_top"): return _mats["cave_top"]
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/snow.gdshader"); _mats["cave_top"] = sm
	for k: String in ["fine", "wind", "broken"]: sm.set_shader_parameter(k + "_tex", load("res://assets/textures/snow_%s.png" % k))
	sm.set_shader_parameter("track_rect", Vector4(9000, 9000, 1, 1)); sm.set_shader_parameter("sun_dir", Atmosphere.sun_dir())
	return sm


## Snön ovanpå tunneln
func _lid(cover: PackedVector3Array, mat: ShaderMaterial) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0)
	for p in cover: st.set_color(Color.BLACK); st.add_vertex(p)
	st.index(); st.generate_normals()
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat; mi.layers = 4 # ljuset nerifrån når inte hit
	add_child(mi)
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0
	var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.set_faces(cover); cs.shape = sh
	b.add_child(cs); add_child(b)


# ---------------------------------------------------------------- skogen

## Den aktiva linjen till vänster, u vid s
static func left_line(s: float) -> float:
	for i in range(1, left.size()):
		if s < left[i].x: return lerpf(left[i - 1].y, left[i].y, smoothstep(left[i - 1].x, left[i].x, s))
	return left[-1].y if left.size() else -17.0


## Tre fria vägar genom skogen: u för den galna, den i mitten och den lugna
static func lanes(s: float) -> Array[float]:
	return [left_line(s), 0.5 + 3.5 * sin(s / 26.0 + 1.0), 21.0 + 3.5 * sin(s / 34.0)]


func _woods() -> void:
	var trees := []; var taken := {}
	var body := StaticBody3D.new(); body.collision_layer = 2; body.collision_mask = 0
	add_child(body)
	var cyl := CylinderShape3D.new(); cyl.radius = 0.32; cyl.height = 6.0
	var cabin: float = course.kicker_by_id.stugan.lip
	var fly: Array[Vector3] = [] # rakt fram från varje kant: s, x, så långt man kan flyga
	for o in field.shapes:
		if o is SnowField.Drift: fly.append(Vector3(o.s, field.center(o.s) + o.u, 80.0))
	for i in 6400:
		var s := rng.randf_range(215.0, field.length + 145.0)
		var u := rng.randf_range(-92.0, 92.0); var half_ := field.half(s); var out := absf(u) - half_
		var want := 0.0 # hur tät skogen är här
		if out > 3.0: want = lerpf(lerpf(0.03, 0.10, smoothstep(215.0, 400.0, s)), 0.75, smoothstep(560.0, 960.0, s))
		if s > 948.0 and s < 1165.0 and out <= 3.0:
			want = 0.62 * smoothstep(948.0, 975.0, s) * (1.0 - smoothstep(1140.0, 1165.0, s))
			for l in lanes(s):
				if absf(u - l) < 3.1: want = 0.0
			if s < 1000.0 and absf(u - lerpf(11.0, lanes(s)[2], smoothstep(925.0, 992.0, s))) < 4.6: want = 0.0 # vägen ut ur grottan
		elif s > SHORE + 6.0: want = 0.85 * smoothstep(SHORE + 6.0, SHORE + 24.0, s) # andra stranden
		elif out <= 3.0: continue
		if s > field.ice.x - 12.0 and s < SHORE + 6.0 and out < 6.0 or rng.randf() > want: continue
		if absf(s - cabin - 8.0) < 26.0 and absf(u + 4.0) < 16.0: continue
		var x := field.center(s) + u
		if absf(x) > 97.0: continue
		var near := false; var gap := 2.7 if out <= 3.0 else 2.2
		var cell := Vector2i(int(floor(x / 3.0)), int(floor(s / 3.0)))
		for a in 3:
			for b in 3:
				for q: Vector2 in taken.get(cell + Vector2i(a - 1, b - 1), []):
					if q.distance_to(Vector2(x, s)) < gap: near = true
		if near or _full.any(func(q: Vector3) -> bool: return absf(q.y - s) < q.z and Vector2(q.x - x, q.y - s).length() < q.z): continue
		if fly.any(func(q: Vector3) -> bool: return s > q.x - 24.0 and s < q.x + q.z and absf(x - q.y) < 5.0): continue
		if not taken.has(cell): taken[cell] = []
		taken[cell].append(Vector2(x, s))
		var kind: String = "tree_a" if rng.randf() < 0.5 else ("tree_b" if rng.randf() < 0.6 else "tree_c")
		var sc := rng.randf_range(0.75, 1.3); var p := Vector3(x, field.height(x, -s) - 0.35, -s)
		trees.append([kind, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.15), sc)), p)])
		if out < 22.0:
			var cs := CollisionShape3D.new(); cs.shape = cyl
			body.add_child(cs); cs.position = p + Vector3.UP * 2.5
	var q := field.ice.x + 14.0
	while q < SHORE - 6.0: # ruskor: små granar på rad som märker vintervägen
		for e: float in [-8.0, 8.0]:
			var sc := rng.randf_range(0.17, 0.23); trees.append(["tree_c", Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), spot(e + rng.randf_range(-0.5, 0.5), q + rng.randf_range(-1.5, 1.5), -0.05))])
		q += 13.0
	plant(trees)


# ---------------------------------------------------------------- sjön

## Litet timmerhus med tjock snö på taket. yaw = åt vilket håll dörren vetter, 0 = uppför
func _shed(p: Vector3, yaw: float, w: float, d: float, h: float, col: Color, hard := true) -> TownMesh:
	var m := TownMesh.new(); m.at = Transform3D(Basis(Vector3.UP, yaw), p); var trim := Color("f0e6d4"); var rise := w * 0.42
	m.box(Vector3(-w, -0.8, -d), Vector3(w, h, d), col, TownMesh.WOOD, 0.3, "tu")
	for z: float in [-1.0, 1.0]:
		m.tri(Vector3(-w * z, h, d * z), Vector3(w * z, h, d * z), Vector3(0, h + rise, d * z), col.darkened(0.1), TownMesh.WOOD)
		for x: float in [-1.0, 1.0]: m.box(Vector3(x * w - 0.08, -0.8, z * d - 0.08), Vector3(x * w + 0.08, h, z * d + 0.08), trim)
	m.box(Vector3(-w * 0.62, 0, d), Vector3(-w * 0.62 + 0.8, 1.75, d + 0.06), Color("2c4a3c"))
	m.box(Vector3(w * 0.12, 0.75, d), Vector3(w * 0.12 + 0.86, 1.61, d + 0.05), trim)
	m.quad(Vector3(w * 0.12 + 0.07, 0.82, d + 0.07), Vector3(w * 0.12 + 0.79, 0.82, d + 0.07), Vector3(w * 0.12 + 0.79, 1.54, d + 0.07), Vector3(w * 0.12 + 0.07, 1.54, d + 0.07), Color(0.5, 0.4, 0.2, 0.5), TownMesh.GLASS, 0.31)
	var rows: Array[Array] = []; var e := w + 0.45; var low := h - rise * 0.45 / w # taket: en rundad snömatta från takfot till takfot
	for q: Array in [[-1.0, -0.06], [-1.05, 0.22], [-0.9, 0.48], [-0.5, 0.50], [0.0, 0.42], [0.5, 0.50], [0.9, 0.48], [1.05, 0.22], [1.0, -0.06]]:
		var row := []; var y := lerpf(h + rise, low, minf(absf(q[0]), 1.0)) + float(q[1])
		for k in 5: row.append(m.at * Vector3(e * float(q[0]), y - (0.16 if k in [0, 4] else 0.0), lerpf(-d - 0.4, d + 0.4, k / 4.0)))
		rows.append(row)
	_sheet(m, rows)
	for z: float in [-1.0, 1.0]: # gaveln på snön och takets kant
		for x: float in [-1.0, 1.0]:
			var a := Vector3(x * e, low - 0.06, z * (d + 0.4)); var b := Vector3(0, h + rise - 0.06, z * (d + 0.4)); var up := Vector3.UP * 0.34
			if x * z < 0.0: m.quad(a, b, b + up, a + up, Color.WHITE, SNOW)
			else: m.quad(b, a, a + up, b + up, Color.WHITE, SNOW)
	m.box(Vector3(w * 0.35, h, -d * 0.4), Vector3(w * 0.35 + 0.45, h + rise + 0.75, -d * 0.4 + 0.45), Color("6b6f80"), TownMesh.BRICK, 0.2); m.box(Vector3(w * 0.35 - 0.06, h + rise + 0.75, -d * 0.4 - 0.06), Vector3(w * 0.35 + 0.51, h + rise + 0.95, -d * 0.4 + 0.51), Color.WHITE, SNOW)
	if hard: solid(p + Vector3.DOWN * 0.5, Vector3(w * 2.0, h + 1.0, d * 2.0), yaw)
	_full.append(Vector3(p.x, -p.z, maxf(w, d) + 3.0))
	return m


## Hål i isen med en vall av snö runt om
func _hole(m: TownMesh, p: Vector3, r: float) -> void:
	var pts: Array[Vector3] = []; var rs: Array[float] = []
	for i in 13:
		var a := TAU * i / 12.0; var d := Vector3(cos(a), 0, sin(a)); pts.append(p + d * r * 1.12 + Vector3.DOWN * 0.03); rs.append(r * 0.13 + rng.randf() * 0.03)
		if i < 12: m.tri(p + Vector3.UP * 0.035, p + Vector3(cos(a + TAU / 12.0), 0, sin(a + TAU / 12.0)) * r * 1.1 + Vector3.UP * 0.035, p + d * r * 1.1 + Vector3.UP * 0.035, Color("0d2f63"))
	m.ridge(pts, rs, Color.WHITE, SNOW)


## Bastun på stranden med vak och ved, pimpelfiskarnas grejer på isen, och ruskor som märker vintervägen över till stugan på andra sidan
func _lake() -> void:
	var town := Street.town_material("town"); var wood := Color("8a5a3a"); var dark := Color("23242c")
	var m := _shed(spot(-29.0, 1424.0), -0.95, 2.2, 1.9, 2.05, Color("6d3f33"))
	for i in 9: # veden bredvid dörren
		var q := Vector3(2.55, 0.14 + 0.24 * (i % 3), -1.4 + 0.5 * (i / 3)); m.beam(q, q + Vector3(0.0, 0.0, 0.42), 0.11, Color("c08a52") if i % 2 else wood)
	m.box(Vector3(2.35, 0.86, -1.5), Vector3(2.85, 1.05, 0.15), Color.WHITE, SNOW)
	m.commit(self, town, true)
	m = TownMesh.new(); var vak := spot(-20.5, 1431.0)
	_hole(m, vak, 1.35)
	for e: float in [-0.28, 0.28]: m.beam(vak + Vector3(-1.0, 0.75, e), vak + Vector3(-0.55, -0.3, e), 0.04, wood) # stegen
	for i in 3: m.beam(vak + Vector3(-1.0 + 0.13 * i, 0.68 - 0.27 * i, -0.28), vak + Vector3(-1.0 + 0.13 * i, 0.68 - 0.27 * i, 0.28), 0.03, wood)
	for q: Vector3 in [Vector3(1.9, 0, 0.8), Vector3(2.4, 0, 0.1), Vector3(2.0, 0.42, 0.45)]: # isblocken man sågat upp
		m.box(vak + q, vak + q + Vector3(0.75, 0.42, 0.55), Color("a9dcff"))
	var fish := spot(17.0, 1440.0)
	for a: Array in [[0.0, 0.0, 0.16], [2.4, 1.6, 0.15], [-1.9, 2.3, 0.15], [0.9, 4.1, 0.16]]:
		var p := fish + Vector3(a[0], 0, a[1]); p.y = field.height(p.x, p.z); _hole(m, p, a[2])
		m.beam(p + Vector3(0.42, 0.04, 0.0), p + Vector3(0.10, 0.52, 0.0), 0.014, Color("e2541f")); m.beam(p + Vector3(0.10, 0.52, 0.0), p + Vector3(0.0, 0.03, 0.0), 0.004, dark)
	for a: Array in [[0.9, 0.5, Color("f2b51d"), 0.34], [3.2, 2.2, Color("2f6f73"), 0.42], [1.5, 0.1, Color("f2b51d"), 0.34]]: # ölbackar att sitta på
		var p := fish + Vector3(a[0], 0, a[1]); p.y = field.height(p.x, p.z); m.box(p + Vector3(-0.22, 0, -0.17), p + Vector3(0.22, a[3], 0.17), a[2]); m.box(p + Vector3(-0.18, a[3], -0.13), p + Vector3(0.18, float(a[3]) + 0.05, 0.13), dark)
	_scooter(m, spot(22.5, 1432.0), 2.5)
	m.commit(self, town, true)
	_shed(spot(5.0, SHORE + 18.0, 0.2), 0.12, 3.4, 2.6, 2.4, Color("a3342a"), false).commit(self, town, false)


## Snöskoter med pulka
func _scooter(m: TownMesh, p: Vector3, yaw: float) -> void:
	var was := m.at; m.at = Transform3D(Basis(Vector3.UP, yaw), p); var dark := Color("23242c"); var hot := Color("ffb21a")
	m.box(Vector3(-0.22, 0.08, -1.5), Vector3(0.22, 0.42, 0.35), dark) # bandet
	m.box(Vector3(-0.28, 0.42, -1.45), Vector3(0.28, 0.72, -0.15), Color("3a2c46")) # sitsen
	m.box(Vector3(-0.42, 0.30, -0.15), Vector3(0.42, 0.80, 0.75), hot)
	m.quad(Vector3(-0.42, 0.30, 1.35), Vector3(0.42, 0.30, 1.35), Vector3(0.42, 0.80, 0.75), Vector3(-0.42, 0.80, 0.75), hot.lightened(0.15))
	for e: float in [-1.0, 1.0]:
		m.tri(Vector3(e * 0.42, 0.30, 0.75), Vector3(e * 0.42, 0.30, 1.35) if e > 0.0 else Vector3(e * 0.42, 0.80, 0.75), Vector3(e * 0.42, 0.80, 0.75) if e > 0.0 else Vector3(e * 0.42, 0.30, 1.35), hot.darkened(0.15))
		m.beam(Vector3(e * 0.45, 0.06, 0.45), Vector3(e * 0.45, 0.06, 1.65), 0.05, dark); m.beam(Vector3(e * 0.45, 0.06, 1.65), Vector3(e * 0.45, 0.28, 1.85), 0.045, dark); m.beam(Vector3(e * 0.45, 0.1, 1.0), Vector3(e * 0.3, 0.4, 0.9), 0.04, dark)
	m.quad(Vector3(-0.30, 0.78, 0.55), Vector3(0.30, 0.78, 0.55), Vector3(0.24, 1.18, 0.32), Vector3(-0.24, 1.18, 0.32), Color("8fd2ee")); m.beam(Vector3(-0.36, 1.0, 0.12), Vector3(0.36, 1.0, 0.12), 0.03, dark)
	m.box(Vector3(-0.35, 0.05, -3.5), Vector3(0.35, 0.30, -2.1), RED); m.beam(Vector3(0, 0.2, -2.1), Vector3(0, 0.25, -1.5), 0.025, dark); m.box(Vector3(-0.28, 0.30, -3.3), Vector3(0.28, 0.52, -2.4), wood_())
	m.at = was
	solid(p, Vector3(1.0, 1.1, 3.2), yaw)


func wood_() -> Color: return Color("8a5a3a")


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
