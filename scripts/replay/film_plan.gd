class_name FilmPlan
extends RefCounted
## Klipper ihop filmen av ett trick. Hela åket är känt i förväg, så kamerans väg provas mot snön, träden, väggarna, räckena
## och åkaren innan filmen börjar, och den fria sidan väljs. Allt är en funktion av tiden: samma band ger samma film.

const SOLID := 3 ## snö och allt hårt
const WIDE := 104.0 ## Fisheye: kamerans egen vinkel innan linsen böjer bilden
const TREE_CELL := 8.0

class Shot:
	var kind := "fish" ## fish = nära och lågt, tele = långt objektiv från landningen
	var a := 0.0 ## bandets tid
	var b := 0.0
	var slow := -1.0 ## slow motion kring den här tiden, -1 = ingen
	var side := 1.0
	var off := 1.45 ## meter åt sidan
	var lead := Vector2(-1.1, 0.7) ## meter framför åkaren, i början och slutet
	var pull := PackedFloat32Array() ## Så nära kameran måste gå, 20 värden i sekunden
	var spot := Vector3.ZERO ## teleobjektivets plats
	var whole := Vector2.ZERO ## hela åkningen, även det som klipptes bort
	var from := 0.0 ## bandets tid för första värdet i pull
	var gone := PackedByteArray() ## 1 = inget läge bredvid är fritt just då. Där klipps filmen
	var back := false ## sista utvägen: rakt bakom hela vägen
	var nice := 0.0 ## Hur mycket av bröstet och av ljuset som syns, -1..1
	var full := 1.0 ## Så mycket som finns i bilden bakom åkaren, se _backdrop
	var cost := 0.0
	var bad := 0.0 ## Hur stor del av tiden något är i vägen

var tape: RideTape
var course: Course
var space: PhysicsDirectSpaceState3D
var shots: Array[Shot] = []
var up := 0.0 ## Första avstampet
var down := 0.0
var rail := false
var peak := 0.0
var _f := RideTape.Frame.new()
var _raw := PackedVector3Array()
var _soft := PackedVector3Array()
var _quick := PackedVector3Array()
var _ways := PackedVector3Array()
var _ups := PackedVector3Array()
var _noses := PackedVector3Array()
var _chest := PackedVector3Array()
var _trees := {} ## ruta -> [[plats, bredd, höjd], ...]
var _ball := PhysicsShapeQueryParameters3D.new()


func _init(t: RideTape, c: Course, s: PhysicsDirectSpaceState3D, trees: Dictionary) -> void:
	tape = t; course = c; space = s; _trees = trees
	var sh := SphereShape3D.new(); sh.radius = 0.26
	_ball.shape = sh; _ball.collision_mask = 2
	_tables()


## Granarnas plats och storlek ur skogen, en gång per bana
static func read_trees(tree: SceneTree) -> Dictionary:
	var out := {}
	for n in tree.get_nodes_in_group("tree_near"):
		if not n is MultiMeshInstance3D or not n.has_meta("trees"): continue
		var mm := (n as MultiMeshInstance3D).multimesh; var box := mm.mesh.get_aabb()
		for x: Transform3D in n.get_meta("trees"):
			var k := x.basis.get_scale()
			var c := Vector2i(int(floor(x.origin.x / TREE_CELL)), int(floor(x.origin.z / TREE_CELL)))
			if not out.has(c): out[c] = []
			out[c].append([x.origin, box.size.x * 0.5 * k.x, box.size.y * k.y])
	return out


# ---------------------------------------------------------------- klippning

## up_ och down_ är avstampet och landningen i bandets tid
func cut(up_: float, down_: float) -> void:
	up = clampf(up_, tape.first(), tape.last()); down = clampf(down_, up, tape.last())
	var best := -INF; var ground := 0; var grind := 0; var g0 := 0.0; var g1 := 0.0
	for i in range(tape.find(up), tape.find(down) + 1):
		var p := tape.pos(i); var h := p.y - course.field.height(p.x, p.z)
		if tape.state(i) == RiderBody.State.GRIND:
			if grind == 0: g0 = tape.t(i)
			g1 = tape.t(i); grind += 1
		else: ground += 1
		if tape.state(i) == RiderBody.State.AIR and h > best: best = h; peak = tape.t(i)
	rail = grind > ground * 0.7 and grind > 12
	if rail: peak = lerpf(g0, g1, 0.55)
	var a := maxf(tape.first(), up - 1.35); var b := minf(tape.last(), down + 0.75)
	shots.append_array(_parts(_fish(a, b)))
	var tele := _tele(maxf(tape.first(), up - 0.45), minf(tape.last(), down + 1.0))
	if tele: shots.append(tele)
	if shots.is_empty():
		var s := Shot.new(); s.a = a; s.b = b; s.from = a; s.slow = peak; s.back = true
		shots.append(s)


