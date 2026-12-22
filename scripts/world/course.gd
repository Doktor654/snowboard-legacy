class_name Course
extends Node3D
## Läser data/course.json och bygger bana, rails och hinder.

const LIST := {
	"hill": {"name": "The Hill", "file": "res://data/course.json", "back": "Back on the hill", "end": "Bottom of the hill"},
	"street": {"name": "Slaskköping by Night", "file": "res://data/street.json", "back": "Back on the street", "end": "Down by the docks"},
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
	var slope := PackedVector2Array()
	for p: Array in data.slope:
		slope.append(Vector2(p[0], p[1]))
	field.setup(slope, data.length)
	for k: Dictionary in data.kickers:
		kicker_by_id[k.id] = field.add_kicker(k.s, k.x + field.center(k.s + k.ramp), k.ramp, k.h, k.deck, k.land, k.w, k.get("ratio", 0.62))
	for r: Dictionary in data.rails: # en liten snöramp upp till varje rail
		if r.has("pts"):
			r.s = r.pts[0][0]; r.h = r.pts[0][1]
			if not r.get("ramp", false):
				continue
		var w := 1.5 if r.kind == "rail" else 1.9
		var k := field.add_kicker(r.s - 7.6, r.x + field.center(r.s), 7.5, r.h + 0.03, 0.2, 2.2, w, 0.75, 0.9, w)
		k.ride_on = true
	return field


func build_rails() -> void:
	for r: Dictionary in data.rails:
		var x: float = r.x + field.center(r.s)
		var pts := PackedVector3Array()
		if r.has("pts"): # egna punkter: [s, höjd över marken]
			for p: Array in r.pts:
				pts.append(Vector3(x, field.ground(x, p[0]) + float(p[1]), -float(p[0])))
			_rail(r, pts)
			continue
		var y0 := field.base(r.s) + float(r.h)
		var s1: float = r.s + r.len
		var y1 := field.base(s1) + float(r.h)
		pts.append(Vector3(x, y0, -r.s))
		if r.has("kink"): # ner, platt, ner
			var d: float = r.len / 3.0
			pts.append(Vector3(x, lerpf(y0, y1, 0.333) - 0.22, -r.s - d))
			pts.append(Vector3(x, lerpf(y0, y1, 0.666) + 0.22, -r.s - 2.0 * d))
		pts.append(Vector3(x, y1, -s1))
		_rail(r, pts)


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
