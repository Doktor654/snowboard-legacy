class_name Scenery
extends Node3D
## Klär banan: modeller från Blender, skog, lift, graffiti och hinder.

const TEX := "res://assets/textures/"
const TREE_KINDS: Array[String] = ["tree_a", "tree_b", "tree_c"]
const TREE_CELL := 20.0 ## Skogen ritas i rutor om så många meter. Nära är riktiga granar, längre bort impostorbilder
const TREE_FADE := 10.0 ## Så många meter tar övergången mellan gran och bild. Samma tal står i shadrarna
const IMPOSTOR_CELL := Vector2i(256, 512) ## En sorts ruta i tree_impostor.png
static var tree_range := 45.0 ## Närmare än så är granarna riktiga modeller. Sätts av kvaliteten
static var _mats := {}
var course: Course
var field: SnowField
var meshes := {}
var rng := RandomNumberGenerator.new()
var snow_ := SnowLoad.new() ## Snön på stenarna
var ink: MeshInstance3D ## Hoppens tuschlinjer, syns bara i tecknat läge


static func material(n: String) -> Material:
	if _mats.has(n):
		return _mats[n]
	if n == "snowcap_tree": _mats[n] = SnowLoad.tree_material(_toon); return _mats[n]
	var s: Dictionary = { # textur, färg, råhet, metall, frost, variation
		"needle": ["", "33452f", 1.0, 0.0, 0.0, 0.5], "snowcap": ["", "d6dce8", 0.95, 0.0, 0.0, 0.06], "bark": ["bark", "ffffff", 1.0, 0.0, 0.2, 0.0],
		"rust": ["rust", "ffffff", 0.7, 0.35, 0.05, 0.0], "steel": ["steel", "b9bcc4", 0.45, 0.6, 0.2, 0.0], "paint": ["paint", "6f8a86", 0.7, 0.1, 0.2, 0.0],
		"plywood": ["plywood", "e6dccb", 0.95, 0.0, 0.12, 0.0], "hdpe": ["", "d9b23a", 0.35, 0.0, 0.0, 0.0], "rock": ["rock", "ffffff", 1.0, 0.0, 0.15, 0.2],
		"container": ["paint", "a8442c", 0.7, 0.1, 0.1, 0.0], "container_frame": ["paint", "8a3423", 0.7, 0.1, 0.1, 0.0], "speaker": ["", "1c1b1d", 0.9, 0.0, 0.3, 0.0],
		"window": ["", "ffb95e", 0.4, 0.0, 0.0, 0.0], "bamboo": ["", "c9a45c", 0.8, 0.0, 0.0, 0.0], "gate": ["", "e2541f", 0.7, 0.0, 0.0, 0.0],
		"banner": ["banner", "ffffff", 0.9, 0.0, 0.0, 0.0],
		"grey": ["", "8b8f99", 0.9, 0.0, 0.0, 0.0], "grey_light": ["", "a9adb8", 0.9, 0.0, 0.0, 0.0], "grey_dark": ["", "646873", 0.9, 0.0, 0.0, 0.0], "yellow": ["", "f2b51d", 0.7, 0.0, 0.0, 0.0]}
	var base := n.trim_suffix("_tree") # granarnas egna kopior, de som byts mot impostorn på avstånd
	var d: Array = s.get(base, ["", "ff00ff", 1.0, 0.0, 0.0, 0.0])
	var m := ShaderMaterial.new()
	m.resource_name = n
	m.shader = load("res://shaders/prop_toon.gdshader" if _toon else "res://shaders/prop.gdshader")
	if d[0] != "":
		m.set_shader_parameter("tex", load(TEX + d[0] + ".png"))
		if base != "banner":
			m.set_shader_parameter("relief", 1.0)
	m.set_shader_parameter("tint", Color(d[1]))
	m.set_shader_parameter("rough", d[2]); m.set_shader_parameter("metal", d[3])
	m.set_shader_parameter("frost", d[4]); m.set_shader_parameter("variation", d[5])
	if n == "window":
		m.set_shader_parameter("glow", 1.6)
	if n == "yellow": # räcken ska synas även i skugga
		m.set_shader_parameter("glow", 0.45)
	if base in ["needle", "snowcap"]:
		m.set_shader_parameter("strands", 1.0 if base == "needle" else 0.16)
	if base in ["needle", "snowcap", "bark"]:
		m.set_shader_parameter("sway", 1.0)
	if n.ends_with("_tree"):
		m.set_shader_parameter("tree_fade", tree_range)
	# tecknat läge: ytråheten är ett märke som säger åt tuschen att dra en fet linje, se prop_toon.gdshader
	m.set_shader_parameter("bold", base not in ["needle", "bark", "bamboo", "gate"])
	_mats[n] = m
	return m