## Bandets fart just nu: sänkt mjukt kring toppen
func pace(s: Shot, at: float) -> float:
	if s.slow < 0.0: return 1.0
	return lerpf(0.28, 1.0, smoothstep(0.16, 0.42, absf(at - s.slow)))


func length() -> float:
	var sum := 0.0
	for s in shots:
		var at := s.a
		while at < s.b: at += pace(s, at) / 60.0; sum += 1.0 / 60.0
	return sum


# ---------------------------------------------------------------- åkaren

func at(t: float) -> Vector3:
	tape.read(clampf(t, tape.first(), tape.last()), _f)
	return _f.pos


## Vägen räknas en gång, 60 punkter i sekunden: vägen den som filmar åker (jämnare än åkarens), riktningen och kroppens upp
func _tables() -> void:
	var n := maxi(2, int((tape.last() - tape.first()) * 60.0) + 1)
	var raw := PackedVector3Array()
	for i in n:
		raw.append(at(tape.first() + i / 60.0)); _ups.append(_f.q * Vector3.UP); _noses.append(_f.q * Vector3.BACK); _chest.append(_f.q * Vector3.RIGHT)
	for w: Array in [[_soft, 10], [_quick, 5]]:
		var sum := Vector3.ZERO; var out: PackedVector3Array = w[0]; var r: int = w[1]
		for i in range(-r, r + 1): sum += raw[clampi(i, 0, n - 1)]
		for i in n:
			out.append(sum / (2 * r + 1))
			sum += raw[mini(i + r + 1, n - 1)] - raw[maxi(i - r, 0)]
		if r == 10: _soft = out
		else: _quick = out
	_raw = raw
	var last := Vector3.FORWARD
	for i in n:
		var d := _soft[mini(i + 21, n - 1)] - _soft[maxi(i - 21, 0)]; d.y = 0.0
		if d.length() > 0.1: last = d.normalized() # står man stilla gäller den förra riktningen
		_ways.append(last)


func _look(a: PackedVector3Array, t: float) -> Vector3:
	var x := clampf((t - tape.first()) * 60.0, 0.0, a.size() - 1.001); var i := int(x)
	return a[i].lerp(a[i + 1], x - i)


## Kroppens mitt
func body(t: float) -> Vector3:
	return _look(_raw, t) + _look(_ups, t) * 0.85


func way(t: float) -> Vector3:
	return _look(_ways, t).normalized()


# ---------------------------------------------------------------- kameror

func _fish(a: float, b: float) -> Shot:
	var all: Array[Shot] = []; var sun := Atmosphere.key_dir()
	for side: float in [1.0, -1.0]:
		for o: Array in [[1.35, Vector2(-1.3, 0.6)], [1.5, Vector2(0.9, 0.5)], [1.25, Vector2(-1.4, -1.0)], [1.3, Vector2(1.5, 1.2)]]:
			var s := Shot.new()
			s.a = a; s.b = b; s.slow = peak; s.side = side; s.off = o[0]; s.lead = o[1]; s.whole = Vector2(a, b)
			for i in 12:
				var t := lerpf(a, b, i / 11.0); var to := (_fish_at(s, t, 1.0) - body(t)).normalized()
				s.nice += (_look(_chest, t).dot(to) * 0.4 + sun.dot(to) * 0.6) / 12.0
			s.cost = -0.9 * s.nice + (0.1 if o[1].x > 0.0 else (0.15 if o[1].y < 0.0 else 0.0))
			all.append(s)
	all.sort_custom(func(x: Shot, y: Shot) -> bool: return x.cost < y.cost)
	var best: Shot
	for s in all: # finast först: oftast räcker det att prova en
		if best and s.cost >= best.cost: break
		_try(s)
		s.cost += s.bad * 30.0
		for v in s.pull: s.cost += (1.0 - v) * 0.8 / s.pull.size()
		if best == null or s.cost < best.cost: best = s
	return best


