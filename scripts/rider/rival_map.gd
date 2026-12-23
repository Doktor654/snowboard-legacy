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
var blocks: Array[Vector4] = [] ## Hinder: från s, till s, mitt, halv bredd
var start_s := 0.0
var finish_s := 0.0
var end_s := 0.0
var top_s := 0.0 ## Dit upp åker man om från början, utom synhåll bakom start


func _init(c: Course) -> void:
	field = c.field; start_s = c.start_s; finish_s = c.finish_s
	end_s = c.field.length - 16.0
	top_s = -10.0 if c.field.sink > 0.0 else -18.0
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
	if c.id == "street":
		blocks.append(Vector4(316.0, 324.0, field.center(320.0), 3.4)) # fontänen
		for e: float in [-1.0, 1.0]: # brons fästen
			blocks.append(Vector4(398.5, 403.5, field.center(401.0) + e * (field.half(401.0) + 0.6), 1.6))
	spots.sort_custom(func(a: Spot, b: Spot) -> bool: return a.s0 < b.s0)
	lips.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)


## Fri väg här? own = det man själv siktar på
func clear(s: float, x: float, own: Spot = null, wide := 0.5) -> bool:
	if absf(x - field.center(s)) > field.half(s) - 1.6: return false
	for b in blocks:
		if s > b.x and s < b.y and absf(x - b.z) < b.w + wide:
			if own == null or absf(b.z - own.x) > 4.0 or s < own.s0 - 1.0: return false
	return true


func lane(s: float) -> float:
	return field.half(s) - 2.6


## Nästa kant man kan poppa från, eller INF
func next_lip(s: float, x: float) -> float:
	for l in lips:
		if l.x > s - 0.2:
			if l.x > s + 14.0: return INF
			if absf(x - l.y) < l.z + 0.3: return l.x
	return INF
