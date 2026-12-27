class_name BackItem
extends BoneAttachment3D
## En sak på ryggen: ryggsäck, högtalare, plastkasse, flakmacka, ett flak folköl eller en solstol. Sitter på bröstkorgen utanför
## plagg och huva. Remmarna är ett eget nät som läggs utanpå det plagg som syns ytterst och följer med samma ben.
## Allt rör sig med enkla fjädrar, inga fysikkroppar, och åkningen märker ingenting.

const MODEL := "res://assets/models/back.glb"
const TEX := "res://assets/textures/back/%s.png"
## at: höjd för sakens origo i vila. pin: höjden den gungar kring. lo, hi: höjden där den vilar mot ryggen. box: mitt och halva mått
## i sakens rum. top, low: var remmen går in i saken (höjd, sida). wide, thick: remmen. loose: hänger fritt som en kasse. chest: bröstremmens höjd. hem: hur mycket fållen ger efter, mindre för platta saker. edge: hur djupt en armbåge får ligga an mot ytterkanten.
const KINDS := {
	"pack": {"at": 1.120, "pin": 1.33, "lo": 1.20, "hi": 1.34, "box": [Vector3(-0.092, 0.0, 0.0), Vector3(0.100, 0.215, 0.155)], "top": Vector2(1.295, 0.080), "low": Vector2(0.955, 0.120), "wide": 0.056, "thick": 0.012, "rough": 0.76},
	"slim": {"at": 1.115, "pin": 1.33, "lo": 1.20, "hi": 1.34, "box": [Vector3(-0.056, 0.0, 0.0), Vector3(0.062, 0.230, 0.132)], "top": Vector2(1.300, 0.075), "low": Vector2(0.945, 0.105), "wide": 0.050, "thick": 0.010, "rough": 0.60, "chest": 1.265},
	"speaker": {"at": 1.045, "pin": 1.40, "lo": 1.36, "hi": 1.60, "box": [Vector3(-0.115, 0.0, 0.0), Vector3(0.125, 0.30, 0.19)], "top": Vector2(1.265, 0.095), "low": Vector2(1.05, 0.10), "wide": 0.050, "thick": 0.007, "rough": 0.55},
	"bag": {"at": 0.905, "pin": 1.35, "lo": 0.93, "hi": 1.37, "box": [Vector3(-0.055, 0.20, 0.0), Vector3(0.060, 0.17, 0.18)], "top": Vector2(1.35, 0.128), "low": Vector2(1.325, 0.135), "wide": 0.030, "thick": 0.010, "rough": 0.42, "loose": true, "flap": 0.0085, "thin": 0.55, "lift": 0.10},
	"flak": {"hem": 0.5, "edge": 0.035, "at": 1.075, "pin": 1.40, "lo": 1.36, "hi": 1.60, "roll": -7.0, "box": [Vector3(-0.060, 0.0, 0.0), Vector3(0.055, 0.45, 0.19)], "top": Vector2(1.265, 0.085), "low": Vector2(1.10, 0.09), "wide": 0.040, "thick": 0.006, "rough": 0.62, "flap": 0.006, "lift": 0.22},
	"crate": {"edge": 0.035, "at": 1.185, "pin": 1.40, "lo": 1.05, "hi": 1.34, "box": [Vector3(-0.075, 0.0, 0.0), Vector3(0.075, 0.13, 0.20)], "top": Vector2(1.30, 0.10), "low": Vector2(1.09, 0.10), "wide": 0.042, "thick": 0.006, "rough": 0.45, "lift": 0.12},
	"chair": {"hem": 0.5, "at": 1.045, "pin": 1.40, "lo": 1.36, "hi": 1.60, "roll": 9.0, "box": [Vector3(-0.055, 0.0, 0.0), Vector3(0.045, 0.47, 0.20)], "top": Vector2(1.265, 0.08), "low": Vector2(1.10, 0.09), "wide": 0.040, "thick": 0.006, "rough": 0.64, "flap": 0.005},
}
## Kroppen som klot: ben, punkt (längs benet i par, annars i vila), radie, sort (0 = arm, 1 = huvud, 2 = nedifrån), par
const BODY := [["uarm", Vector3(0, 0.15, 0), 0.055, 0, true], ["farm", Vector3.ZERO, 0.055, 0, true], ["farm", Vector3(0, 0.13, 0), 0.05, 0, true], ["hand", Vector3.ZERO, 0.045, 0, true], ["hand", Vector3(0, 0.09, 0), 0.045, 0, true],
	["head", Vector3(-0.02, 1.67, 0), 0.115, 1, false], ["head", Vector3(-0.03, 1.60, 0), 0.09, 1, false], ["hips", Vector3(-0.045, 0.90, 0.075), 0.09, 2, false], ["hips", Vector3(-0.045, 0.90, -0.075), 0.09, 2, false],
	["shin", Vector3.ZERO, 0.075, 2, true], ["foot", Vector3.ZERO, 0.07, 2, true]]
const N := 44 ## punkter längs en rem
const G := 9.8
const BELT := 1.12 ## strax ovanför badrockens skärp
const OVER := 0.010 ## så mycket närmare kameran än plagget saken ritas, för veck och fladder

static var _mesh := {} ## sak -> nät
static var _tri := {} ## plagg -> [TriangleMesh, punkter, ben, vikter, ben per punkt]
static var _hoods := {} ## nät -> vilka hörn som är huvan
static var _straps := {} ## "sak|plagg" -> [nät, avstånd bakom ryggen]

