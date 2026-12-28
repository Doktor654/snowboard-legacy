class_name Course
extends Node3D
## Läser data/course.json och bygger bana, rails och hinder.

## layout: nytt nummer när banan byggts om så att gamla spöken inte längre passar, se Ghost.path
const LIST := {
	"hill": {"name": "The Hill", "file": "res://data/course.json", "back": "Back on the hill", "end": "Bottom of the hill", "layout": 2},
	"street": {"name": "Slaskköping by Night", "file": "res://data/street.json", "back": "Back on the street", "end": "Down by the docks"},
	"berget": {"name": "Berget", "file": "res://data/berget.json", "back": "Back on the mountain", "end": "Out on the lake", "layout": 2},
}
var id := "hill"
var data: Dictionary
var field: SnowField
var rails: Array[GrindRail] = []
var rail_by_id := {}
var kicker_by_id := {}
var start_s := 6.0
var finish_s := 700.0


func load_field() -> SnowField:
	data = JSON.parse_string(FileAccess.get_file_as_string(LIST[id].file))
	start_s = data.start; finish_s = data.finish
	field = SnowField.new()
	field.half_width = data.half_width
	var path := PackedVector2Array()
	for p: Array in data.path:
		path.append(Vector2(p[0], p[1]))
	field.path = path
	field.sink = data.get("sink", 0.0)
	for p: Array in data.get("widths", []):
		field.widths.append(Vector2(p[0], p[1]))
	for d: Dictionary in data.get("drops", []):
		var o := SnowField.Drop.new()
		o.id = d.id; o.s = d.s; o.fall = d.h; o.run = d.len; o.steps = d.get("steps", 0)
		if d.has("ease"):
			o.u0 = d.ease[0]; o.u1 = d.ease[1]; o.ease_run = d.ease[2]
		field.drops.append(o)
	_shapes()
	var slope := PackedVector2Array()
	for p: Array in data.slope:
		slope.append(Vector2(p[0], p[1]))
	field.setup(slope, data.length)
	for k: Dictionary in data.kickers:
		kicker_by_id[k.id] = field.add_kicker(k.s, k.x + field.center(k.s + k.ramp), k.ramp, k.h, k.deck, k.land, k.w, k.get("ratio", 0.62), k.get("side", 1.6))
		kicker_by_id[k.id].title = k.get("name", "")
	for r: Dictionary in data.rails: # en liten snöramp upp till varje rail
		if r.has("pts"):
			r.s = r.pts[0][0]; r.h = r.pts[0][1]
			if not r.get("ramp", false):
				continue
		var w := 1.5 if r.kind == "rail" else 1.9
		var k := field.add_kicker(r.s - 7.6, r.x + field.center(r.s), 7.5, r.h + 0.03, 0.2, 2.2, w, 0.75, 0.9, w)
		k.ride_on = true
	return field


## Det opistade bergets former: kuddar, ravin och klippor
func _shapes() -> void:
	var f: Dictionary = data.get("wild", {})
	if f.is_empty(): return
	field.deep = f.deep; field.swell = f.swell; field.rim = f.rim; field.ice = Vector2(f.ice[0], f.ice[1])
	for d: Dictionary in f.cliffs:
		var c := SnowField.Cliff.new()
		c.id = d.id; c.s = d.s; c.fall = d.h; c.amp = d.get("amp", 1.2); c.phase = d.s; c.s0 = d.s - 4.0
		if d.has("u"): c.u0 = d.u[0]; c.u1 = d.u[1]; c.soft = d.soft; c.way = d.way
		field.shapes.append(c)
	for d: Dictionary in f.gullies:
		var g := SnowField.Gully.new()
		g.s0 = d.s[0]; g.s1 = d.s[1]; g.u = d.u; g.amp = d.amp; g.wave = d.wave; g.flat = d.flat; g.w = d.w; g.depth = d.depth
		field.shapes.append(g)
	if f.has("cave"):
		var v := SnowField.Cave.new()
		v.w = f.cave.w; v.roof = Vector2(f.cave.roof[0], f.cave.roof[1]); v.others = field.shapes.filter(func(o: SnowField.Shape) -> bool: return o.s0 > f.cave.way[0][0] - 200.0) # bara det som ligger vid tunneln, inte kanten uppe på toppen
		for p: Array in f.cave.way: v.way.append(Vector2(p[0], p[1]))
		for p: Array in f.cave.floor: v.bottom.append(Vector2(p[0], p[1]))
		v.s0 = v.way[0].x; v.s1 = v.way[-1].x
		field.shapes.append(v)
	for d: Dictionary in f.get("drifts", []):
		var o := SnowField.Drift.new()
		o.id = d.id; o.s = d.s; o.u = d.u; o.l = d.l; o.r = d.r; o.up = d.up; o.back = d.back; o.kick = d.kick; o.ramp = d.ramp
		o.bow = d.get("bow", 1.2); o.soft = d.get("soft", minf(3.0 + (o.up + o.kick) * 0.6, minf(o.l, o.r) * 0.75)); o.skew = d.get("skew", (0.55 + 0.45 * absf(sin(o.s * 2.3))) * (1.0 if sin(o.s * 1.7) > 0.0 else -1.0)); o.s0 = o.s - o.back - o.bow * 4.0 - 1.0; o.s1 = o.s + 0.6 + o.run_()
		field.shapes.append(o)
	if f.has("shore"):
		var o := SnowField.Shore.new(); o.s0 = f.shore[0]; o.s1 = f.shore[1] + 200.0; o.top = f.shore[2]
		field.shapes.append(o)
	for d: Array in f.pillows: # s, u, höjd, halv bredd, rygg, framsida
		var p := SnowField.Pillow.new()
		p.s = d[0]; p.u = d[1]; p.h = d[2]; p.w = d[3]; p.back = d[4]; p.front = d[5]; p.s0 = p.s - p.back; p.s1 = p.s + p.front
		field.shapes.append(p)