static func set_toon(on: bool) -> void:
	_toon = on
	for n: String in _mats:
		if n == "impostor":
			_mats[n].shader = load("res://shaders/impostor_toon.gdshader" if on else "res://shaders/impostor.gdshader")
			continue
		if n == "snowcap_tree": _mats[n].shader = SnowLoad.tree_shader(on); continue
		if n.begins_with("town") or n in ["snowfall", "water", "cave_top", "cave", "rocksnow"]:
			_mats[n].set_shader_parameter("toon", 1.0 if on else 0.0)
			continue
		_mats[n].shader = load("res://shaders/prop_toon.gdshader" if on else "res://shaders/prop.gdshader")


static func free_shared() -> void:
	_mats = {}
	_impostor_mesh = null


# ---------------------------------------------------------------- skogen

static var _impostor_mesh: ArrayMesh
## Granarnas modeller får egna material, så att bara de tonas bort på avstånd (snön på hyddor och containrar gör det inte)
const TREE_MATS := ["needle", "bark", "snowcap"]
static var _toon := false ## Senaste läget från set_toon, för impostorer som skapas efteråt

## Rutan i impostorbilden för en gransort: Vector3(bredd, höjd, botten) i modellens mått. Delas med tools/make_impostors.gd.
static func impostor_box(m: Mesh) -> Vector3:
	var a := m.get_aabb(); var h := a.size.y * 1.04
	return Vector3(h * float(IMPOSTOR_CELL.x) / IMPOSTOR_CELL.y, h, a.position.y - a.size.y * 0.02)