## För boomboxen: konerna lyssnar på den här bussen, eller styrs rakt av när drive är 0 till 1 (-1 = lyssna).
## Hämta saken med BackItem.on(vis); ljudet kan sitta på dess nod item.
var bus := &"Music"
var drive := -1.0
var kind := "" ## "speaker" = högtalaren
var vis: RiderVisual
var item: MeshInstance3D
var strap: MeshInstance3D
var _mat: ShaderMaterial
var _strap_mat: ShaderMaterial
var _k := {}
var _rest := Transform3D.IDENTITY ## bröstkorgen i vila
var _depth := 0.2
var _was := Vector3.INF
var _vel := Vector3.ZERO
var _acc := Vector3.ZERO
var _out := 0.0 ## vinkel ut från ryggen
var _out_v := 0.0
var _side := 0.0 ## hänger åt sidan
var _side_v := 0.0
var _hop := 0.0 ## upp och ner
var _hop_v := 0.0
var _seat := Vector2.ZERO ## x = hur långt bak saken vilar vid fästet, y = lutningen (nertill ut)
var _goal := Vector2.ZERO
var _lag := Vector2.ZERO ## upptill, nertill
var _touch := [] ## punkter på plaggets rygg: [rad, plats, ben, vikt, ben, vikt]
var _base := {} ## ben -> vila, inverterad
var _dodge := Vector3.ZERO ## x = ut från ryggen, z = åt sidan, y = vinkel ut: undan för armar, huvud och rumpa
var _arms: Array[int] = []
var _near := [] ## [ben, punkt i benets rum, radie, sort]: det som saken viker undan för
var _level := 0.0
var _ghost: Array[ShaderMaterial] = [] ## spökets remmar
var _peak := 0.05
var _slow := 0.0


static func free_shared() -> void:
	_mesh = {}; _tri = {}; _hoods = {}; _straps = {}


## Saken som åkaren bär, eller null
static func on(v: RiderVisual) -> BackItem:
	return v.skel.get_node_or_null("BackItem") as BackItem


## Sätter på, byter eller tar av. Anropas sist i apply_look, när plaggen är valda.
static func wear(v: RiderVisual, it: Dictionary) -> void:
	var old := v.skel.get_node_or_null("BackItem") as BackItem
	var what: String = it.get("mesh", "")
	if what == "":
		if old: v.skel.remove_child(old); old.strap.queue_free(); old.queue_free()
		return
	if old == null:
		old = BackItem.new(); old.name = "BackItem"; old.vis = v; v.skel.add_child(old)
	old._put(what, it)


func _put(what: String, it: Dictionary) -> void:
	if item == null:
		process_mode = PROCESS_MODE_ALWAYS # filmen spelas upp medan spelet är pausat
		bone_idx = vis.skel.find_bone("chest"); _rest = vis.skel.get_bone_global_rest(bone_idx)
		for n: String in ["uarm_L", "uarm_R", "farm_L", "farm_R", "hand_L", "hand_R", "twist_L", "twist_R"]: _arms.append(vis._b[n])
		for b: Array in BODY:
			for n: String in ([b[0] + "_L", b[0] + "_R"] if b[4] else [b[0]]):
				var g := vis.skel.get_bone_global_rest(vis._b[n]); var p: Vector3 = b[1]
				if b[4]: p = g * p # armar och ben: längs benet
				_near.append([vis._b[n], g.affine_inverse() * p, b[2], b[3]])
		item = MeshInstance3D.new(); add_child(item)
		strap = MeshInstance3D.new(); strap.name = "BackStrap"; vis.skel.add_child(strap); strap.skeleton = NodePath("..")
		strap.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
		_mat = ShaderMaterial.new(); _mat.shader = load("res://shaders/back.gdshader")
		_strap_mat = ShaderMaterial.new(); _strap_mat.shader = _mat.shader
		_strap_mat.set_shader_parameter("strap", true); _strap_mat.set_shader_parameter("lager", 0.030)
		item.material_override = _mat; strap.material_override = _strap_mat
		for m: MeshInstance3D in [item, strap]: m.layers = (vis.parts.face as MeshInstance3D).layers if vis.parts.has("face") else 1
	if what != kind:
		kind = what; _k = KINDS[what]; _was = Vector3.INF
		item.mesh = _model(what)
		_mat.set_shader_parameter("hang", (_k.pin as float) - (_k.at as float))
		for p: String in ["rough", "flap", "thin", "lift"]: _mat.set_shader_parameter(p, _k.get(p, 0.0))
	_mat.set_shader_parameter("tex", load(TEX % it.get("tex", what)))
	for p: Array in [["tint", "col", "ffffff"], ["front", "front", "1b1b1e"], ["accent", "accent", "ff8a1c"]]: _mat.set_shader_parameter(p[0], Color(it.get(p[1], p[2])))
	_strap_mat.set_shader_parameter("tint", Color(it.get("strap", "26262a"))); _strap_mat.set_shader_parameter("accent", Color(it.get("stripe", it.get("strap", "26262a"))))
	_strap_mat.set_shader_parameter("lager_under", 0.017 if _jacket() else RiderVisual.LAYER.get("under", 0.0) + 0.002)
	_strap_mat.set_shader_parameter("rough", 0.42 if _k.has("loose") else 0.85)
	var wear_: Array[MeshInstance3D] = _outer()
	var key := kind
	for m in wear_: key += "|" + m.name
	if not _straps.has(key): _straps[key] = _lay(wear_)
	strap.mesh = _straps[key][0]; _depth = _straps[key][1]; _touch = _straps[key][2]; _seat = Vector2.ZERO
	if wear_: strap.skin = _bones(wear_).skin
	# tyget ritas närmare kameran än det är (LAYER): saken måste med lika långt, annars syns tröjan rakt igenom den. Det som når över huvan ska vinna även mot den,
	# en väska ligger under huvan upptill men utanpå badrockens skärp nertill
	var most: float = RiderVisual.LAYER.get("jacket", 0.0)
	for m in wear_:
		for i in m.mesh.get_surface_count():
			var q := m.get_active_material(i) as ShaderMaterial; var l: Variant = q.get_shader_parameter("lager") if q else null
			if l != null and not (_part() == 0 and String(m.name).begins_with("hoodie")): most = maxf(most, l)
	_lag = Vector2(OVER + (most if _part() == 2 else RiderVisual.LAYER.get("jacket", 0.0)), OVER + most)
	_mat.set_shader_parameter("lager", _lag.x); _mat.set_shader_parameter("lager_low", _lag.y); _mat.set_shader_parameter("low_at", BELT - (_k.at as float))
	_pose()


