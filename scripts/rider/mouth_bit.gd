class_name MouthBit
extends BoneAttachment3D
## Tandpetare, klubba eller snus. Klubban är inne i munnen, så bara pinnen syns. Snusen syns på att överläppen putar ut.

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
	var out: Vector3 = (rest * ({"toothpick": Vector3(1.0, -0.10, 0.62), "lollipop": Vector3(1.0, -0.22, 0.50), "snus": Vector3(1.0, 0.0, 0.0)}[kind] as Vector3)).normalized()
	var up: Vector3 = (rest * Vector3.UP - out * (rest * Vector3.UP).dot(out)).normalized()
	_in.transform = Transform3D(Basis(out.cross(up), out, up), Spliff.find(vis, face_i))


func _build() -> void:
	match kind:
		"toothpick":
			var wood := Spliff._mat("d9b36c")
			Spliff._part(_in, 0.0021, 0.0021, 0.062, 0.013, wood)
			Spliff._part(_in, 0.0021, 0.0005, 0.012, 0.050, wood)
		"lollipop":
			Spliff._part(_in, 0.0020, 0.0020, 0.076, 0.022, Spliff._mat("f7f4ec"))


static var _shaped := {} ## nät -> samma nät med formen mun_snus


## Byter till ett nät som också kan puta med överläppen
static func shape(m: MeshInstance3D) -> void:
	var from := m.mesh as ArrayMesh
	if from in _shaped.values(): return
	if not _shaped.has(from): _shaped[from] = _with_shapes(from)
	m.mesh = _shaped[from]


static func _with_shapes(from: ArrayMesh) -> ArrayMesh:
	var to := ArrayMesh.new(); to.blend_shape_mode = from.blend_shape_mode
	for i in from.get_blend_shape_count(): to.add_blend_shape(from.get_blend_shape_name(i))
	to.add_blend_shape("mun_snus")
	var rel := from.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	for s in from.get_surface_count():
		var a := from.surface_get_arrays(s); var forms := from.surface_get_blend_shape_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var f := []; f.resize(Mesh.ARRAY_MAX); var fv := v.duplicate(); var fn := n.duplicate(); var ft: Variant = a[Mesh.ARRAY_TANGENT]
		if rel: fv.fill(Vector3.ZERO); fn.fill(Vector3.ZERO)
		for i in v.size():
			var p := v[i]
			if absf(p.y - Spliff.MOUTH) > 0.05 or p.x < 0.07 or absf(p.z) > 0.06: continue
			var q := _push(p); var e := 0.0006
			if q == Vector3.ZERO: continue
			# normalen följer med ytan: två små steg längs den
			var u := n[i].cross(Vector3.UP).normalized(); var w := n[i].cross(u)
			var nn := (u * e + _push(p + u * e) - q).cross(w * e + _push(p + w * e) - q).normalized()
			if nn.dot(n[i]) < 0.0: nn = -nn
			fv[i] = q if rel else p + q; fn[i] = nn - n[i] if rel else nn
		f[Mesh.ARRAY_VERTEX] = fv; f[Mesh.ARRAY_NORMAL] = fn
		if ft != null:
			var t := (ft as PackedFloat32Array).duplicate()
			if rel: t.fill(0.0)
			f[Mesh.ARRAY_TANGENT] = t
		forms.append(f)
		to.add_surface_from_arrays(from.surface_get_primitive_type(s), a, forms)
		to.surface_set_material(s, from.surface_get_material(s)); to.surface_set_name(s, from.surface_get_name(s))
	return to


## Hur långt en punkt flyttas: prillan ligger högt upp under överläppen, lite åt sidan
static func _push(p: Vector3) -> Vector3:
	var y := p.y - Spliff.MOUTH
	if y < 0.0: return Vector3.ZERO
	var d := sqrt(pow((p.z - 0.0085) / 0.0225, 2.0) + pow((y - 0.010) / (0.0145 if y > 0.010 else 0.022), 2.0))
	return Vector3(0.0092, 0.0016, 0.0008) * (1.0 - smoothstep(0.42, 1.0, d))


func _process(dt: float) -> void:
	if not is_visible_in_tree() or _in.get_child_count() == 0: return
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