static func _impostor() -> ArrayMesh:
	if _impostor_mesh: return _impostor_mesh
	var m := ShaderMaterial.new()
	m.set_shader_parameter("albedo_tex", load(TEX + "tree_impostor.png"))
	m.set_shader_parameter("normal_tex", load(TEX + "tree_impostor_n.png"))
	m.set_shader_parameter("kinds", float(TREE_KINDS.size())); m.set_shader_parameter("levels", float(SnowLoad.LEVELS))
	m.shader = load("res://shaders/impostor_toon.gdshader" if _toon else "res://shaders/impostor.gdshader")
	_mats["impostor"] = m
	var arr := []; arr.resize(Mesh.ARRAY_MAX) # bara uv betyder något, shadern bygger rutan
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 1, 0), Vector3(1, 1, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	_impostor_mesh = ArrayMesh.new()
	_impostor_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_impostor_mesh.surface_set_material(0, m)
	_impostor_mesh.custom_aabb = AABB(Vector3(-4.5, -1.0, -4.5), Vector3(9.0, 16.0, 9.0)) # största granen, så att rutan inte gallras bort för tidigt
	return _impostor_mesh


## Planterar granar. trees = [[sort, Transform3D], ...]. Varje ruta får riktiga granar nära och en impostor per gran
## längre bort; Godot tonar mellan dem per ruta (visibility range).
func plant(trees: Array) -> void:
	SnowLoad.trees(meshes); SnowLoad.deal(trees, course.id)
	for k: String in TREE_KINDS:
		var mesh: Mesh = meshes[k]
		for i in mesh.get_surface_count():
			var n := mesh.surface_get_material(i).resource_name.trim_suffix("_tree")
			if n in TREE_MATS: mesh.surface_set_material(i, material(n + "_tree"))
	add_child(TreeEye.new())
	var near := {}; var far := {}; var load_ := {}
	for t: Array in trees:
		var p: Vector3 = (t[1] as Transform3D).origin
		var c := Vector2i(int(floor(p.x / TREE_CELL)), int(floor(p.z / TREE_CELL)))
		var key := "%s|%d|%d" % [t[0], c.x, c.y]
		if not near.has(key): near[key] = []; load_[key] = []
		near[key].append(t[1]); load_[key].append(t[2])
		if not far.has(c): far[c] = []
		far[c].append(t)
	for key: String in near:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
		mm.mesh = meshes[key.get_slice("|", 0)]; mm.instance_count = near[key].size()
		for i in near[key].size(): mm.set_instance_transform(i, near[key][i]); mm.set_instance_custom_data(i, Color(load_[key][i], 0, 0, 0))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
		mi.add_to_group("tree_near"); mi.set_meta("trees", near[key]); mi.set_meta("snow", load_[key]) # filmaren håller kameran borta från dem
		add_child(mi)
	var boxes := {}
	for k: String in TREE_KINDS: boxes[k] = impostor_box(meshes[k])
	for c: Vector2i in far:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
		mm.mesh = _impostor(); mm.instance_count = far[c].size()
		for i in far[c].size():
			var k: String = far[c][i][0]; var b: Vector3 = boxes[k]
			mm.set_instance_transform(i, far[c][i][1])
			mm.set_instance_custom_data(i, Color(TREE_KINDS.find(k) + TREE_KINDS.size() * int(far[c][i][2]), b.x, b.y, b.z))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
		mi.add_to_group("tree_far"); mi.set_meta("trees", far[c])
		add_child(mi)
	_tree_ranges(get_children())


## Hur långt bort granarna byts mot bilder, i meter
static func set_tree_range(tree: SceneTree, r: float) -> void:
	tree_range = r
	if tree: _tree_ranges(tree.get_nodes_in_group("tree_near") + tree.get_nodes_in_group("tree_far"))


## Övergången görs per gran i shadern (tree_fade), med samma prickmönster åt båda hållen. Rutorna slås bara av och på
## med marginal, eftersom Godot mäter till rutans mitt.
static func _tree_ranges(list: Array) -> void:
	for n: String in TREE_MATS:
		if _mats.has(n + "_tree"): _mats[n + "_tree"].set_shader_parameter("tree_fade", tree_range)
	if _mats.has("impostor"): _mats["impostor"].set_shader_parameter("tree_fade", tree_range)
	var slack := TREE_CELL * 0.75 + 4.0 # halva diagonalen plus lite
	for n: Node in list:
		if not n is GeometryInstance3D: continue
		var g := n as GeometryInstance3D
		g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if g.is_in_group("tree_near"):
			g.visibility_range_end = tree_range + TREE_FADE + slack; g.visibility_range_end_margin = 2.0
			g.lod_bias = clampf((tree_range - 20.0) / 80.0, 0.3, 1.0) # Low: snökuddarna blir glesare från ungefär 35 meter
		elif g.is_in_group("tree_far"):
			g.visibility_range_begin = maxf(tree_range - slack, 0.0); g.visibility_range_begin_margin = 2.0


## Talar om för granarnas shaders var den riktiga kameran är, så att skuggorna tonas likadant
class TreeEye extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 100 # efter kameran

	func _process(_dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam: RenderingServer.global_shader_parameter_set("tree_eye", cam.global_position)


static func dress(m: Mesh) -> void:
	for i in m.get_surface_count():
		m.surface_set_material(i, material(m.surface_get_material(i).resource_name))


func build(c: Course) -> void:
	course = c; field = c.field
	rng.seed = 42
	var root: Node3D = (load("res://assets/models/props.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		if mi.name != "sign_face":
			dress(mi.mesh)
		meshes[str(mi.name)] = mi.mesh
	root.free()
	_rails()
	_lips()
	_ink_lines()
	_forest()
	_lift()
	_spots()
	_signs()
	MegaLook.new().build(self)


func _rails() -> void:
	var root: Node3D = (load("res://assets/models/hill_rails.glb") as PackedScene).instantiate()
	var i := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		dress(mi.mesh)
		var r: GrindRail = course.rail_by_id[str(mi.name).trim_prefix("rail_")]
		var n := MeshInstance3D.new()
		n.mesh = mi.mesh
		r.add_child(n)
		n.global_position = r.points[0]
		if r.kind == GrindRail.Kind.BOX: # klistermärken och tags på sidorna
			for side: float in [-1.0, 1.0]:
				var a := r.at(r.length * rng.randf_range(0.25, 0.4)); var b := r.at(r.length * rng.randf_range(0.62, 0.8))
				_decal("graf_%d" % (i % 7), a + Vector3(side * 0.3, -0.22, 0), Vector3(side, 0, 0), 1.3, 0.42)
				_decal("sticker_%d" % ((i + 2) % 6), b + Vector3(side * 0.3, -0.2, 0), Vector3(side, 0, 0), 0.6, 0.3)
				i += 1
	root.free()


## Decal som projiceras in mot en yta med utåtriktad normal n
func _decal(tex: String, p: Vector3, n: Vector3, w: float, h: float) -> void:
	var d := Decal.new()
	d.texture_albedo = load(TEX + tex + ".png")
	d.size = Vector3(w, 0.35, h)
	add_child(d)
	var right := Vector3.UP.cross(n).normalized()
	d.global_transform = Transform3D(Basis(right, n, right.cross(n)), p)
	d.normal_fade = 0.4
	d.distance_fade_enabled = true
	d.distance_fade_begin = 70.0


func put(n: String, x: float, s: float, yaw := 0.0, scl := 1.0, sink := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = meshes[n]
	add_child(mi)
	mi.global_position = Vector3(x, field.height(x, -s) - sink, -s)
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * scl
	return mi


func solid(p: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 2; b.collision_mask = 0
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = size
	c.shape = sh
	b.add_child(c)
	add_child(b)
	b.global_position = p + Vector3.UP * size.y * 0.5
	b.rotation.y = yaw


## Målar en ruta på snön, lagd tätt mot ytan
func _paint(st: SurfaceTool, x0: float, x1: float, s0: float, s1: float) -> void:
	var nx := maxi(1, int((x1 - x0) * 3.0)); var ns := maxi(1, int((s1 - s0) * 5.0))
	for i in nx:
		for j in ns:
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var x := lerpf(x0, x1, c.x / nx); var z := -lerpf(s0, s1, c.y / ns)
				q.append(Vector3(x, field.height(x, z) + 0.05, z))
			for v: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.add_vertex(q[v])


## Blå färg på läppen och knölen så att hoppen går att läsa mot vit snö
func _lips() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in field.kickers:
		if k.ride_on:
			continue
		var kx := k.x
		_paint(st, kx - k.width, kx + k.width, k.lip - 0.75, k.lip - 0.04)
		if k.deck_h > 0.0: _paint(st, kx - k.land_width + 0.3, kx + k.land_width - 0.3, k.lip + k.deck - 0.4, k.lip + k.deck + 0.1)
		for side: float in [-1.0, 1.0]: # streckade kanter uppför rampen
			var d := k.ramp * 0.25
			while d < k.ramp - 1.2:
				var e := kx + side * (k.width - 0.12)
				_paint(st, e - 0.12, e + 0.12, k.s0 + d, k.s0 + d + 0.9)
				d += 1.8
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.0, 0.24, 0.80, 0.92)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	if Atmosphere.night: # blått syns inte mot nattsnö
		m.albedo_color = Color("ffb21a"); m.emission_enabled = true; m.emission = Color("ff9a10"); m.emission_energy_multiplier = 0.55
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Hoppens kanter som kurvor: rampens krön, läppen, stupet, foten och landningens sidor
func _ink_lines() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in field.kickers:
		var top := k.width + k.side * 0.18; var foot := k.width + k.side * 0.93
		var lift := func(x: float, s: float) -> Vector3: # snön är ett nät med halvmetersrutor, så linjen får inte hamna under det
			var x0 := floorf(x * 2.0) * 0.5
			var net := lerpf(field.height(x0, -s), field.height(x0 + 0.5, -s), (x - x0) * 2.0)
			return Vector3(x, maxf(field.height(x, -s), net) + 0.02, -s)
		for side: float in [-1.0, 1.0]:
			var a: Array[Vector3] = []; var b: Array[Vector3] = []; var c: Array[Vector3] = []; var d: Array[Vector3] = []
			for i in 25:
				var t := i / 24.0
				a.append(lift.call(k.x + side * top, lerpf(k.s0 + k.ramp * 0.12, k.lip - 0.01, t)))
				b.append(lift.call(k.x + side * foot, lerpf(k.s0 + k.ramp * 0.30, k.lip - 0.01, t)))
				var u := k.x + side * lerpf(top, foot + 0.1, t)
				var up: Vector3 = lift.call(u, k.lip - 0.01); var down: Vector3 = lift.call(u, k.lip + 0.01)
				c.append(up if up.y > down.y else down) # vecket där rampens sida möter landningen
			_curve(st, a, 0.0, 1.0); _curve(st, b, 0.0, 0.7); _curve(st, c, 1.0, 0.7)
			if k.ride_on or k.deck_h == 0.0:
				continue
			for i in 37:
				var s := lerpf(k.lip + 0.05, k.end - k.land * 0.25, i / 36.0)
				d.append(lift.call(k.x + side * (lerpf(k.width, k.land_width, smoothstep(0.0, k.deck + 2.0, s - k.lip)) + 0.35), s))
			_curve(st, d, 0.8, 0.0)
		var lip: Array[Vector3] = []; var low: Array[Vector3] = []
		for i in 25:
			var x := k.x + lerpf(-top, top, i / 24.0)
			lip.append(lift.call(x, k.lip - 0.01)); low.append(lift.call(x, k.lip + 0.06))
		_curve(st, lip, 1.15, 1.15); _curve(st, low, 0.7, 0.7)
	ink = MeshInstance3D.new()
	ink.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ink_line.gdshader")
	ink.material_override = m
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ink)


## Ett band längs punkterna. w0 och w1 är tjockleken i ändarna, 0 = spetsig. Se ink_line.gdshader.
func _curve(st: SurfaceTool, p: Array[Vector3], w0: float, w1: float) -> void:
	var run := 0.0
	for i in p.size() - 1:
		var l := p[i].distance_to(p[i + 1])
		for q: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i, -1.0], [i + 1, 1.0], [i + 1, -1.0]]:
			var j: int = q[0]
			var t := float(j) / (p.size() - 1)
			var w := lerpf(w0, w1, t)
			if w0 == 0.0: w = w1 * smoothstep(0.0, 0.35, t)
			elif w1 == 0.0: w = w0 * (1.0 - smoothstep(0.5, 1.0, t))
			st.set_normal((p[mini(j + 1, p.size() - 1)] - p[maxi(j - 1, 0)]).normalized())
			st.set_uv(Vector2(q[1], w)); st.set_uv2(Vector2(run + (l if j > i else 0.0), 0))
			st.add_vertex(p[j])
		run += l


func _forest() -> void:
	var trees := []
	var body := StaticBody3D.new()
	body.collision_layer = 2; body.collision_mask = 0
	add_child(body)
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.32; cyl.height = 6.0
	for i in int(3.0 * (field.length + 105.0)):
		var s := rng.randf_range(-45.0, field.length + 60.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var u := field.half(s) + 5.5 + pow(rng.randf(), 1.25) * 68.0
		if side > 0.0 and absf(u - 31.0) < 4.5: # liftgata
			continue
		var x := field.center(s) + side * u
		if absf(x) > 97.0:
			continue
		if sin(s * 0.045 + side * 2.0) + sin(s * 0.017) > 1.25 and u < 38.0: # gläntor
			continue
		if MegaLook.keeps(course, x, s):
			continue
		var kind: String = "tree_a" if rng.randf() < 0.5 else ("tree_b" if rng.randf() < 0.6 else "tree_c")
		var sc := rng.randf_range(0.72, 1.25)
		var p := Vector3(x, field.height(x, -s) - 0.1, -s)
		trees.append([kind, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.15), sc)), p)])
		if u < field.half(s) + 34.0:
			var cs := CollisionShape3D.new()
			cs.shape = cyl
			body.add_child(cs)
			cs.position = p + Vector3.UP * 2.5
	plant(trees)
	for i in int(course.finish_s / 27.0):
		var s := rng.randf_range(20.0, course.finish_s - 6.0)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var u := field.half(s) + rng.randf_range(3.5, 13.0)
		var r := put("rock_%d" % (i % 2), field.center(s) + side * u, s, rng.randf() * TAU, rng.randf_range(0.6, 1.5), 0.2)
		solid(r.position - Vector3.UP * 0.3, Vector3(1.6, 1.0, 1.5) * r.scale.x, r.rotation.y)
		snow_.model(meshes["rock_snow_%d" % (i % 2)], r.transform); snow_.drift(field, r.position, Vector3(1.22, 0.9, 1.0) * r.scale.x, r.basis.orthonormalized())
	snow_.commit(self)
	var gm := MultiMesh.new() # pistkäppar längs kanterna
	gm.transform_format = MultiMesh.TRANSFORM_3D
	gm.mesh = meshes["gate_pole"]
	var list: Array[Transform3D] = []
	var gs := 24.0
	while gs < course.finish_s - 6.0:
		for side: float in [-1.0, 1.0]:
			var x := field.center(gs) + side * (field.half(gs) + 0.6)
			list.append(Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1)), Vector3(x, field.height(x, -gs), -gs)))
		gs += 16.0
	gm.instance_count = list.size()
	for i in list.size():
		gm.set_instance_transform(i, list[i])
	var gmi := MultiMeshInstance3D.new()
	gmi.multimesh = gm
	add_child(gmi)


