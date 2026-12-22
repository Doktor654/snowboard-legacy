class_name Terrain
extends Node3D
## Bygger mesh, kollision och spårkartor av ett SnowField, i bitar om CHUNK meter.

const CHUNK := 100.0
const TRACK_HALF := 40.0
const EDGE := 100.0

var field: SnowField
var material: ShaderMaterial
var tracks: Array[SnowTracks] = []
var paints: Array[PaintMap] = []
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
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r[0])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var m := mat.duplicate() as ShaderMaterial
		mi.material_override = m
		add_child(mi)
		var t := SnowTracks.new()
		t.setup(_s0(i), CHUNK, TRACK_HALF)
		add_child(t)
		tracks.append(t)
		m.set_shader_parameter("track_map", t.get_texture())
		var pm := PaintMap.new()
		pm.setup(_s0(i), CHUNK, TRACK_HALF)
		add_child(pm)
		paints.append(pm)
		_mats.append(m)
		m.set_shader_parameter("paint_map", pm.get_texture())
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
	var idx := PackedInt32Array(); idx.resize((w - 1) * (h - 1) * 6)
	var c := 0
	for r in h:
		for q in w:
			v[c] = Vector3(xs[q], field.height(xs[q], -ss[r]), -ss[r])
			nr[c] = field.normal(xs[q], -ss[r])
			col[c] = Color(1.0 - smoothstep(-1.5, 3.0, absf(xs[q] - field.center(ss[r])) - field.half_width), 0, 0)
			c += 1
	c = 0
	for r in h - 1:
		for q in w - 1:
			var p := r * w + q
			idx[c] = p; idx[c + 1] = p + w; idx[c + 2] = p + 1
			idx[c + 3] = p + 1; idx[c + 4] = p + w; idx[c + 5] = p + w + 1
			c += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	# grövre kollision räcker: åkaren läser höjden direkt ur fältet
	var cx := _axis_x(1.0); var cs := _axis_s(a, a + CHUNK, 1.0)
	var faces := PackedVector3Array()
	var rows: Array[PackedVector3Array] = []
	for s in cs:
		var row := PackedVector3Array()
		for x in cx:
			row.append(Vector3(x, field.height(x, -s), -s))
		rows.append(row)
	for r in rows.size() - 1:
		var r0 := rows[r]; var r1 := rows[r + 1]
		for q in r0.size() - 1:
			faces.append_array([r0[q], r1[q], r0[q + 1], r0[q + 1], r1[q], r1[q + 1]])
	return [arr, faces]


## Ritar en bit spår mellan två tvärsnitt, se SnowTracks.paint
func paint(a: Dictionary, b: Dictionary) -> void:
	for t in tracks:
		t.paint(a, b)


func clear_tracks() -> void:
	for t in tracks:
		t.wipe()
	for p in paints:
		p.wipe()


func show_paint(on: bool) -> void:
	set_snow("paint", 1.0 if on else 0.0)


func set_snow(key: String, v: float) -> void:
	for m in _mats:
		m.set_shader_parameter(key, v)
