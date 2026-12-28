class_name Terrain
extends Node3D
## Bygger mesh, kollision och spårkartor av ett SnowField, i bitar om CHUNK meter.

const CHUNK := 100.0
const TRACK_HALF := 40.0
const EDGE := 100.0
const CUTS := 4 ## Varje bit ritas som så många remsor, så att bara den närmaste behöver alla trianglar

const NEAR := Vector2(13.0, 16.0) ## Halva storleken på det fina nätet i djupsnö, i meter
const SHADOW_DROP := 0.45 ## Skuggorna i djupsnö kastas av marken så här långt ner, annars ligger fårorna i sin egen skugga

signal wiped ## Spåren suddades

var field: SnowField
var material: ShaderMaterial
var tracks: Array[SnowTracks] = []
var _mats: Array[ShaderMaterial] = []
var _near: Array[MeshInstance3D] = [] ## Det fina nätet, en per banbit
var _fine := -1
var _far: Array[MeshInstance3D] = [] ## Djupsnöns mark och skuggkopior: enklare tidigare på Low


func build(f: SnowField, mat: ShaderMaterial) -> void:
	field = f
	material = mat
	if f.deep > 0.0:
		mat.shader = load("res://shaders/snow_deep.gdshader")
		mat.set_shader_parameter("SPAN", SnowTracks.SPAN); mat.set_shader_parameter("ice_s", minf(f.ice.x, 99999.0))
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
			if f.deep > 0.0: _far.append(mi)
			if f.deep > 0.0:
				var sh := MeshInstance3D.new()
				sh.mesh = mesh; sh.position.y = -SHADOW_DROP; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(sh); _far.append(sh)
		var t := SnowTracks.new()
		t.setup(_s0(i), CHUNK, TRACK_HALF, f.deep > 0.0)
		add_child(t)
		tracks.append(t)
		m.set_shader_parameter("track_map", t.get_texture())
		_mats.append(m)
		m.set_shader_parameter("track_rect", Vector4(-TRACK_HALF, -_s0(i) - CHUNK, TRACK_HALF * 2.0, CHUNK))
		if f.deep > 0.0:
			m.set_shader_parameter("height_map", ImageTexture.create_from_image(r[2]))
			var pm := m.duplicate() as ShaderMaterial
			pm.shader = load("res://shaders/snow_patch.gdshader")
			pm.set_shader_parameter("track_map", t.get_texture())
			_mats.append(pm)
			var pi := MeshInstance3D.new()
			pi.material_override = pm; pi.visible = false
			pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pi.custom_aabb = AABB(Vector3(-40, -900, -_s0(i) - CHUNK), Vector3(80, 1000, CHUNK))
			add_child(pi)
			_near.append(pi)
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


## Det fina nätet följer kameran i steg om en halvmeter, så att det alltid ligger exakt på markens rutor
func _process(_dt: float) -> void:
	if _near.is_empty(): return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	if _fine != (1 if Game.data.quality > 0 else 0):
		_fine = 1 if Game.data.quality > 0 else 0
		var g := _grid(0.5 / (6 if _fine else 3))
		for n in _near: n.mesh = g
		for n in _far: n.lod_bias = 1.0 if _fine else 0.3
	var fwd := -cam.global_basis.z; fwd.y = 0.0
	var p := cam.global_position + fwd.normalized() * 9.0
	var c := Vector2(roundf(p.x * 2.0) * 0.5, roundf(p.z * 2.0) * 0.5)
	set_snow("patch_rect", Vector4(c.x, c.y, NEAR.x, NEAR.y))
	for i in _near.size():
		var s := -c.y - _s0(i)
		_near[i].visible = s > -NEAR.y and s < CHUNK + NEAR.y


func _grid(step: float) -> ArrayMesh:
	var nx := int(roundf(NEAR.x * 2.0 / step)); var nz := int(roundf(NEAR.y * 2.0 / step))
	var v := PackedVector3Array(); v.resize((nx + 1) * (nz + 1))
	var idx := PackedInt32Array(); idx.resize(nx * nz * 6)
	var c := 0
	for z in nz + 1:
		for x in nx + 1:
			v[c] = Vector3(x * step - NEAR.x, 0, z * step - NEAR.y); c += 1
	c = 0
	for z in nz:
		for x in nx:
			var p := z * (nx + 1) + x
			idx[c] = p; idx[c + 1] = p + 1; idx[c + 2] = p + nx + 1
			idx[c + 3] = p + 1; idx[c + 4] = p + nx + 2; idx[c + 5] = p + nx + 1
			c += 6
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Höjd och lutning i ett rutnät om en halvmeter, för det fina nätet. Rutor med ett stup märks så att den vanliga marken ritas där.
func _height_image(v: PackedVector3Array, nr: PackedVector3Array, xs: PackedFloat32Array, ss: PackedFloat32Array, a: float) -> Image:
	var w := xs.size(); var q0 := 0
	while xs[q0] < -37.51: q0 += 1
	var cols := 156; var rows := int(CHUNK * 2.0) + 1
	var px := PackedFloat32Array(); px.resize(cols * rows * 4)
	for r in ss.size():
		var k := (ss[r] - a) * 2.0
		if absf(k - roundf(k)) > 0.001: continue
		var row := rows - 1 - int(roundf(k)) # bilden börjar längst ner i backen, som spårkartan
		for q in cols:
			var i := r * w + q0 + q; var o := (row * cols + q) * 4
			px[o] = v[i].y; px[o + 2] = nr[i].x; px[o + 3] = nr[i].z
	for r in rows - 1:
		for q in cols - 1:
			var o := (r * cols + q) * 4
			var y := [px[o], px[o + 4], px[o + cols * 4], px[o + cols * 4 + 4]]
			if y.max() - y.min() > 1.35: px[o + 1] = 1.0
	return Image.create_from_data(cols, rows, false, Image.FORMAT_RGBAF, px.to_byte_array())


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
	for o in field.shapes: # tätare rader där klippkanten slingrar sig
		if o is SnowField.Drift:
			var q := o as SnowField.Drift; var y := q.s - q.bow * 2.5 - 0.45
			while y < q.s + 0.5 + q.run_():
				if y > a and y < b: list.append(y + 0.013)
				y += 0.25
		if o is SnowField.Cliff:
			var c := o as SnowField.Cliff; var v := c.s - c.amp * 1.5
			while v < c.s + c.amp * 1.5 + 1.0:
				if v > a and v < b: list.append(v + 0.013)
				v += 0.25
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
			col[c] = Color(1.0 - smoothstep(-1.5, 3.0, absf(xs[q] - ce) - hw) if field.deep == 0.0 else 0.0, 0, 0)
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
	return [parts, faces, _height_image(v, nr, xs, ss, a) if field.deep > 0.0 else null]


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
