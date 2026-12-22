class_name Street
extends Scenery
## Slaskköping by Night, gråversionen: rätt mått på allt man åker på, grå lådor runt om.

const WALL := 2.0 ## Meter från gatans kant till husväggen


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
	_houses()
	_fountain()
	_bridge()
	for a: Array in [["1  P-HUSET", 44, 1], ["2  SKOLAN", 128, -1], ["3  GÅGATAN", 186, 1], ["4  TORGET", 338, -1], ["5  JÄRNVÄGSBRON", 392, 0], ["6  HAMNTRAPPAN", 506, 1]]:
		_name(a[0], a[1], a[2])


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


func _houses() -> void:
	var tones := ["grey", "grey_dark", "grey_light"]
	for side: float in [-1.0, 1.0]:
		var s := -14.0; var i := 0 if side < 0 else 1
		while s < 34.0: # parkeringstaket: låg kant och husets sida
			var a := edge(s, side); var b := edge(s + 6.0, side)
			box((a + b) * 0.5 + Vector3(side * 0.3, -7.0, 0), Vector3(0.6, 16.0, 6.1), 0.0, "grey_dark"); s += 6.0
		s = 34.5
		while s < 560.0:
			var l := rng.randf_range(11.0, 17.0)
			var a := edge(s, side, 0.4); var b := edge(s + l, side, 0.4)
			var tall := rng.randf_range(9.0, 17.0)
			var yaw := atan2(b.x - a.x, b.z - a.z)
			var mid := (a + b) * 0.5
			var out := Basis(Vector3.UP, yaw) * Vector3.RIGHT
			if out.x * side < 0.0: out = -out
			box(mid + out * 5.0 + Vector3.UP * (tall * 0.5 - 9.0), Vector3(10.0, tall + 18.0, a.distance_to(b) - 0.3), yaw, tones[i % 3])
			box(mid + out * 5.0 + Vector3.UP * (tall + 0.2), Vector3(10.6, 0.4, a.distance_to(b) + 0.2), yaw, "snowcap")
			i += 1; s += l
	for k in 60: # siluett längre bort
		var side := -1.0 if k % 2 == 0 else 1.0
		var s := rng.randf_range(-60.0, 700.0)
		var tall := rng.randf_range(20.0, 38.0)
		box(Vector3(side * rng.randf_range(45.0, 95.0), field.base(s) + tall * 0.5 - 18.0, -s), Vector3(rng.randf_range(12, 20), tall + 14.0, rng.randf_range(12, 22)), 0.0, tones[k % 3])


func _fountain() -> void:
	var s := 320.0; var x := field.center(s)
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new(); m.top_radius = 2.6; m.bottom_radius = 2.6; m.height = 1.6; m.radial_segments = 32
	mi.mesh = m; mi.material_override = Scenery.material("grey_light")
	add_child(mi)
	mi.position = Vector3(x, field.ground(x, s) - 0.2, -s)
	for i in 4:
		solid(Vector3(x, field.ground(x, s) - 0.6, -s), Vector3(5.0, 1.2, 2.1), i * PI / 4.0)


func _bridge() -> void:
	var s := 401.0; var x := field.center(s)
	var y := field.ground(x, 394.0) + 7.0
	box(Vector3(x, y + 0.5, -s), Vector3(60, 1.0, 5.0), 0.0, "grey_dark")
	box(Vector3(x, y + 2.7, -s), Vector3(46, 3.0, 3.2), 0.0, "grey_light")
	for side: float in [-1.0, 1.0]:
		var u := field.half(s) + 0.9
		box(Vector3(x + side * u, y - 7.0, -s), Vector3(1.2, 14.0, 1.6), 0.0, "grey", true)


## Skylt med spottens nummer och namn. side 0 = rakt över gatan
func _name(t: String, s: float, side: int) -> void:
	var l := Label3D.new()
	l.text = t; l.font = Style.fat(); l.font_size = 220; l.pixel_size = 0.012; l.outline_size = 40
	l.modulate = Style.GOLD; l.outline_modulate = Style.INK
	add_child(l)
	if side == 0:
		l.position = Vector3(field.center(s), field.ground(field.center(s), s) + 7.5, -s - 4.2)
		return
	l.position = edge(s, side, -0.6) + Vector3.UP * 5.5
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side > 0 else HORIZONTAL_ALIGNMENT_LEFT
