class_name MouthBit
extends BoneAttachment3D
## Tandpetare, klubba eller snus. Tandpetaren och klubban rullas runt i munnen ibland, snusen ligger där den ligger.

const KINDS: Array[String] = ["toothpick", "lollipop", "snus"]

var kind := ""
var _in := Node3D.new() ## ligger i springan mellan läpparna: y rakt ut, z uppåt
var _to := Vector2.ZERO ## dit den ska: x i sidled, y upp och ner, radianer
var _now := Vector2.ZERO
var _wait := 1.0
var _roll := 0.0


func setup(vis: RiderVisual, face_i: int, what: String) -> void:
	bone_idx = vis.skel.find_bone("head")
	if _in.get_parent() == null: add_child(_in)
	if what != kind:
		kind = what; _now = Vector2.ZERO; _to = Vector2.ZERO
		for c in _in.get_children(): c.free()
	if _in.get_child_count() == 0: _build()
	var rest := vis.skel.get_bone_global_rest(bone_idx).basis.inverse()
	var out: Vector3 = (rest * ({"toothpick": Vector3(1.0, -0.10, 0.62), "lollipop": Vector3(1.0, -0.16, 0.30), "snus": Vector3(1.0, 0.0, 0.0)}[kind] as Vector3)).normalized()
	var up: Vector3 = (rest * Vector3.UP - out * (rest * Vector3.UP).dot(out)).normalized()
	_in.transform = Transform3D(Basis(out.cross(up), out, up), Spliff.find(vis, face_i))


func _build() -> void:
	match kind:
		"toothpick":
			var wood := Spliff._mat("d9b36c")
			Spliff._part(_in, 0.0021, 0.0021, 0.062, 0.013, wood)
			Spliff._part(_in, 0.0021, 0.0005, 0.012, 0.050, wood)
		"lollipop":
			Spliff._part(_in, 0.0021, 0.0021, 0.066, 0.043, Spliff._mat("f4efe2"))
			var red := Spliff._mat("e3203f"); red.roughness = 0.12
			_ball(Vector3(0.0165, 0.0150, 0.0165), Vector3(0, 0.004, 0), red)
			for a: float in [0.6, 2.7, 4.8]: # vita stripor runt
				var ring := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.0148; t.outer_radius = 0.0171; t.rings = 24; t.ring_segments = 6; t.material = Spliff._mat("fff4ea")
				ring.mesh = t; ring.position.y = 0.004; ring.rotation = Vector3(1.15, a, 0); _in.add_child(ring)
		"snus":
			_ball(Vector3(0.0105, 0.0052, 0.0036), Vector3(-0.004, -0.0022, 0.0012), Spliff._mat("f6f3ea")) # prillan tittar fram under läppen


func _ball(r: Vector3, at: Vector3, m: Material) -> void:
	var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 24; s.rings = 12
	var i := MeshInstance3D.new(); i.mesh = s; i.scale = r; i.position = at; i.material_override = m; _in.add_child(i)


func _process(dt: float) -> void:
	if kind == "snus" or not is_visible_in_tree() or _in.get_child_count() == 0: return
	_wait -= dt
	if _wait <= 0.0: # flyttas till andra mungipan, eller bara ett litet ryck
		_wait = randf_range(1.2, 4.0)
		_to = Vector2(randf_range(-0.42, 0.42), randf_range(-0.20, 0.30))
	var old := _now
	_now = _now.lerp(_to, 1.0 - exp(-9.0 * dt))
	_roll += (_now.x - old.x) * 5.0
	for c: Node3D in _in.get_children():
		if not c.has_meta("at"): c.set_meta("at", c.transform)
		c.transform = Transform3D(Basis(Vector3(0, 0, 1), _now.x) * Basis(Vector3(1, 0, 0), _now.y) * Basis(Vector3(0, 1, 0), _roll), Vector3.ZERO) * (c.get_meta("at") as Transform3D)