## Spöket ritar allt i en färg: chain ger materialen för djup, tusch och yta
func ghost(chain: Callable) -> void:
	vis.mats["back_item"] = _mat; vis.mats["back_strap"] = _strap_mat
	item.material_override = (chain.call("back_item") as Array)[0]
	_ghost.assign(chain.call("back_strap")); strap.material_override = _ghost[0]
	for m in _ghost: m.set_shader_parameter("strap", true)
	for m: MeshInstance3D in [item, strap]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Så mycket närmare kameran ritas saken på den här höjden, som i back.gdshader
func lager(y: float) -> float:
	return lerpf(_lag.y, _lag.x, smoothstep(-0.05, 0.05, y - BELT + (_k.at as float)))


func _jacket() -> bool: # luvtröja under jackan: huvan ritas då närmare kameran än jackan
	for n: String in vis.parts:
		if n.begins_with("jacket") and (vis.parts[n] as MeshInstance3D).visible: return true
	return false


static func _model(what: String) -> Mesh:
	if _mesh.is_empty():
		var root: Node = (load(MODEL) as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false): _mesh[String(m.name)] = m.mesh
		root.free()
	return _mesh[what]


# ------------------------------------------------------------------ remmarna

## Synliga plagg som täcker överkroppen: tröja, jacka, badrock ... allt som går från midjan till axlarna
func _outer() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: String in vis.parts:
		var m: MeshInstance3D = vis.parts[n]
		if not m.visible or n in ["arms", "bust"]: continue
		var b := m.mesh.get_aabb()
		if b.position.y < 1.15 and b.end.y > 1.38: out.append(m)
	return out


## Plagget med flest ben: badrocken har egna för skörten. Remmarna får dess lista, och vikterna från de andra plaggen översätts
static func _bones(on: Array[MeshInstance3D]) -> MeshInstance3D:
	var best := on[0]
	for m in on:
		if m.skin.get_bind_count() > best.skin.get_bind_count(): best = m
	return best


## Har plagget något som ska ligga över remmarna: en huva, eller badrockens krage?
static func _covers(m: MeshInstance3D) -> bool:
	return String(m.name).begins_with("hoodie") or (String(m.name) == "jacket_robe" and (m.get_active_material(0) as ShaderMaterial).get_shader_parameter("under") != true)


## Luvtröjans huva är en egen lös del av nätet: vilka hörn hör dit? I strålarna är part 0 = plagget utan huva, 1 = bara huvan, 2 = det yttersta av båda
static func _hood(v: PackedVector3Array, idx: PackedInt32Array) -> PackedByteArray:
	# först nedifrån: bara det övre av nätet behöver redas ut, resten är plagg
	var up := PackedInt32Array(); up.resize(v.size()); var at := {}
	for i in v.size(): up[i] = at.get_or_add((v[i] * 5000.0).round(), i) if v[i].y > 1.29 and absf(v[i].z) < 0.22 else -1
	for i in range(0, idx.size(), 3):
		var a := idx[i]; var b := idx[i + 1]; var c := idx[i + 2]
		if up[a] < 0 or up[b] < 0 or up[c] < 0: continue
		while up[a] != a: up[a] = up[up[a]]; a = up[a]
		while up[b] != b: up[b] = up[up[b]]; b = up[b]
		while up[c] != c: up[c] = up[up[c]]; c = up[c]
		var low := mini(a, mini(b, c)); up[a] = low; up[b] = low; up[c] = low
	var size := {}
	for i in v.size():
		var a := i
		if up[i] < 0: continue
		while up[a] != a: a = up[a]
		up[i] = a; size[a] = (size[a] as AABB).expand(v[i]) if size.has(a) else AABB(v[i], Vector3.ZERO)
	var out := PackedByteArray(); out.resize(v.size())
	for i in v.size():
		if up[i] < 0: continue
		var b: AABB = size[up[i]]
		out[i] = 1 if b.position.y > 1.32 and b.end.y > 1.55 and b.size.z > 0.26 and b.position.x < -0.14 else 0
	return out