func build_rails() -> void:
	for r: Dictionary in data.rails:
		var x: float = r.x + field.center(r.s)
		var pts := PackedVector3Array()
		if r.has("pts"): # egna punkter: [s, höjd över marken]
			for p: Array in r.pts:
				pts.append(Vector3(x, field.ground(x, p[0]) + float(p[1]), -float(p[0])))
			_rail(r, pts)
			continue
		if r.get("follow", false): # följer backen, och svänger om det finns en kurva: [[meter längs, meter i sidled], ...]
			for i in int(r.len) + 1:
				pts.append(Vector3(x + _bend(r.get("curve", []), i), field.base(r.s + i) + float(r.h), -float(r.s) - i))
			_rail(r, pts)
			continue
		var y0 := field.base(r.s) + float(r.h)
		var s1: float = r.s + r.len
		if r.get("log", false): # en stock ligger på snön som den är, rakt mellan ändarna och aldrig under en våg
			var x1: float = x + float(r.get("turn", 0.0)); var ramp := field.rail_ramp(Vector3(x, 0, 0.2 - r.s))
			var a: float = field.height(x, -r.s) - (field._kick(ramp, r.s, 0.0) if ramp else 0.0); var b := field.height(x1, -s1); var lift := 0.0
			for i in range(1, int(r.len)):
				var t: float = i / float(r.len); var g := field.height(lerpf(x, x1, t), -lerpf(r.s, s1, t))
				if t * r.len > 3.0: lift = maxf(lift, g + 0.35 - lerpf(a, b, t) - float(r.h))
			_rail(r, PackedVector3Array([Vector3(x, a + float(r.h), -r.s), Vector3(x1, b + float(r.h) + lift, -s1)]))
			continue
		var y1 := field.base(s1) + float(r.h)
		pts.append(Vector3(x, y0, -r.s))
		if r.has("kink"): # ner, platt, ner
			var d: float = r.len / 3.0
			pts.append(Vector3(x, lerpf(y0, y1, 0.333) - 0.22, -r.s - d))
			pts.append(Vector3(x, lerpf(y0, y1, 0.666) + 0.22, -r.s - 2.0 * d))
		pts.append(Vector3(x, y1, -s1))
		_rail(r, pts)


func _bend(c: Array, d: float) -> float:
	for i in range(1, c.size()):
		if d <= c[i][0]: return lerpf(c[i - 1][1], c[i][1], smoothstep(c[i - 1][0], c[i][0], d))
	return c[-1][1] if c.size() else 0.0


func _rail(r: Dictionary, pts: PackedVector3Array) -> void:
	var g := GrindRail.new()
	g.name = r.id
	var box: bool = r.kind == "box"
	g.setup(pts, GrindRail.Kind.BOX if box else GrindRail.Kind.RAIL, 0.3 if box else 0.05, r.id)
	add_child(g)
	rails.append(g)
	rail_by_id[r.id] = g


func start_pos() -> Vector3:
	return Vector3(field.center(start_s), 0, -start_s)