## Där en gran eller en vägg står i vägen klipps filmen, precis som när någon filmar på riktigt
func _parts(s: Shot) -> Array[Shot]:
	var out: Array[Shot] = []; var i := 0; var n := s.gone.size()
	while i < n:
		var j := i
		while j < n and s.gone[j] == 0: j += 1
		if j - i >= 11: # kortare än en halv sekund hinner ingen se
			var o := Shot.new()
			o.slow = s.slow; o.side = s.side; o.off = s.off; o.lead = s.lead; o.pull = s.pull; o.from = s.from; o.bad = s.bad; o.nice = s.nice
			o.a = s.a + i / 20.0; o.b = minf(s.b, s.a + (j - 1) / 20.0); o.whole = Vector2(s.a, s.b)
			out.append(o)
		i = j + 1
	return out


## Provar kameravägen 20 gånger i sekunden. Är något i vägen går kameran närmare, och den vet det i förväg.
func _try(s: Shot) -> void:
	var n := int(ceilf((s.b - s.a) * 20.0)) + 1
	var raw := PackedFloat32Array(); raw.resize(n)
	var lost := 0; s.gone.resize(n); s.from = s.a
	for i in n:
		var t := s.a + i / 20.0; raw[i] = 0.0
		for k: float in [1.0, 0.82, 0.66, 0.54]:
			if clear(_fish_at(s, t, k), t): raw[i] = k; break
		if raw[i] == 0.0: raw[i] = 0.54; s.gone[i] = 1
	s.pull.resize(n)
	var low := raw.duplicate()
	for i in n:
		for j in range(maxi(0, i - 5), mini(n, i + 6)): low[i] = minf(low[i], raw[j])
	for i in n:
		var sum := 0.0; var c := 0
		for j in range(maxi(0, i - 5), mini(n, i + 6)): sum += low[j]; c += 1
		s.pull[i] = sum / c
		var t := s.a + i / 20.0
		if s.gone[i] == 0 and not clear(_fish_at(s, t, s.pull[i]), t): s.gone[i] = 1 # utjämningen gick för nära något
		lost += s.gone[i]
	s.bad = float(lost) / n


static func _of(a: PackedFloat32Array, x: float) -> float:
	x = clampf(x, 0.0, a.size() - 1.001); var i := int(x)
	return lerpf(a[i], a[i + 1], x - i)


func _fish_at(s: Shot, t: float, k: float) -> Vector3:
	var p := _look(_soft, t); var f := way(t); var r := f.cross(Vector3.UP)
	var u := smoothstep(0.0, 1.0, (t - s.whole.x) / maxf(s.whole.y - s.whole.x, 0.1))
	var c := p + (r * s.side * s.off + f * lerpf(s.lead.x, s.lead.y, u)) * k
	var h := maxf(0.0, p.y - course.field.height(p.x, p.z))
	c.y = maxf(p.y - 0.25 - 0.40 * minf(h, 3.0), floor_(c) + 0.30)
	if course.field.deep > 0.0:
		for i in 3: # ut över en kant faller kameran mjukt, den följer inte väggen rakt ner
			var b := 0.05 * (i + 1); c.y = maxf(c.y, floor_(c - (p - _look(_soft, t - b))) + 0.30 - 12.0 * b)
	return c


## Marken under kameran. I djupsnö finns vallar som bara syns, så där hålls mer luft.
func floor_(p: Vector3) -> float:
	return course.field.height(p.x, p.z) + (0.28 if course.field.deep > 0.0 else 0.0)