## Plaggets trianglar att skjuta strålar mot: [TriangleMesh, punkter, ben, vikter, ben per punkt, hörn, vilka hörn som är huva]
static func _tris(m: MeshInstance3D, part := 0) -> Array:
	var over := m.find_blend_shape_by_name("over") if part == 1 else -1; var on := over >= 0 and m.get_blend_shape_value(over) > 0.5 # huvan ovanpå jackan har en egen form
	var robe := String(m.name) == "jacket_robe"; var shut: bool = robe and (m.get_active_material(0) as ShaderMaterial).get_shader_parameter("under") == true # huvan ligger där kragen annars syns
	var key := [m.mesh, on, part, shut]
	if not _tri.has(key):
		var v := PackedVector3Array(); var bo := PackedInt32Array(); var we := PackedFloat32Array(); var idx := PackedInt32Array(); var per := 4; var hood := PackedByteArray()
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var at := v.size()
			if on:
				var form: PackedVector3Array = (m.mesh as ArrayMesh).surface_get_blend_shape_arrays(s)[over][Mesh.ARRAY_VERTEX]
				if (m.mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE:
					for i in p.size(): p[i] += form[i]
				else: p = form
			if robe: # kragen är en egen yta, och räknas som huva
				var c := PackedByteArray(); c.resize(p.size())
				if m.mesh.surface_get_material(s).resource_name == "krage": c.fill(2 if shut else 1)
				hood.append_array(c)
			per = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / p.size()
			v.append_array(p); bo.append_array(a[Mesh.ARRAY_BONES]); we.append_array(a[Mesh.ARRAY_WEIGHTS])
			if at == 0: idx.append_array(a[Mesh.ARRAY_INDEX])
			else:
				for i: int in a[Mesh.ARRAY_INDEX]: idx.append(at + i)
		if String(m.name).begins_with("hoodie"):
			if not _hoods.has(m.mesh): _hoods[m.mesh] = _hood(v, idx)
			hood = _hoods[m.mesh]
		var t: TriangleMesh
		if part == 0: t = m.mesh.generate_triangle_mesh()
		else: # bara huvan
			var face := PackedVector3Array(); var keep := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				if hood[idx[i]] == 1:
					for j in 3: keep.append(idx[i + j]); face.append(v[idx[i + j]])
			idx = keep; t = TriangleMesh.new(); t.create_from_faces(face)
		_tri[key] = [t, v, bo, we, per, idx, hood]
	return _tri[key]


## Första ytan utifrån: [punkt, normal, plagg, ben, vikter, samma ben i remmarnas lista] eller tom. Ärmar räknas inte, remmen går innanför dem.
func _hit(on: Array[MeshInstance3D], from: Vector3, dir: Vector3, part := 0) -> Array:
	if part == 2:
		var body := _hit(on, from, dir, 0); var hood := _hit(on, from, dir, 1)
		return hood if hood and (body.is_empty() or from.distance_to(hood[0]) < from.distance_to(body[0])) else body
	var best := []; var near := INF
	for m in on:
		if part == 1 and not _covers(m): continue
		var a := from; var hood: PackedByteArray = _tris(m, part)[6] if part == 0 else PackedByteArray()
		for tries in 12:
			var h: Dictionary = (_tris(m, part)[0] as TriangleMesh).intersect_ray(a, dir)
			if h.is_empty(): break
			if hood and hood[(_tris(m)[5] as PackedInt32Array)[h.face_index * 3]] != 0:
				a = (h.position as Vector3) + dir * 0.0005
				continue
			var w := _weights(m, h.position, h.face_index, part)
			if (m.skin.get_bind_bone(w[0][0]) if m.skin.get_bind_name(w[0][0]) == &"" else vis.skel.find_bone(m.skin.get_bind_name(w[0][0]))) in _arms:
				a = (h.position as Vector3) + dir * 0.004
				continue
			var d := from.distance_to(h.position)
			if d < near: near = d; best = [h.position, h.normal, m, w[0], w[1], _same(m.skin, _bones(on).skin, w[0])]
			break
	return best


## Samma ben, men numren i en annan lista. Saknas ett ben där (skörten) räcker höften.
static func _same(from: Skin, to: Skin, b: PackedInt32Array) -> PackedInt32Array:
	if from == to: return b
	var key := [from, to]
	if not _tri.has(key):
		var at := {}
		for i in to.get_bind_count(): at[to.get_bind_name(i)] = i
		var t := PackedInt32Array()
		for i in from.get_bind_count(): t.append(at.get(from.get_bind_name(i), at.get(&"hips", 0)))
		_tri[key] = t
	var out := PackedInt32Array(); var t: PackedInt32Array = _tri[key]
	for i in b: out.append(t[i])
	return out


## Lägger två remmar runt axlarna, och mäter hur långt bak saken måste sitta för att gå fri från rygg och huva
func _lay(on: Array[MeshInstance3D]) -> Array:
	var deep := 0.12; var all := _part()
	for y in 9:
		for z in 9:
			var h := _hit(on, Vector3(-0.6, lerpf(_k.lo, _k.hi, y / 8.0), lerpf(-0.16, 0.16, z / 8.0)), Vector3.RIGHT, all)
			if h: deep = maxf(deep, -(h[0] as Vector3).x)
	deep += 0.008
	if on.is_empty(): return [null, deep, []]
	var skin := _bones(on).skin; var chest := 0
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == &"chest" or (skin.get_bind_name(i) == &"" and skin.get_bind_bone(i) == bone_idx): chest = i
	var stiff := [PackedInt32Array([chest, 0, 0, 0]), PackedFloat32Array([1, 0, 0, 0])]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var loose := _k.has("loose"); var tuck := 0.0 if loose else 0.02
	# var strålarna siktar (origo) och varifrån de kommer (riktning), från baksidan över axeln, ner över bröstet och bak under armen
	var keys: Array = [[Vector3(0, 1.36, 0.130), Vector3(-0.62, 0.78, 0)], [Vector3(0, 1.36, 0.136), Vector3(0, 1, 0)], [Vector3(0, 1.34, 0.130), Vector3(0.7, 0.7, 0)], [Vector3(0, 1.30, 0.118), Vector3(1, 0.1, 0)],
		[Vector3(0, 1.25, 0.114), Vector3(1, 0, 0.05)], [Vector3(0, 1.20, 0.095), Vector3(0.9, 0, 0.42)], [Vector3(0, 1.165, 0.07), Vector3(0.45, 0, 0.88)], [Vector3(0, 1.135, 0.05), Vector3(0, 0, 1)], [Vector3(0, 1.11 if not loose else 1.18, 0.07), Vector3(-0.8, 0.05, 0.6)]]
	if loose: keys.append([Vector3(0, 1.27, 0.10), Vector3(-1, 0, 0.25)])
	var base := 0
	for sg: float in [-1.0, 1.0]:
		var mir := Vector3(1, 1, sg)
		var o: Array[Vector3] = []; var d: Array[Vector3] = []; var r := PackedFloat32Array(); var nn: Array[Vector3] = []; var hits := []
		for i in N:
			var f := i / (N - 1.0) * (keys.size() - 1); var a := mini(int(f), keys.size() - 2); f -= a
			o.append((keys[a][0] as Vector3).lerp(keys[a + 1][0], f) * mir); d.append(((keys[a][1] as Vector3).normalized().slerp((keys[a + 1][1] as Vector3).normalized(), f)) * mir)
			var h := _hit(on, o[i] + d[i] * 0.30, -d[i])
			hits.append(h); r.append((h[0] as Vector3).distance_to(o[i]) if h else 0.0)
			var n: Vector3 = h[1] if h else d[i]
			nn.append(n if n.dot(d[i]) > 0.0 else -n)
		for pass_ in 6: # stramas som ett band: ner i en svacka går den inte
			var q := r.duplicate()
			for i in range(1, N - 1): q[i] = maxf(r[i], (r[i - 1] + r[i + 1]) * 0.5) if hits[i] else (r[i - 1] + r[i + 1]) * 0.5
			r = q
		for pass_ in 5:
			var q := nn.duplicate()
			for i in range(1, N - 1): q[i] = (nn[i - 1] + nn[i] * 2.0 + nn[i + 1] + d[i] * 0.4).normalized()
			nn = q
		var p: Array[Vector3] = []; var up: Array[Vector3] = []; var w := []
		var hood: Array[MeshInstance3D] = []; hood.assign(on.filter(_covers))
		var roof := PackedFloat32Array(); roof.resize(N * 2) # avståndet in till huvan över remmens två kanter, 9 = ingen huva där
		for i in N:
			var along := (o[mini(i + 1, N - 1)] + d[mini(i + 1, N - 1)] * r[mini(i + 1, N - 1)] - o[maxi(i - 1, 0)] - d[maxi(i - 1, 0)] * r[maxi(i - 1, 0)]).normalized()
			var across := along.cross(nn[i]).normalized() * (_k.wide as float) * 0.5
			for e in 2:
				var from := o[i] + across * (e * 2.0 - 1.0); var h := _hit(hood, from + d[i] * 0.30, -d[i], 1)
				roof[i * 2 + e] = (h[0] as Vector3).distance_to(from) if h and (h[0] - from as Vector3).dot(d[i]) > r[i] - 0.03 else 9.0
		var last := -9 # sista punkten under huvan: allt från fästet dit räknas som under
		for i in N:
			if minf(roof[i * 2], roof[i * 2 + 1]) < 9.0: last = i
		var a0 := Vector3(-deep - tuck, _k.top.x, _k.top.y * sg); var a1 := Vector3(-deep - tuck, _k.low.x, _k.low.y * sg)
		for i in N: p.append(o[i] + d[i] * (r[i] + 0.007)); up.append(nn[i]); w.append([hits[i][5], hits[i][4]] if hits[i] else stiff)
		for i in 4: # fria biten fram till saken
			p.insert(i, a0.lerp(o[0] + d[0] * (r[0] + 0.007), i / 4.0)); up.insert(i, nn[0]); w.insert(i, stiff if i < 3 else w[i])
		for i in 4: p.append((o[N - 1] + d[N - 1] * (r[N - 1] + 0.007)).lerp(a1, (i + 1) / 4.0)); up.append(nn[N - 1]); w.append(stiff if i > 0 else w[-1])
		for i in p.size():
			var along := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
			var n := (up[i] - along * up[i].dot(along)).normalized(); var x := along.cross(n)
			var wide: float = _k.wide * 0.5; var th: float = _k.thick
			if loose: # plasten är hopskrynklad till en snodd som breddas mot kassen
				var e := minf(i, p.size() - 1 - i) / 9.0
				wide *= 1.0 + 0.9 * maxf(0.0, 1.0 - e) + 0.16 * sin(i * 1.9); th *= 1.0 - 0.4 * maxf(0.0, 1.0 - e)
			var body := i - 4; var under := 0.0; var low := 9.0 # under huvan: tunnare, och aldrig högre än strax under tyget
			if body >= 0 and body < N:
				var near := minf(roof[body * 2], roof[body * 2 + 1])
				if near < 9.0: low = near - 0.007 - r[body] - 0.007
			if body <= last + 1: under = 1.0
			under = maxf(under, smoothstep(4.0, 5.5, body / (N - 1.0) * 8.0)) # under armen: annars syns remmen genom ärmen
			for c: Vector3 in [Vector3(-1, 0, 0.0), Vector3(-0.72, 1, 0.14), Vector3(0.72, 1, 0.86), Vector3(1, 0, 1.0)]:
				st.set_normal((n + x * c.x * (1.2 if absf(c.x) == 1.0 else 0.35)).normalized()); st.set_uv(Vector2(c.z, i / 40.0)); st.set_color(Color(1.0 if c.y > 0.0 else 0.55, clampf(1.0 - minf(i, p.size() - 1 - i) / 4.0, 0.0, 1.0), under, 1.0 if body <= last + 1 else 0.0))
				st.set_bones(w[i][0]); st.set_weights(w[i][1]); st.add_vertex(p[i] + x * c.x * wide + n * minf(c.y * th, low))
		for i in p.size() - 1:
			for c in 3:
				for v: int in [0, 4, 1, 1, 4, 5]: st.add_index(base + i * 4 + c + v)
		base += p.size() * 4
	if _k.has("chest"): # bröstremmen: rakt över plagget mellan axelremmarna, med ett spänne i mitten
		var n := 14; var x := PackedFloat32Array(); var w := []
		for i in n + 1:
			var h := _hit(on, Vector3(0.6, _k.chest, lerpf(-0.105, 0.105, i / float(n))), Vector3.LEFT)
			x.append((h[0] as Vector3).x if h else 0.1); w.append([h[5], h[4]] if h else stiff)
		for pass_ in 8:
			var q := x.duplicate()
			for i in range(1, n): q[i] = maxf(x[i], (x[i - 1] + x[i + 1]) * 0.5)
			x = q
		for i in n + 1:
			var mid := absf(i - n * 0.5) <= 1.0; var hi := 0.017 if mid else 0.011
			for c: Vector3 in [Vector3(0, -1, 0), Vector3(1, -0.8, 0), Vector3(1, 0.8, 0), Vector3(0, 1, 0)]:
				st.set_normal(Vector3(1, c.y * 0.5, 0).normalized()); st.set_uv(Vector2(0.5 if mid else 0.0, 0)); st.set_color(Color(1.0 if c.x > 0.0 else 0.6, 0, 0, 0)); st.set_bones(w[i][0]); st.set_weights(w[i][1])
				st.add_vertex(Vector3(x[i] + 0.002 + c.x * (0.012 if mid else 0.006), (_k.chest as float) + c.y * hi, lerpf(-0.105, 0.105, i / float(n))))
		for i in n:
			for c in 3:
				for v: int in [0, 1, 4, 1, 5, 4]: st.add_index(base + i * 4 + c + v)
	return [st.commit(), deep, _feel(on)]


## Det som når högre än huvans underkant vilar utanpå den. Allt annat sitter mot plagget, med huvan över.
func _part() -> int:
	return 2 if (_k.at as float) + (_k.box[0] as Vector3).y + (_k.box[1] as Vector3).y > 1.42 else 0


## Punkterna på ryggen som saken kan vila mot, från dess underkant till överkant
func _feel(on: Array[MeshInstance3D]) -> Array:
	var out := []; var c: Vector3 = _k.box[0]; var e: Vector3 = _k.box[1]; var top: float = _k.at + c.y + e.y
	for row in 7:
		var y := lerpf(maxf((_k.at as float) + c.y - e.y, 0.88), minf(top, 1.52), row / 6.0)
		for z: float in [-0.09, 0.0, 0.09]:
			var h := _hit(on, Vector3(-0.6, y, z), Vector3.RIGHT, _part())
			if h.is_empty(): continue
			var skin := (h[2] as MeshInstance3D).skin; var b := []
			for i in 2: b.append(vis.skel.find_bone(skin.get_bind_name(h[3][i])) if skin.get_bind_name(h[3][i]) != &"" else skin.get_bind_bone(h[3][i]))
			var w: float = h[4][0] / maxf(h[4][0] + h[4][1], 0.001)
			var soft: float = 0.030 * smoothstep(1.04, 0.93, y) * _k.get("hem", 1.0) + (0.012 if y > 1.33 else 0.0) # fållen och huvan är mjuka och trycks in lite
			out.append([row, (h[0] as Vector3) + Vector3(soft, 0, 0), b[0], w, b[1], 1.0 - w])
	return out


## Benen och vikterna i det hörn av plagget som ligger närmast
static func _weights(m: MeshInstance3D, at: Vector3, face: int, part := 0) -> Array:
	var b := PackedInt32Array([0, 0, 0, 0]); var w := PackedFloat32Array([0, 0, 0, 0])
	var t := _tris(m, part); var v: PackedVector3Array = t[1]; var per: int = t[4]; var idx: PackedInt32Array = t[5]; var best := 0; var near := INF
	for i in 3:
		var j := idx[face * 3 + i]; var d := v[j].distance_squared_to(at)
		if d < near: near = d; best = j
	var order := range(per); var we: PackedFloat32Array = t[3]; var bo: PackedInt32Array = t[2]
	order.sort_custom(func(x: int, y: int) -> bool: return we[best * per + x] > we[best * per + y])
	var sum := 0.0
	for i in 4: b[i] = bo[best * per + order[i]]; w[i] = we[best * per + order[i]]; sum += w[i]
	for i in 4: w[i] /= maxf(sum, 0.0001)
	return [b, w]


# ------------------------------------------------------------------ rörelse

## Var saken vilar i den här posen: den läggs an mot ryggen på de två ställen som bär, oftast skulderbladen och höfterna.
## För varje lutning ligger den mot den punkt som sticker ut mest, och den lutning vinner där mitten kommer närmast.
func _rest_on() -> Vector2:
	if _touch.is_empty(): return Vector2(-_depth, 0.0)
	var to := (vis.skel.get_bone_global_pose(bone_idx) * _rest.affine_inverse()).affine_inverse(); var moved := {}
	var c: Vector3 = _k.box[0]; var e: Vector3 = _k.box[1]; var mid := (_k.at as float) + c.y; var low := mid - e.y - 0.03; var high := mid + e.y + 0.02
	var xs := PackedFloat32Array(); var ys := PackedFloat32Array(); var row := -1
	for t: Array in _touch:
		for b: int in [t[2], t[4]]:
			if not moved.has(b):
				if not _base.has(b): _base[b] = vis.skel.get_bone_global_rest(b).affine_inverse()
				moved[b] = to * vis.skel.get_bone_global_pose(b) * (_base[b] as Transform3D)
		var p: Vector3 = (moved[t[2]] as Transform3D) * (t[1] as Vector3) * (t[3] as float) + (moved[t[4]] as Transform3D) * (t[1] as Vector3) * (t[5] as float)
		if p.y < low or p.y > high or absf(p.z) > e.z + 0.03: continue
		if t[0] != row: row = t[0]; xs.append(p.x); ys.append(p.y - mid)
		elif p.x < xs[-1]: xs[-1] = p.x; ys[-1] = p.y - mid
	if xs.is_empty(): return Vector2(-_depth, 0.0)
	var a := -0.55; var b_ := 0.55; var at := 0.0
	for i in 9:
		var m := lerpf(a, b_, 0.382); var n := lerpf(a, b_, 0.618); var fm := 9.0; var fn := 9.0
		for j in xs.size(): fm = minf(fm, xs[j] - m * ys[j]); fn = minf(fn, xs[j] - n * ys[j])
		if fm > fn: b_ = n; at = fm
		else: a = m; at = fn
	var lean := (a + b_) * 0.5
	return Vector2(at - 0.006 + lean * ((_k.pin as float) - mid), atan(lean))


func _pose() -> void:
	if _seat == Vector2.ZERO: _seat = _rest_on()
	var pin := Vector3(-_depth, _k.pin, 0.0)
	var turn := Basis(Vector3.BACK, -_seat.y - _out - _dodge.y) * Basis(Vector3.RIGHT, deg_to_rad(_k.get("roll", 0.0)) + (0.0 if _k.has("loose") else _side))
	var at := Vector3(0, (_k.at as float) - (_k.pin as float), 0)
	var here := Transform3D(turn, Vector3(_seat.x - _dodge.x, (_k.pin as float) + _hop, _dodge.z) + turn * at)
	item.transform = _rest.affine_inverse() * here
	var body := vis.skel.get_bone_global_pose(bone_idx) * _rest.affine_inverse()
	var tug := body * here * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(_k.get("roll", 0.0))), pin + Basis(Vector3.RIGHT, deg_to_rad(_k.get("roll", 0.0))) * at).affine_inverse() * body.affine_inverse()
	_strap_mat.set_shader_parameter("tug", tug)
	for m in _ghost: m.set_shader_parameter("tug", tug)