func _lift() -> void:
	var tops: Array[Vector3] = []
	for i in int((field.length + 104.0) / 74.0):
		var s := -30.0 + i * 74.0
		var p := put("lift_pole", 31.0, s)
		solid(p.position, Vector3(0.7, 9, 0.7))
		tops.append(p.position + Vector3.UP * 10.55)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-2.4, 2.4]:
		for i in tops.size() - 1:
			var prev := Vector3.ZERO
			for k in 13:
				var t := k / 12.0
				var q := tops[i].lerp(tops[i + 1], t) + Vector3(side, -1.7 * 4.0 * t * (1.0 - t), 0)
				if k > 0:
					for off: Vector3 in [Vector3(0.03, 0, 0), Vector3(0, 0.03, 0)]:
						for v: Vector3 in [prev - off, prev + off, q + off, prev - off, q + off, q - off]:
							st.set_color(Color.WHITE)
							st.set_normal(Vector3.UP)
							st.add_vertex(v)
				if k % 4 == 2 and i > 0:
					var ch := MeshInstance3D.new()
					ch.mesh = meshes["lift_chair"]
					add_child(ch)
					ch.global_position = q
					ch.rotation.y = 0.0 if side > 0.0 else PI
				prev = q
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("26262a"); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)


func _tinted(mi: MeshInstance3D, col: String) -> void:
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m == material("container") or m == material("container_frame"):
			var d := m.duplicate() as ShaderMaterial
			d.set_shader_parameter("tint", Color(col).darkened(0.2 if m == material("container_frame") else 0.0))
			mi.set_surface_override_material(i, d)


