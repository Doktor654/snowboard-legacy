class_name RivalMap
extends RefCounted
## Det de andra åkarna vet om banan: hopp, räcken, kanter och hinder ur bandatan. Delas av alla.

class Spot:
	var id := ""
	var kind := "" ## kick eller rail
	var s0 := 0.0 ## Här ska man ligga rätt
	var s1 := 0.0 ## Här är det klart
	var x := 0.0
	var w := 0.0 ## Så här långt från mitten går det bra
	var hard := 0.0 ## 0..1, hur svårt det är
	var hop := -1.0 ## s där man måste ollia upp på räcket, eller noll och lägre om det finns en snöramp
	var from_edge := false ## Hoppet upp tas från en kant strax före
	var rail: GrindRail
	var lip := 0.0
	var straight := 12.0

var field: SnowField
var spots: Array[Spot] = []
var lips: Array[Vector3] = [] ## s, mitt i sidled, halv bredd (från vänster väg till där snörampen börjar)
var launches: Array[Vector3] = [] ## Kanter där man flyger långt: snett över dem hamnar man uppe i dalsidan
var blocks: Array[Vector4] = [] ## Hinder: från s, till s, mitt, halv bredd
var start_s := 0.0
var finish_s := 0.0
var end_s := 0.0
var pieces: Array[SnowField] = [] ## Samma snö i bitar om CELL meter: bara det som finns i närheten, så att höjden går fort att räkna
const CELL := 25.0
var _near: Array[Array] = [] ## Hindren i fack om 10 meter, så att clear() bara går igenom de som är i närheten
var cave: SnowField.Cave ## Tunneln, om banan har en
var top_s := 0.0 ## Dit upp åker man om från början, utom synhåll bakom start


func _init(c: Course, scenery: Node) -> void:
	field = c.field; start_s = c.start_s; finish_s = c.finish_s
	end_s = c.field.length - 16.0
	top_s = -10.0 if c.field.sink > 0.0 else -18.0
	_cut()
	for o in field.shapes:
		if o is SnowField.Cave: cave = o
	for k in field.kickers:
		if k.ride_on:
			blocks.append(Vector4(k.s0, k.lip, k.x, k.width + k.side))
			continue
		var o := Spot.new()
		o.kind = "kick"; o.s0 = k.s0; o.lip = k.lip; o.x = k.x; o.w = k.width * 0.55
		o.s1 = k.lip + clampf(k.deck + k.land * 0.6, 8.0, 34.0)
		o.hard = clampf(k.height / 3.6, 0.0, 1.0)
		for id: String in c.kicker_by_id:
			if c.kicker_by_id[id] == k: o.id = id
		spots.append(o)
		lips.append(Vector3(k.lip, k.x, k.width))
		if k.height > 0.8: # sidan av ett hopp är ingen bra väg
			for e: float in [-1.0, 1.0]:
				blocks.append(Vector4(k.s0 + k.ramp * 0.4, k.lip + 1.0, k.x + e * (k.width + k.side * 0.5), k.side * 0.5 + 0.2))
	for q in field.shapes: # drivorna i vänsterlinjen, och kuddarna
		if q is SnowField.Pillow: launches.append(Vector3(q.s, field.center(q.s) + q.u, q.w))
		if not q is SnowField.Drift: continue
		var d := q as SnowField.Drift; var o := Spot.new()
		o.kind = "kick"; o.id = d.id; o.s0 = d.s - d.ramp; o.lip = d.s; o.x = field.center(d.s) + d.u; o.w = d.r * 0.4
		o.s1 = d.s + 34.0; o.hard = clampf((d.up + d.kick) / 9.0, 0.0, 1.0); o.straight = 22.0 # långt i luften: rakt på kanten
		spots.append(o); lips.append(Vector3(d.s, o.x, d.r)); launches.append(lips[-1])
	for d in field.drops:
		lips.append(Vector3(d.s, field.center(d.s) - 3.0 if d.u0 < INF else field.center(d.s), 7.0 if d.u0 < INF else 30.0))
	for r: Dictionary in c.data.rails:
		var g: GrindRail = c.rail_by_id[r.id]
		var a := -g.points[0].z; var b := -g.points[-1].z
		var o := Spot.new()
		o.kind = "rail"; o.id = r.id; o.rail = g; o.x = g.points[0].x; o.w = 0.0; o.s1 = b + 5.0; o.straight = 15.0
		o.hard = 0.2 if g.kind == GrindRail.Kind.BOX else 0.45
		var ramp: bool = not r.has("pts") or r.get("ramp", false)
		o.s0 = a - (7.6 if ramp else 9.5)
		if not ramp:
			o.hop = a; o.hard += 0.35
			for d in field.drops:
				if d.s < a and d.s > a - 16.0: o.hop = d.s; o.from_edge = true; o.s0 = d.s - 4.0
		spots.append(o)
		blocks.append(Vector4(a - 0.8, b + 0.8, o.x, 0.95 if g.kind == GrindRail.Kind.BOX else 0.75))
	for q: CollisionShape3D in scenery.find_children("*", "CollisionShape3D", true, false): # allt hårt som står i vägen
		if not (q.get_parent() is StaticBody3D): continue
		var box := q.global_transform * q.shape.get_debug_mesh().get_aabb()
		var s0 := -box.end.z; var s1 := -box.position.z; var mid := (s0 + s1) * 0.5; var x := box.get_center().x
		if absf(x - field.center(mid)) - box.size.x * 0.5 > field.half(mid) + 1.0 or s1 < -20.0 or box.end.y < field.height(x, -mid): continue
		if box.position.y > field.height(x, -mid) + 2.6: continue # tak: där åker man under
		blocks.append(Vector4(s0 - 0.8, s1 + 0.8, x, box.size.x * 0.5 + 0.35))
	for i in int((field.length + SnowField.PRE + 60.0) / 10.0) + 1:
		var a := i * 10.0 - SnowField.PRE
		_near.append(blocks.filter(func(b: Vector4) -> bool: return b.y > a and b.x < a + 10.0))
	spots.sort_custom(func(a: Spot, b: Spot) -> bool: return a.s0 < b.s0)
	launches.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	lips.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)