## Långt objektiv. På räcken står filmaren lågt nedanför landningen. Hopp filmas från sidan, där skogen, hoppet eller
## backen fyller bilden bakom åkaren: mot bara himmel syns varken höjden eller farten.
func _tele(a: float, b: float) -> Shot:
	var land := at(down); var f := way(down); var r := f.cross(Vector3.UP)
	var best: Shot; var spots: Array[Array] = []; var top := body(peak)
	if rail:
		for d: float in [17.0, 13.0, 22.0, 9.0, 5.0, -4.0]:
			for side: float in [4.0, -4.0, 7.5, -7.5, 2.2, -2.2]:
				for h: float in [0.9, 1.8, 3.2]: spots.append([0.0, land + f * d + r * side, h])
	else:
		var from := at(up)
		for u: float in [1.25, 1.0, 0.8, 1.5, 0.55]:
			for side: float in [9.0, -9.0, 13.0, -13.0, 17.0, -17.0, 6.0, -6.0]:
				for h: float in [1.4, 3.0, 5.0]:
					var p := from.lerp(land, u) + r * side; p.y = floor_(p) + h
					var to := top - p; var flat := Vector2(to.x, to.z).length()
					var look := rad_to_deg(atan2(to.y, flat)) # så brant uppåt pekar kameran på toppen
					spots.append([maxf(look - 3.0, 0.0) * 0.04 + maxf(-look - 12.0, 0.0) * 0.04 + absf(flat - 15.0) * 0.02 + h * 0.02 + absf(u - 1.25) * 0.3, p, h])
		spots.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var wood := [] if rail else _wood(land)
	var tried := 0
	for o: Array in spots:
		var p: Vector3 = o[1]; p.y = floor_(p) + o[2]
		if not room(p, 0.5): continue
		var s := _watch(p, a, b)
		if s == null: continue
		if rail:
			if s.bad == 0.0: return s
			if best == null or s.bad < best.bad: best = s
			continue
		s.full = _backdrop(s, wood); s.cost = o[0] + (1.0 - s.full) * 1.5 + s.bad * 6.0
		if best == null or s.cost < best.cost: best = s
		tried += 1
		if s.full > 0.9 and s.bad == 0.0 or tried >= 24: break
	return best if best and best.bad < 0.12 else null


## Står man i p, syns åkaren hela vägen? null om det inte går att filma därifrån
func _watch(p: Vector3, a: float, b: float) -> Shot:
	var s := Shot.new(); s.kind = "tele"; s.a = a; s.b = b; s.spot = p
	var lost := 0; var n := 0; var t := a; var seen := -1.0
	while t <= b:
		var free := sees(p, body(t))
		if seen < 0.0:
			if free: seen = t
			else:
				if t > lerpf(up, down, 0.3): return null
				t += 0.06
				continue
		n += 1
		if body(t).distance_to(p) < 3.2: # för nära: klipp där
			s.b = t - 0.1
			break
		if not free: lost += 1
		if lost > 5: return null
		t += 0.12
	if seen < 0.0 or seen > lerpf(up, down, 0.3) or s.b < down + 0.3: return null
	s.bad = float(lost) / maxi(n, 1)
	s.a = maxf(a, seen - 0.08) # klippet börjar när hen dyker upp bakom läppen eller taket
	return s


func _wood(c: Vector3) -> Array:
	var out := []; var mid := Vector2(c.x, c.z)
	for k: Vector2i in _trees:
		if (Vector2(k) + Vector2(0.5, 0.5)).distance_to(mid / TREE_CELL) < 170.0 / TREE_CELL: out.append_array(_trees[k])
	return out


## Hur mycket som finns i bilden runt åkaren medan hen är i luften: 0 = bara himmel, 1 = alltid skog, snö eller hus
func _backdrop(s: Shot, wood: Array) -> float:
	var sky := PackedFloat32Array(); sky.resize(180); sky.fill(-1.5) # trädtopparnas höjdvinkel åt varje håll, två grader brett
	for t: Array in wood:
		var o: Vector3 = t[0]; var d := Vector2(o.x - s.spot.x, o.z - s.spot.z); var l := d.length()
		if l < 2.0: continue
		var el := atan2(o.y + t[2] * 0.85 - s.spot.y, l); var i := int(floor(rad_to_deg(d.angle()) * 0.5)) + 90; var w := int(rad_to_deg(t[1] * 0.5 / l) * 0.5)
		for j in range(i - w, i + w + 1): sky[posmod(j, 180)] = maxf(sky[posmod(j, 180)], el)
	var sum := 0.0; var low := 1.0; const M := 7
	for i in M:
		var v := view(s, lerpf(maxf(up, s.a), down, (i + 0.5) / M)); var x: Transform3D = v.xf; var k := tan(deg_to_rad(v.fov * 0.5)); var got := 0
		for q: Vector2 in [Vector2(0, -0.85), Vector2(-0.9, -0.7), Vector2(0.9, -0.7), Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(0, 0.8)]:
			var ray := x.basis * Vector3(q.x * k, q.y * k, -1.0).normalized()
			if asin(ray.y) < sky[posmod(int(floor(rad_to_deg(atan2(ray.z, ray.x)) * 0.5)) + 90, 180)] or space.intersect_ray(PhysicsRayQueryParameters3D.create(s.spot, s.spot + ray * 260.0, SOLID)).size(): got += 1
		var c := minf(got / 3.0, 1.0); sum += c / M; low = minf(low, c)
	return sum * 0.6 + low * 0.4


