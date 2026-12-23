class_name Terrain
extends Node3D
## Bygger mesh, kollision och spårkartor av ett SnowField, i bitar om CHUNK meter.

const CHUNK := 100.0
const TRACK_HALF := 40.0
const EDGE := 100.0
const CUTS := 4 ## Varje bit ritas som så många remsor, så att bara den närmaste behöver alla trianglar

signal wiped ## Spåren suddades

var field: SnowField
var material: ShaderMaterial
var tracks: Array[SnowTracks] = []
var _mats: Array[ShaderMaterial] = []


func build(f: SnowField, mat: ShaderMaterial) -> void:
	field = f
	material = mat
	var count := int(ceil((f.length + 100.0) / CHUNK)) + 1
	var results: Array = []
	results.resize(count)
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void: results[i] = _chunk_data(i), count)
	WorkerThreadPool.wait_for_group_task_completion(id)
	for i in count:
		var r: Array = results[i]
		var m := mat.duplicate() as ShaderMaterial
		for part: Array in r[0]:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part[0], [], part[1])
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = m
			add_child(mi)
		var t := SnowTracks.new()
		t.setup(_s0(i), CHUNK, TRACK_HALF)
		add_child(t)
		tracks.append(t)
		m.set_shader_parameter("track_map", t.get_texture())
		_mats.append(m)
		m.set_shader_parameter("track_rect", Vector4(-TRACK_HALF, -_s0(i) - CHUNK, TRACK_HALF * 2.0, CHUNK))
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_to_group("snow")
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(r[1])
		cs.shape = shape
		body.add_child(cs)
		add_child(body)


func _s0(i: int) -> float:
	return -SnowField.PRE + 10.0 + i * CHUNK


func _axis_x(fine: float) -> PackedFloat32Array:
	var xs := PackedFloat32Array()
	var x := -EDGE
	while x < EDGE - 0.01:
		xs.append(x)
		x += fine if absf(x + 0.01) < TRACK_HALF - 0.1 else 2.5
	xs.append(EDGE)
	return xs


func _axis_s(a: float, b: float, step: float) -> PackedFloat32Array:
	var list: Array[float] = []
	var n := int(round((b - a) / step))
	for i in n + 1:
		list.append(a + i * step)
	for k in field.kickers: # exakta rader vid varje läpp
		for v: float in [k.lip - 0.002, k.lip + 0.002]:
			if v > a and v < b:
				list.append(v)
	for d in field.drops:
		for v: float in [d.s, d.s + 0.004, d.s + maxf(d.run, 0.004)]:
			if v > a and v < b:
				list.append(v)
	list.sort()
	return PackedFloat32Array(list)


func _chunk_data(i: int) -> Array:
	var a := _s0(i)
	var xs := _axis_x(0.5)
	var ss := _axis_s(a, a + CHUNK, 0.5)
	var w := xs.size(); var h := ss.size()
	var v := PackedVector3Array(); v.resize(w * h)
	var nr := PackedVector3Array(); nr.resize(w * h)
	var col := PackedColorArray(); col.resize(w * h)
	var c := 0
	const E := SnowField.E
	for r in h:
		var s := ss[r]
		var mid := field.heights(xs, s); var lft := field.heights(xs, s, -E); var rgt := field.heights(xs, s, E)
		var low := field.heights(xs, s + E); var top := field.heights(xs, s - E)
		var ce := field.center(s); var hw := field.half(s)
		for q in w:
			v[c] = Vector3(xs[q], mid[q], -s)
			nr[c] = field.slant(mid[q], lft[q], rgt[q], low[q], top[q])
			col[c] = Color(1.0 - smoothstep(-1.5, 3.0, absf(xs[q] - ce) - hw), 0, 0)
			c += 1
	var parts: Array = []
	var r0_ := 0
	for k in CUTS:
		var r1_ := r0_
		while r1_ < h - 1 and ss[r1_] < a + CHUNK / CUTS * (k + 1) - 0.0001: r1_ += 1
		parts.append(_strip(v.slice(r0_ * w, (r1_ + 1) * w), nr.slice(r0_ * w, (r1_ + 1) * w), col.slice(r0_ * w, (r1_ + 1) * w), w, r1_ - r0_ + 1))
		r0_ = r1_
	# grövre kollision räcker: åkaren läser höjden direkt ur fältet
	var cx := _axis_x(1.0); var cs := _axis_s(a, a + CHUNK, 1.0)
	var faces := PackedVector3Array()
	var rows: Array[PackedVector3Array] = []
	for s in cs:
		var row := PackedVector3Array(); row.resize(cx.size())
		var hs := field.heights(cx, s)
		for q in cx.size():
			row[q] = Vector3(cx[q], hs[q], -s)
		rows.append(row)
	faces.resize((cs.size() - 1) * (cx.size() - 1) * 6)
	c = 0
	for r in rows.size() - 1:
		var r0 := rows[r]; var r1 := rows[r + 1]
		for q in r0.size() - 1:
			faces[c] = r0[q]; faces[c + 1] = r1[q]; faces[c + 2] = r0[q + 1]
			faces[c + 3] = r0[q + 1]; faces[c + 4] = r1[q]; faces[c + 5] = r1[q + 1]
			c += 6
	return [parts, faces]


## En remsa med enklare varianter för långt håll. Kanterna rörs aldrig, så det blir inga glipor mot grannen. Varianten byts
## först när felet är mindre än en halv bildpunkt.
func _strip(v: PackedVector3Array, nr: PackedVector3Array, col: PackedColorArray, w: int, h: int) -> Array:
	var idx := PackedInt32Array(); idx.resize((w - 1) * (h - 1) * 6)
	var c := 0
	for r in h - 1:
		for q in w - 1:
			var p := r * w + q
			idx[c] = p; idx[c + 1] = p + w; idx[c + 2] = p + 1
			idx[c + 3] = p + 1; idx[c + 4] = p + w; idx[c + 5] = p + w + 1
			c += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nr; arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_INDEX] = idx
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(20.0, 60.0, [])
	var lods := {}
	for k in im.get_surface_lod_count(0):
		if im.get_surface_lod_size(0, k) < 0.5: lods[im.get_surface_lod_size(0, k) * 2.0] = im.get_surface_lod_indices(0, k)
	return [arr, lods]


## Ritar en bit spår mellan två tvärsnitt, se SnowTracks.paint
func paint(a: Dictionary, b: Dictionary) -> void:
	for t in tracks:
		t.paint(a, b)


func clear_tracks() -> void:
	for t in tracks:
		t.wipe()
	wiped.emit()


func set_snow(key: String, v: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(key, v)
