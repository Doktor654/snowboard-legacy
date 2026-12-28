class_name SnowLoad
extends RefCounted
## Snön som ligger på granarna och stenarna. Hur många granar som har lite, lagom och mycket snö ställs per bana i SHARE.

## Bana: andelen granar med [lite, lagom, mycket] snö, i procent
const SHARE := {"hill": [15, 35, 50], "berget": [3, 17, 80]}
const LEVELS := 6 ## Två varianter var av lite, lagom och mycket. En rad var i tree_impostor.png, se treeload.gdshaderinc
const NEAR := 5.0 ## Grannar närmare än så ska helst inte se likadana ut
static var force := -1 ## 0-2: alla granar får lite, lagom eller mycket (bilder)


## Byter granarna mot de snötyngda (samma stam och barr, snön är ny)
static func trees(meshes: Dictionary) -> void:
	var root: Node3D = (load("res://assets/models/trees.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		Scenery.dress(mi.mesh); meshes[str(mi.name)] = mi.mesh
	root.free()


# ---------------------------------------------------------------- granarna

## Delar ut snön: varje rad i trees = [sort, Transform3D] får nivån 0-5 sist. Samma skog ger alltid samma snö. Mängderna dras ur en
## blandad påse om hundra lappar, så att andelarna stämmer. Lite och lagom hamnar inte bredvid sin like om det går att undvika.
static func deal(trees_: Array, course_id: String) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 97
	var share: Array = SHARE.get(course_id, SHARE.hill); var bag: Array[int] = []; var grid := {}
	for t: Array in trees_:
		if bag.is_empty():
			for k in 3: for i in int(share[k]): bag.append(k)
			for i in range(bag.size() - 1, 0, -1): var j := r.randi_range(0, i); var b := bag[i]; bag[i] = bag[j]; bag[j] = b
		var o := (t[1] as Transform3D).origin; var p := Vector2(o.x, o.z); var c := Vector2i((p / NEAR).floor()); var seen := [0, 0, 0, 0, 0, 0]
		for a in range(-1, 2): for b in range(-1, 2):
			for q: Vector3 in grid.get(c + Vector2i(a, b), []):
				if Vector2(q.x, q.y).distance_to(p) < NEAR: seen[int(q.z)] += 1
		var pick := bag.size() - 1
		for i in mini(bag.size(), 12):
			var k := bag[bag.size() - 1 - i]
			if k == 2 or seen[k * 2] + seen[k * 2 + 1] == 0: pick = bag.size() - 1 - i; break
		var k: int = bag[pick] if force < 0 else force; bag.remove_at(pick)
		var lv := k * 2 + (r.randi() % 2 if seen[k * 2] == seen[k * 2 + 1] else int(seen[k * 2] > seen[k * 2 + 1]))
		t.append(lv)
		if not grid.has(c): grid[c] = []
		grid[c].append(Vector3(p.x, p.y, lv))


static func tree_material(toon: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.resource_name = "snowcap_tree"
	m.shader = tree_shader(toon); m.set_shader_parameter("tree_fade", Scenery.tree_range)
	return m


static func tree_shader(toon: bool) -> Shader:
	return load("res://shaders/treesnow_toon.gdshader" if toon else "res://shaders/treesnow.gdshader")


# ---------------------------------------------------------------- stenarna
## Kuddarna på stenar och klippor samlas i ett nät per TILE meter, drivorna runt foten i ett annat med samma snö som marken

const TILE := 120.0
const DRIFT_TILE := 40.0 ## Drivorna har markens dyra snö, så de ritas bara nära
const DRIFT_FAR := 110.0
var _caps := {}
var _drifts := {}


## Kudde ovanpå en kantig sten. ring = Mountain.rocks varv av hörn uppifrån och ner, r = stenens halva mått
func cap(ring: Array[Array], p: Vector3, r: Vector3) -> void:
	var rnd := _dice(p); var k := ring[1].size(); var m := k * 2; var thick := clampf(0.10 + 0.13 * minf(r.x, r.z), 0.13, 0.42)
	var hang := _wave(rnd, 4); var rows: Array[PackedVector3Array] = []; var top: Vector3 = ring[0][0] if ring[0].size() else p
	var corner := func(j: int, i: float) -> Vector3: # punkt på varvet, i hörn räknat från det raka varvets första
		var x := i - (0.5 if j % 2 == 1 else 0.0); var a := int(floorf(x)); return (ring[j][posmod(a, k)] as Vector3).lerp(ring[j][posmod(a + 1, k)], x - a)
	for f: Array in [[0, 0.5, 1.45, 0.0], [0, 1.0, 1.12, 0.25], [1, 0.62, 0.72, 0.55], [1, 0.94, 0.28, 0.75], [1, 1.0, -0.10, 0.62], [1, 0.90, -0.40, 0.0]]:
		var row := PackedVector3Array()
		for i in m:
			var one: Vector3 = corner.call(1, i * 0.5); var out := Vector3(one.x - p.x, 0, one.z - p.z).normalized()
			var q: Vector3 = top.lerp(one, f[1]) if f[0] == 0 else one.lerp(corner.call(2, i * 0.5), f[1] * (0.45 + 0.50 * hang.call(float(i) / m)))
			row.append(q + Vector3.UP * thick * f[2] + out * thick * f[3])
		var soft := row.duplicate() # stenens hörn rundas av, snö har inga
		for i in m: soft[i] = row[i].lerp((row[posmod(i - 1, m)] + row[(i + 1) % m]) * 0.5, 0.6)
		rows.append(soft)
	_shell(_tile(_caps, p.z), rows, top + Vector3.UP * thick * 1.45)


## Driva runt foten: en ring på marken som når en bit upp på stenen. r = stenens halva mått, turn = hur den är vriden
func drift(field: SnowField, p: Vector3, r: Vector3, turn: Basis, up := 0.30) -> void:
	var rnd := _dice(p); const M := 16; var wide := _wave(rnd, 5); var tall := _wave(rnd, 4); var rows: Array[PackedVector3Array] = []
	for f: Array in [[0.55, 1.0], [0.92, 0.95], [1.16, 0.52], [1.42, 0.13], [1.72, -0.10]]:
		var row := PackedVector3Array()
		for i in M:
			var a := TAU * i / M; var t := float(i) / M; var e: Vector3 = turn * Vector3(cos(a) * r.x, 0, sin(a) * r.z) * (f[0] * (0.88 + 0.30 * wide.call(t) * smoothstep(0.9, 1.4, f[0])))
			var x := p.x + e.x; var z := p.z + e.z; row.append(Vector3(x, field.height(x, z) + clampf(r.y, 0.4, 2.2) * up * (0.6 + 0.8 * tall.call(t)) * f[1], z))
		rows.append(row)
	_shell(_tile(_drifts, p.z, DRIFT_TILE), rows)


## Snö på klippväggens hyllor: få och långa, aldrig småfläckar. grid = väggens hörn, kolumn för kolumn uppifrån och ner
func ledges(grid: Array[Array]) -> void:
	if grid.size() < 4: return
	var rnd := _dice(grid[0][0]); var levels := grid[0].size() - 1; var used: Array[int] = []; used.resize(grid.size()); used.fill(-9)
	for j in range(2, levels): # raden närmast krönet har snökanten
		var i := rnd.randi_range(0, 5)
		while i < grid.size() - 3:
			var n := mini(rnd.randi_range(3, 7), grid.size() - 1 - i)
			for k in n: # en hylla är någorlunda plan, skjuter ut från väggen ovanför och ligger inte rakt under en annan
				if j - used[i + k] < 3 or grid[i + k][j].z > grid[i + k][j - 1].z - 0.06: n = k; break
				var d: Vector3 = grid[i + k + 1][j] - grid[i + k][j]
				if absf(d.y) > absf(d.x) * 0.7 or absf(d.z) > absf(d.x) * 1.3: n = k; break
			if n > 1: _ledge(grid, i, n, j, rnd); for k in n + 1: used[i + k] = j
			if n > 1: i += n + rnd.randi_range(3, 8)
			else: i += 1


## En hylla utanför klippväggens rutnät: punkterna längs kanten, hur djup hyllan är och åt vilket håll väggen vetter
func shelf(pts: Array, deep: float, to: Vector3) -> void:
	var grid: Array[Array] = []
	for q: Vector3 in pts: grid.append([q - to * deep + Vector3.UP * (0.25 + deep * 0.5), q])
	_ledge(grid, 0, pts.size() - 1, 1, _dice(pts[0]), to)


## Snö på en hylla: underkanten följer stenens kant från hörn till hörn, ovansidan lutar in mot väggen ovanför och är olika hög
func _ledge(grid: Array[Array], i: int, n: int, j: int, rnd: RandomNumberGenerator, to := Vector3.FORWARD) -> void:
	var steps := n * 3; var rows: Array[PackedVector3Array] = []; var high := _wave(rnd, n + 2); var deep := _wave(rnd, n + 1); var tall := rnd.randf_range(0.42, 0.72)
	for prof: Array in [[1.0, -0.12, 0.0], [0.86, 0.22, 0.0], [0.52, 0.66, 0.0], [0.20, 0.96, 0.0], [0.0, 1.0, -0.03], [0.0, 0.86, -0.13], [0.0, -0.3, -0.13]]: # upp längs väggen, ut, ner
		var row := PackedVector3Array()
		for k in steps + 1:
			var x := float(k) / 3.0; var a := mini(int(x), n - 1); var end := pow(clampf(minf(x, n - x) / 0.8, 0.0, 1.0), 0.6)
			var q: Vector3 = (grid[i + a][j] as Vector3).lerp(grid[i + a + 1][j], x - a); var wall: Vector3 = (grid[i + a][j - 1] as Vector3).lerp(grid[i + a + 1][j - 1], x - a)
			var h: float = tall * (0.45 + 0.85 * high.call(x / n * 0.9)) * end; var w: float = (0.26 + 0.30 * deep.call(x / n * 0.9)) * end
			row.append(q.lerp(wall, h * prof[0]) + Vector3.UP * prof[2] * end + to * w * prof[1])
		rows.append(row)
	_shell(_tile(_caps, grid[i][j].z), rows, null, false)


## Snön som hänger ut över klippans krön: rund framkant som buktar och hänger olika långt
func cornice(field: SnowField, c: SnowField.Shape, u0: float, u1: float, reach := 0.0) -> void: # reach = så långt stenen under sticker ut
	var rnd := _dice(Vector3(u0, 0, -c.s)); var x0 := field.center(c.s); var n := int((u1 - u0) / 0.75); if n < 2: return
	var big := minf(c.fall / 6.0 + 0.35, 1.0); var out := _wave(rnd, maxi(3, n / 5)); var hang := _wave(rnd, maxi(3, n / 4)); var rows: Array[PackedVector3Array] = []
	for prof: Array in [[-0.8, 0.02, 0.0], [-0.15, 0.03, 0.0], [0.45, -0.03, 0.05], [0.88, -0.22, 0.25], [1.0, -0.50, 0.55], [0.86, -0.62, 1.0], [0.35, -0.60, 0.95], [-0.25, -0.55, 0.5]]: # ut, ner, hur mycket hänget räknas
		var row := PackedVector3Array()
		for i in n + 1:
			var t := float(i) / n; var u := lerpf(u0, u1, t); var x := x0 + u; var e: float = c.edge(u); var end := smoothstep(0.0, 0.06, minf(t, 1.0 - t))
			var w: float = (0.70 + 0.70 * out.call(t)) * big * lerpf(0.4, 1.0, end); var top := field.height(x, -(e - 0.12)); var z: float = -(e - 0.05) - w * prof[0] - reach * clampf(prof[0] * 2.0, 0.0, 1.0)
			row.append(Vector3(x, (maxf(top, field.height(x, z)) if prof[0] < 0.0 else top) + (prof[1] * 1.15 - 0.75 * hang.call(t) * prof[2]) * big, z))
		rows.append(row)
	_shell(_tile(_caps, -c.s), rows, null, false)


## Backens runda stenar har en färdig kudde i trees.glb
func model(mesh: Mesh, at: Transform3D) -> void:
	var a := mesh.surface_get_arrays(0); var st := _tile(_caps, at.origin.z); var i0: int = st.v.size()
	for i in a[Mesh.ARRAY_VERTEX].size(): st.v.append(at * (a[Mesh.ARRAY_VERTEX][i] as Vector3)); st.n.append((at.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
	for i: int in a[Mesh.ARRAY_INDEX]: st.ix.append(i0 + i)


func commit(parent: Node3D) -> void:
	for d: Array in [[_caps, _cap_mat()], [_drifts, _ground_mat()]]:
		for k: int in d[0]:
			var s: Dictionary = d[0][k]; var a := []; a.resize(Mesh.ARRAY_MAX); var col := PackedColorArray(); col.resize(s.v.size()); col.fill(Color.BLACK)
			a[Mesh.ARRAY_VERTEX] = PackedVector3Array(s.v); a[Mesh.ARRAY_NORMAL] = PackedVector3Array(s.n); a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = PackedInt32Array(s.ix)
			var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60.0, 25.0, []) # glesare på håll
			var mi := MeshInstance3D.new(); mi.mesh = im.get_mesh(); mi.material_override = d[1]; mi.layers = 2 # åkarens eget ljus träffar bara lager 1
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.add_to_group("rock_snow"); parent.add_child(mi)
			if d[0] == _drifts: mi.visibility_range_end = DRIFT_FAR; mi.visibility_range_end_margin = 10.0
	_caps = {}; _drifts = {}


static func _tile(d: Dictionary, z: float, size := TILE) -> Dictionary:
	var k := int(floorf(z / size))
	if not d.has(k): d[k] = {"v": [], "n": [], "ix": []}
	return d[k]


## Mjukt skal mellan raderna, inifrån och ut. closed = raden går runt, top = en spets i mitten
static func _shell(st: Dictionary, rows: Array[PackedVector3Array], top: Variant = null, closed := true) -> void:
	var i0: int = st.v.size(); var m := rows[0].size(); var nn := PackedVector3Array(); var tri: Array[int] = []; var v: Array[Vector3] = []
	for r in rows: v.append_array(r)
	for j in rows.size() - 1:
		for i in (m if closed else m - 1):
			var a := j * m + i; var b := j * m + (i + 1) % m; tri.append_array([a, a + m, b + m, a, b + m, b])
	if top != null:
		v.append(top)
		for i in m: tri.append_array([v.size() - 1, i, (i + 1) % m])
	nn.resize(v.size()); var way := 0.0
	for t in range(0, tri.size(), 3): # framsidan är den som pekar uppåt i det stora hela
		way += (v[tri[t + 1]] - v[tri[t]]).cross(v[tri[t + 2]] - v[tri[t]]).y
	for t in range(0, tri.size(), 3):
		if way < 0.0: var q := tri[t + 1]; tri[t + 1] = tri[t + 2]; tri[t + 2] = q
		var n := (v[tri[t + 1]] - v[tri[t]]).cross(v[tri[t + 2]] - v[tri[t]])
		for k in 3: nn[tri[t + k]] += n
		st.ix.append_array([i0 + tri[t], i0 + tri[t + 2], i0 + tri[t + 1]])
	st.v.append_array(v)
	for n in nn: st.n.append(n.normalized())


## Egen slump per sten, så att banans egen (som placerar allt) inte rubbas
static func _dice(p: Vector3) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new(); r.seed = hash(Vector2i(roundi(p.x * 10.0), roundi(p.z * 10.0))); return r


## Mjuk slumpkurva 0-1 som går ihop i ändarna, k toppar
static func _wave(r: RandomNumberGenerator, k: int) -> Callable:
	var v: Array[float] = []
	for i in k: v.append(r.randf())
	return func(t: float) -> float: var x := fposmod(t, 1.0) * k; var i := int(x); return lerpf(v[i % k], v[(i + 1) % k], smoothstep(0.0, 1.0, x - i))


static func _cap_mat() -> ShaderMaterial:
	if Scenery._mats.has("rocksnow"): return Scenery._mats["rocksnow"]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/rocksnow.gdshader"); m.set_shader_parameter("toon", 1.0 if Scenery._toon else 0.0); Scenery._mats["rocksnow"] = m
	return m


## Samma snö som marken, delas med snön över tunneln på Berget
static func _ground_mat() -> ShaderMaterial:
	if Scenery._mats.has("cave_top"): return Scenery._mats["cave_top"]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/snow.gdshader"); Scenery._mats["cave_top"] = m
	for k: String in ["fine", "wind", "broken"]: m.set_shader_parameter(k + "_tex", load("res://assets/textures/snow_%s.png" % k))
	m.set_shader_parameter("track_rect", Vector4(9000, 9000, 1, 1)); m.set_shader_parameter("sun_dir", Atmosphere.sun_dir())
	return m