## Kamerans läge och vinkel. Returnerar {xf, fov, fish}
func view(s: Shot, t: float) -> Dictionary:
	if s.kind == "tele":
		var c := _look(_quick, t) + Vector3.UP * (0.75 if rail else 0.45); var d := s.spot.distance_to(c)
		var sway := Vector3(sin(t * 1.9) * 0.010, sin(t * 2.7 + 1.0) * 0.008, 0) * d * 0.35
		return {"xf": Transform3D(Basis.looking_at(c + sway - s.spot, Vector3.UP), s.spot), "fov": clampf(rad_to_deg(2.0 * atan((1.65 if rail else 1.8) / d)), 6.0, 46.0), "fish": false}
	var p := _behind(t) if s.back else _fish_at(s, t, _of(s.pull, (t - s.from) * 20.0))
	var aim := _look(_raw, t).lerp(body(t), 0.62)
	var hold := Vector3(sin(t * 5.1) * 0.012 + sin(t * 11.3) * 0.005, sin(t * 6.7 + 2.0) * 0.012, sin(t * 3.3) * 0.02) # handen skakar lite
	var xf := Transform3D(Basis.looking_at(aim - p, Vector3.UP), p)
	xf.basis = xf.basis * Basis.from_euler(hold + Vector3(0, 0, deg_to_rad(5.0) * s.side))
	return {"xf": xf, "fov": WIDE, "fish": true}


## Sista utvägen: där åkaren själv var nyss är det alltid fritt
func _behind(t: float) -> Vector3:
	var now := at(t); var p := now; var b := 0.0
	while b < 0.9 and p.distance_to(now) < 1.9: b += 0.03; p = at(t - b)
	p.y = maxf(p.y + 0.95, floor_(p) + 0.6)
	return p


# ---------------------------------------------------------------- vad som är i vägen

## Fritt för en kamera bredvid åkaren vid tiden t?
func clear(p: Vector3, t: float) -> bool:
	if not room(p, 0.27): return false
	var o := _look(_raw, t); var u := _look(_ups, t); var z := _look(_noses, t)
	for y: float in [0.05, 0.85, 1.55]: # inte inne i kroppen
		if p.distance_to(o + u * y) < 0.62: return false
	if p.distance_to(o + z * 0.8) < 0.42 or p.distance_to(o - z * 0.8) < 0.42: return false
	return sees(p, o + u * 0.85)


## Inget hårt, ingen gran, inget räcke och ingen snö där kameran är
func room(p: Vector3, up_: float) -> bool:
	if p.y < floor_(p) + up_: return false
	_ball.transform = Transform3D(Basis.IDENTITY, p)
	if space.intersect_shape(_ball, 1).size(): return false
	for r in course.rails:
		if absf(p.z - r.points[0].z) > r.length + 2.0: continue
		var q := r.at(r.closest(p))
		if Vector2(p.x - q.x, p.z - q.z).length() < r.half_width + 0.32 and p.y < q.y + 0.40: return false
	return not in_tree(p, 0.35)


func in_tree(p: Vector3, more := 0.0) -> bool:
	var c := Vector2i(int(floor(p.x / TREE_CELL)), int(floor(p.z / TREE_CELL)))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for t: Array in _trees.get(c + Vector2i(x, z), []):
				var o: Vector3 = t[0]; var h: float = (p.y - o.y) / t[2]
				if h > 1.05: continue
				if Vector2(p.x - o.x, p.z - o.z).length() < t[1] * clampf(1.05 - h, 0.12, 1.0) + more: return true
	return false


## Fri sikt från kameran till åkaren?
func sees(p: Vector3, c: Vector3) -> bool:
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(c, p, SOLID)).size(): return false
	var n := int(p.distance_to(c) / 1.5)
	for i in range(1, n):
		if in_tree(p.lerp(c, float(i) / n)): return false
	return true