func _process(dt: float) -> void:
	if not is_visible_in_tree() or dt <= 0.0 or kind == "": return
	var h := minf(dt, 0.033)
	var body := vis.skel.global_transform * vis.skel.get_bone_global_pose(bone_idx) * _rest.affine_inverse() # vilans rum, flyttat med bröstkorgen
	var at := body * Vector3(-_depth, 1.15, 0)
	if at == _was and get_tree().paused: # paus: allt står stilla, och fortsätter där det var. Musiken kan vara igång
		if kind == "speaker": _beat(dt, Boombox.loud(_loud(bus)))
		return
	if _was == Vector3.INF or at.distance_to(_was) > maxf(3.0, 90.0 * dt): _was = at; _vel = Vector3.ZERO; _acc = Vector3.ZERO; _out = 0.0; _out_v = 0.0; _side = 0.0; _side_v = 0.0; _seat = Vector2.ZERO
	var v := _vel.lerp((at - _was) / dt, 1.0 - exp(-20.0 * dt)); _was = at
	_acc = _acc.lerp(((v - _vel) / dt).limit_length(40.0), 1.0 - exp(-16.0 * dt)); _vel = v
	if _seat == Vector2.ZERO: _seat = _rest_on(); _goal = _seat
	elif (Engine.get_process_frames() + get_instance_id()) % 2 == 0: _goal = _rest_on() # varannan bild räcker, den glider ändå dit
	_seat = _seat.lerp(_goal, 1.0 - exp(-24.0 * dt))
	var loose := _k.has("loose")
	var pull := Vector3.DOWN * G - _acc * (0.55 if loose else 1.0)
	if loose: pull -= v * Vector3(1, 0.3, 1) * minf(v.length(), 30.0) * 0.022 # fartvinden tar tag i den, fallet mindre: annars står den rakt upp framför huvudet
	var f := body.basis.inverse() * pull
	if loose: # en pendel från axlarna, ryggen tar emot
		var want := clampf(atan2(-f.x, maxf(-f.y, 0.6)) - _seat.y, -0.4, 0.7)
		_out_v += (minf(f.length(), 26.0) / 0.30 * sin(want - _out) - 5.0 * _out_v) * h; _out += _out_v * h
		if _out < 0.0: _out = 0.0; _out_v = maxf(0.0, -_out_v * 0.25)
		_out = minf(_out, 0.75)
		_side_v += (70.0 * (clampf(f.z / 26.0, -0.38, 0.38) - _side) - 7.0 * _side_v) * h; _side += _side_v * h
		_hop = 0.0
	else: # hårt spänt: bara lite efterslap och ett litet studs i landningen
		var push := body.basis.inverse() * -_acc
		_out_v += (420.0 * (clampf(-push.x * 0.0016, -0.012, 0.055) - _out) - 15.0 * _out_v) * h; _out = clampf(_out + _out_v * h, -0.015, 0.075)
		_side_v += (360.0 * (clampf(push.z * 0.0014, -0.045, 0.045) - _side) - 13.0 * _side_v) * h; _side = clampf(_side + _side_v * h, -0.06, 0.06)
		_hop_v += (520.0 * (clampf(push.y * 0.0007, -0.014, 0.014) - _hop) - 16.0 * _hop_v) * h; _hop = clampf(_hop + _hop_v * h, -0.018, 0.018)
	_dodge = _dodge.lerp(_room(), 1.0 - exp(-18.0 * dt))
	_pose()
	if loose: _mat.set_shader_parameter("swing", _side)
	if _k.has("flap"): _mat.set_shader_parameter("wind", vis.force_wind if vis.rider == null else clampf(v.length() / 15.0, 0.08, 1.7))
	if kind == "speaker": _beat(dt, Boombox.loud(_loud(bus)))