func _cut() -> void:
	for i in int((field.length + SnowField.PRE + 60.0) / CELL) + 1:
		var a := i * CELL - SnowField.PRE - 16.0; var b := a + CELL + 80.0
		var f := SnowField.new()
		f.length = field.length; f.sink = field.sink; f.half_width = field.half_width; f.bumps = field.bumps; f._h = field._h; f._g = field._g
		f.kickers = field.kickers.filter(func(k: SnowField.Kicker) -> bool: return k.end > a and k.s0 < b)
		f.drops = field.drops.filter(func(d: SnowField.Drop) -> bool: return d.s < b)
		f.deep = field.deep; f.swell = field.swell; f.rim = field.rim; f.ice = field.ice
		f.shapes = field.shapes.filter(func(o: SnowField.Shape) -> bool: return o.s1 > a and o.s0 < b)
		f.path = _part(field.path, a, b); f.widths = _part(field.widths, a, b)
		pieces.append(f)


func _part(p: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		if (i + 1 >= p.size() or p[i + 1].x > a) and (i == 0 or p[i - 1].x < b): out.append(p[i])
	return out


func piece(s: float) -> SnowField:
	return pieces[clampi(int((s + SnowField.PRE) / CELL), 0, pieces.size() - 1)]


## Fri väg här? own = det man själv siktar på
func clear(s: float, x: float, own: Spot = null, wide := 0.5) -> bool:
	var f := piece(s)
	if absf(x - f.center(s)) > f.half(s) - 1.6: return false
	for b: Vector4 in _near[clampi(int((s + SnowField.PRE) / 10.0), 0, _near.size() - 1)]:
		if s > b.x and s < b.y and absf(x - b.z) < b.w + wide:
			if own == null or absf(b.z - own.x) > 4.0 or s < own.s0 - 1.0: return false
	return true


## I rännan ner mot tunneln och inne i den: håll mitten. Annars siktet som det var
func through(s: float, x: float, s2: float, aim: float) -> float:
	if cave == null or s2 < cave.roof.x - 26.0 or s > cave.roof.y + 3.0 or absf(x - field.center(s) - cave.mid(s)) > cave.wide(s) + 1.5: return aim
	var m := field.center(s2) + cave.mid(s2); var r := maxf(cave.wide(s2) - 2.6, 0.4)
	return clampf(aim, m - r, m + r)


func lane(s: float) -> float:
	return field.half(s) - 2.6


## Någon kant på vägen inom dist meter?
func lip_within(s: float, x: float, dist: float) -> bool:
	for l in lips:
		if l.x > s + dist: return false
		if l.x > s - 0.5 and absf(x - l.y) < l.z + 1.0: return true
	return false


## På väg ut över en sådan kant?
func launching(s: float, x: float, dist: float) -> bool:
	for l in launches:
		if l.x > s + dist: return false
		if l.x > s - 0.5 and absf(x - l.y) < l.z + 3.0: return true
	return false


## Nästa kant man kan poppa från, eller INF
func next_lip(s: float, x: float) -> float:
	for l in lips:
		if l.x > s - 0.2:
			if l.x > s + 14.0: return INF
			if absf(x - l.y) < l.z + 0.3: return l.x
	return INF