func _container(x: float, s: float, yaw: float, col: String, tags: Array) -> void:
	var c := put("container", x, s, yaw, 1.0, 0.25)
	_tinted(c, col)
	solid(c.position, Vector3(2.5, 2.7, 6.1), yaw)
	var b := Basis(Vector3.UP, yaw)
	for i in tags.size():
		var side := -1.0 if tags[i][1] < 0 else 1.0
		var along: float = tags[i][2]
		_decal(tags[i][0], c.position + b * Vector3(side * 1.2, 1.3 + rng.randf_range(-0.15, 0.2), along), b * Vector3(side, 0, 0), tags[i][3], tags[i][3] * 0.5)


func _spots() -> void:
	for a: Array in [[course.start_s + 9.0, 0.0], [course.finish_s, 0.0]]:
		var x := field.center(a[0])
		put("arch", x, a[0]); put("banner", x, a[0])
		for side: float in [-5.2, 5.2]:
			solid(Vector3(x + side, field.height(x + side, -a[0]), -a[0]), Vector3(0.4, 5, 0.7))
	var hut := put("hut", -15.0, 3.0, 0.5, 1.0, 0.2)
	solid(hut.position, Vector3(4.3, 4, 3.3), 0.5)
	_decal("graf_2", hut.position + Basis(Vector3.UP, 0.5) * Vector3(2.12, 1.5, 0), Basis(Vector3.UP, 0.5) * Vector3.RIGHT, 2.4, 1.2)
	# containrar vid spotsen: x, s, vinkel, färg, [tag, sida, längs, bredd]
	_container(-18.5, 236, 0.12, "2f6f73", [["graf_1", 1, 0.6, 3.6], ["sticker_3", 1, -2.1, 0.9]])
	_container(17.5, 282, -0.08, "a8442c", [["graf_0", -1, -0.4, 4.0], ["graf_6", -1, 2.2, 1.1]])
	_container(17.8, 330, 0.2, "c99a35", [["graf_5", -1, 0.0, 3.8]])
	_container(-20.4, 458, -0.1, "5b5f66", [["graf_3", 1, 0.3, 4.2]])
	_container(20.4, 530, 0.05, "2f6f73", [["graf_4", -1, 0.4, 4.2], ["sticker_0", -1, -2.2, 1.0]])
	_container(-17.5, 562, 0.1, "a8442c", [["graf_5", 1, -0.5, 3.6], ["graf_6", 1, 2.1, 1.3]])
	_container(-17.9, 570.5, -0.12, "3b4a6b", [["graf_0", 1, 0.2, 4.0]])
	_container(17.4, 588, -0.15, "8b2f45", [["graf_1", -1, 0.0, 4.0]])
	_container(18.6, 882, 0.1, "2f6f73", [["graf_3", -1, 0.0, 4.0]])
	_container(-19.4, 860, -0.1, "c99a35", [["graf_2", 1, 0.0, 3.6]])
	for a: Array in [["speaker", 18.8, 521, 1.3], ["speaker", 19.1, 522.6, 1.7], ["speaker", -14.6, 552, -1.5], ["pallets", 14.6, 288, 0.3], ["pallets", -15.2, 243, 0.9],
			["pallets", -19.8, 466, 0.2], ["barrel", -15.6, 245.5, 0.0], ["barrel", -14.9, 246.3, 0.0], ["barrel", 15.0, 338, 0.0], ["barrel", 14.4, 516, 0.0], ["barrel", 15.2, 516.6, 0.0],
			["tires", 14.7, 327, 0.0], ["tires", -14.4, 565, 0.0], ["tires", -11.5, 8.0, 0.0], ["barrel", -10.6, 6.0, 0.0], ["pallets", 11.0, 4.0, 0.4]]:
		var m := put(a[0], a[1], a[2], a[3])
		var ab := m.mesh.get_aabb().size
		solid(m.position, Vector3(ab.x, ab.y, ab.z) * 0.9, a[3])


func _signs() -> void:
	for c in Challenges.LIST:
		var x: float = c.x + field.center(c.s)
		var yaw := clampf(-c.x * 0.03, -0.4, 0.4)
		var s := put("sign", x, c.s, yaw)
		var f := MeshInstance3D.new()
		f.mesh = meshes["sign_face"]
		var m := (material("banner") as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("tex", load(TEX + "sign_%s.png" % c.id))
		f.material_override = m
		s.add_child(f)
		solid(s.position, Vector3(1.4, 2.0, 0.25), yaw)