## Undan för det som sticker in i saken: armar och huvud flyttar den, rumpa, knän och hälar fäller ut den nertill
func _room() -> Vector3:
	var o := Vector3.ZERO; var pushed := 0.0; var held := 0.0; var c: Vector3 = _k.box[0]; var e: Vector3 = _k.box[1]
	var to := (vis.skel.get_bone_global_pose(bone_idx) * _rest.affine_inverse()).affine_inverse(); var pin := Vector3(_seat.x, _k.pin, 0)
	var turn := Basis(Vector3.BACK, -_seat.y) * Basis(Vector3.RIGHT, deg_to_rad(_k.get("roll", 0.0))); var lift := (_k.at as float) - (_k.pin as float)
	for b: Array in _near:
		var p := turn.inverse() * (to * (vis.skel.get_bone_global_pose(b[0]) * (b[1] as Vector3)) - pin); var r: float = b[2]
		var q := p - Vector3(0, lift, 0) - c
		if absf(q.y) > e.y + r * 0.6 or absf(q.z) > e.z + r or q.x > e.x + r or q.x < -e.x - r: continue
		var out := e.x + r - q.x; var side := e.z + r - absf(q.z)
		match b[3]:
			0:
				if side < 0.035: continue # en arm som bara snuddar vid sidan flyttar ingenting
				if side < 0.11: # armbågen intill ytterkanten: låt den ligga an, annars gapar saken från ryggen
					out -= _k.get("edge", 0.0)
					if out <= 0.0: continue
				var way := signf(q.z)
				if side < out and side < 0.07 and pushed != -way: o.z = clampf(o.z - way * side, -side, side); pushed = way; held = maxf(held, out)
				elif p.y < -0.12: o.y = maxf(o.y, atan2(out, -p.y)) # en arm bakom ryggen lyfter den nertill
				else: o.x = maxf(o.x, maxf(out, held))
			1: o.x = maxf(o.x, out)
			2: o.y = maxf(o.y, atan2(out, maxf(-p.y, 0.12)))
	return Vector3(minf(o.x, 0.18), minf(o.y, 0.6), clampf(o.z, -0.07, 0.07))


## Konerna följer nivån på musikbussen: snabbt upp, långsamt ner, räknat mot hur högt låten brukar gå
func _beat(dt: float, now: float) -> void:
	_peak = maxf(maxf(now, _peak * exp(-0.25 * dt)), 0.004)
	_slow = lerpf(_slow, now, 1.0 - exp(-2.5 * dt))
	var hit := clampf((now - _slow * 0.8) / _peak * 1.6, 0.0, 1.0) if now > 0.003 else 0.0
	_level = lerpf(_level, hit, 1.0 - exp(-(45.0 if hit > _level else 9.0) * dt)) if drive < 0.0 else clampf(drive, 0.0, 1.0)
	_mat.set_shader_parameter("pulse", _level * 0.013)
	_mat.set_shader_parameter("glow", 0.35 + 2.4 * _level)


static func _loud(from: StringName) -> float:
	var i := AudioServer.get_bus_index(from)
	return db_to_linear(maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0))) if i >= 0 else 0.0
