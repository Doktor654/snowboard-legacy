class_name Street
extends Scenery
## Slaskköping by Night: allt man åker på och kör in i. Husen och ljuset runt om byggs i town.gd.

const WALL := 2.0 ## Meter från gatans kant till husväggen
var town: Town
var rider: Node3D


func build(c: Course) -> void:
	course = c; field = c.field
	rng.seed = 7
	for r: Dictionary in c.data.rails:
		_grind(c.rail_by_id[r.id], r)
	_lips()
	_ink_lines()
	for d in field.drops:
		_drop(d)
	_walls()
	_fountain()
	_bridge()
	town = Town.new()
	add_child(town)
	town.build(self)


## Material för staden. De ligger bland de andra så att Cartoon-inställningen når dem.
static func town_material(n: String) -> ShaderMaterial:
	if not _mats.has(n):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % n)
		if n == "town_sign": m.set_shader_parameter("atlas", load(TEX + "town_atlas.png"))
		_mats[n] = m
	return _mats[n]


## Hur långt ner åkaren är
func rider_s() -> float:
	return -rider.global_position.z if is_instance_valid(rider) else 0.0


func box(p: Vector3, size: Vector3, yaw := 0.0, mat := "grey", hard := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new(); m.size = size
	mi.mesh = m; mi.material_override = Scenery.material(mat)
	add_child(mi)
	mi.position = p; mi.rotation.y = yaw
	if hard:
		solid(p - Vector3.UP * size.y * 0.5, size, yaw)
	return mi


## Punkt på husväggarnas linje. out = meter längre ut
func edge(s: float, side: float, out := 0.0) -> Vector3:
	var x := field.center(s) + side * (field.half(s) + WALL + out)
	return Vector3(x, field.ground(field.center(s), s), -s)


func _grind(r: GrindRail, d: Dictionary) -> void:
	var is_box := r.kind == GrindRail.Kind.BOX
	for i in r.points.size() - 1:
		var a := r.points[i]; var b := r.points[i + 1]
		var l := a.distance_to(b)
		var tall := 1.6 if is_box else 0.1
		var mi := box((a + b) * 0.5 - Vector3.UP * tall * 0.5, Vector3(0.6 if is_box else 0.1, tall, l + 0.05), 0.0, "grey_light" if is_box else "yellow")
		mi.rotation.x = atan2(b.y - a.y, l)
		if is_box: # gula kanter visar vad som går att grinda
			for side: float in [-0.29, 0.29]:
				var e := box((a + b) * 0.5 + Vector3(side, -0.03, 0), Vector3(0.06, 0.08, l + 0.06), 0.0, "yellow")
				e.rotation.x = mi.rotation.x
		else:
			for q: Vector3 in ([a, b] if i == 0 else [b]):
				var h := q.y - field.ground(q.x, -q.z) + 0.3
				box(q - Vector3.UP * (h * 0.5 + 0.05), Vector3(0.08, h, 0.08), 0.0, "yellow")
	if d.get("solid", false):
		var a := r.points[0]; var b := r.points[-1]
		var n := maxi(1, int(r.length / 2.5))
		for i in n:
			var q := a.lerp(b, (i + 0.5) / n)
			solid(q - Vector3.UP * 1.05, Vector3(0.6, 1.0, r.length / n))


## Trappor får synliga stegkanter i snön, stup får en betongvägg
func _drop(d: SnowField.Drop) -> void:
	var x := field.center(d.s); var w := field.half(d.s) + WALL
	if d.steps:
		var tread := d.run / d.steps
		for i in d.steps + 1:
			var s := d.s + i * tread
			box(Vector3(x, field.ground(x, s) - 0.16, -s + 0.13), Vector3(w * 2.0, 0.4, 0.26), 0.0, "grey_light" if i % 2 else "grey")
		return
	var right := d.u0
	var h := d.fall - 0.1
	box(Vector3(x + (right - w) * 0.5, field.ground(x, d.s) - 0.14 - h * 0.5, -d.s - 0.02), Vector3(w + right, h, 0.12), 0.0, "grey_dark")
	box(Vector3(x + (right - w) * 0.5, field.ground(x, d.s) - 0.16, -d.s - 0.06), Vector3(w + right, 0.12, 0.2), 0.0, "yellow")


## Osynliga väggar längs hela gatan, så att man aldrig hamnar bakom husen
func _walls() -> void:
	var s := -20.0
	while s < field.length + 20.0:
		for side: float in [-1.0, 1.0]:
			var a := edge(s, side); var b := edge(s + 5.0, side)
			var mid := (a + b) * 0.5
			solid(mid + Vector3(side * 3.0, -8.0, 0), Vector3(6.0, 40.0, a.distance_to(b) + 3.0), atan2(b.x - a.x, b.z - a.z)) # överlappar i svängarna
		s += 5.0
	solid(Vector3(0, field.ground(0, -14) - 2.0, 14), Vector3(40, 12, 1))
	var e := field.length - 12.0
	solid(Vector3(field.center(e), field.ground(field.center(e), e) - 2.0, -e), Vector3(40, 12, 1))


func _fountain() -> void:
	var s := 320.0; var x := field.center(s)
	for i in 4:
		solid(Vector3(x, field.ground(x, s) - 0.6, -s), Vector3(5.0, 1.2, 2.1), i * PI / 4.0)


func _bridge() -> void:
	var s := 401.0; var x := field.center(s)
	var y := field.ground(x, 394.0) + 7.0
	for side: float in [-1.0, 1.0]:
		solid(Vector3(x + side * (field.half(s) + 0.9), y - 14.0, -s), Vector3(1.2, 14.0, 1.6))
