class_name RiderVisual
extends Node3D
## Ritar åkaren: blandar Blender-poser, lägger på fjädring och släng, låser sedan fötter
## och grepphand med IK. Läser bara av RiderBody.

const MODELS: Array[String] = ["res://assets/models/rider.glb", "res://assets/models/heads.glb", "res://assets/models/hair.glb", Shoes.MODEL]
const TEX := "res://assets/textures/rider/"
const THIGH := 0.43
const SHIN := 0.40
const UARM := 0.285
const FARM := 0.265
const GRABS: Array[String] = ["nose", "tail", "melon", "indy", "method", "mute", "stalefish", "seatbelt", "rocket", "dracula", "truck", "japan", "nuclear", "roast", "crail"]
## Grepp där hela brädan vinklas: grader nos upp och hälsidan upp. Bara bilden, fysiken märker inget
const GRAB_TILT := {RiderInput.Grab.ROCKET: Vector2(42, 0), RiderInput.Grab.DRACULA: Vector2(26, 0), RiderInput.Grab.JAPAN: Vector2(8, 38), RiderInput.Grab.NUCLEAR: Vector2(14, 10), RiderInput.Grab.CRAIL: Vector2(-14, 0)}
const BOARD_MATS: Array[String] = ["board_top", "board_base", "board_edge", "binding"]
const SIDES: Array[String] = ["L", "R"]
## Lagren inifrån och ut, i meter mot kameran (cloth.gdshader). Bara skillnaden mellan två plagg spelar roll.
const LAYER := {"lining": -0.018, "skin": -0.012, "bust": -0.014, "boxer": -0.012, "boot": -0.018, "sole": -0.012, "lace": -0.018, "pants": 0.0, "buff": 0.006,
	"under": 0.012, "cord": 0.014, "metal": 0.014, "jacket": 0.012, "zip": 0.012, "glove": 0.0, "glove_cuff": 0.0}

var rider: RiderBody
var skel: Skeleton3D
var parts := {} ## namn i modellen -> MeshInstance3D, alla på samma skelett
var mats := {}
var force_pose := "" ## För bildscenarier och garderoben
var force_wind := 0.0
var force_flex := Vector2.ZERO ## x = pressad ände i modellen (-1 = nosen, minus z), y = hur djupt

static var _lib := {} ## namn -> [PackedVector4 rotationer, höftposition]
static var _meta := {}

var _b := {} ## bennamn -> index
var _w := {} ## posnamn -> vikt
var _rot: Array[Quaternion] = []
var _hips := Vector3.ZERO
var _foot := {} ## vristens målposition och rotation i brädans rum
var _foot_rest := {}
var _curve := PackedVector3Array() ## Brädans böjning just nu, tom = rak
var _arch := 0.0
var _press := 0.0 ## Hur mycket kroppen lagt sig över änden
var _lead := 0.0 ## Axlarna går före i buttersnurren
var _sink := 0.0 ## knäfjädring, negativt = ihoptryckt
var _sink_v := 0.0
var _hit := 0.0 ## landningsstöt som väntar på att gå in i knäna
var _push := 0.0
var _last_vy := 0.0
var _twist := 0.0
var _twist_v := 0.0
var _last_steer := 0.0
var _pivot := 0.0
var _edge := 0.0
var _edge0 := 0.0 ## Kantningen i avstampet
var _carry := {} ## Svängposerna i avstampet, följer med ut i luften
var _land := 0.0
var _wobble := 0.0
var _stoked := 0.0
var _pop := 0.0
var _grab_w := 0.0
var _let_go := 1.0 ## 0 = släppte nyss en grab: armarna sätts i rörelse mjukt i stället för med ett ryck
var _grab_hand := ""
var _grab_pt := Vector3.ZERO
var _tip := Vector2.ZERO
var _plant_w := 0.0 ## Handen i snön, handplant
var _grab_two := false ## Båda händerna håller i brädan
var _grab_pt2 := Vector3.ZERO
var _rag: Ragdoll
var _anim_rot: Array[Quaternion] = []
var _anim_hips := Vector3.ZERO
var _rag_rot: Array[Quaternion] = []
var _rag_hips := Vector3.ZERO
var _rag_xf := Transform3D.IDENTITY
var _t := 0.0
var ride: Rides ## Något annat än en bräda under fötterna, null = vanlig bräda
var _spliff: Spliff
var _bit: MouthBit
var robe: RobeCloth ## Badrockens skört, bara när den burits
var _lift: Array = [] ## [mesh, form, namn] för tyget under armarna och fållen över låren


var _base: Array[Quaternion] = []
var _base_hips := Vector3.ZERO
var _vy_s := 0.0
var _arm_go := 0.0
var _dip := 0.0
var _dip_go := 0.0
var _arm_v := 0.0
var _up_f := Vector3.UP
var _grab_go := 0.0
var _q_t := 1.0
var _wind := 0.0
var _wind_v := 0.0
var _q_off := Quaternion.IDENTITY ## Skillnad som får glida ut vid lägesbyte
var _q_last := Quaternion.IDENTITY
var _q_state := -1
var _rag_off := Vector3.ZERO ## Ragdollens avstånd till åkaren när den släppte


static func free_shared() -> void:
	_lib = {}; _meta = {}; BackItem.free_shared()


func _ready() -> void:
	for path in MODELS:
		var root: Node3D = (load(path) as PackedScene).instantiate()
		if skel == null:
			skel = root.find_children("*", "Skeleton3D")[0]
			add_child(root)
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
			if m.get_parent() != skel: # huvuden och frisyrer flyttar in på åkarens skelett
				m.owner = null
				m.get_parent().remove_child(m)
				skel.add_child(m)
				m.skeleton = NodePath("..")
			m.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
			parts[String(m.name)] = m
		if not root.is_inside_tree():
			root.free()
	for m: MeshInstance3D in parts.values():
		for i in m.get_blend_shape_count():
			var bs := String((m.mesh as ArrayMesh).get_blend_shape_name(i))
			if bs.begins_with("lyft_") or bs.begins_with("sitt_") or bs == "djup": _lift.append([m, i, bs])
	for i in skel.get_bone_count():
		_b[skel.get_bone_name(i).replace(".", "_")] = i
	if _lib.is_empty():
		_read_poses()
	for i in skel.get_bone_count():
		_rot.append(skel.get_bone_rest(i).basis.get_rotation_quaternion())
	_rag_rot = _rot.duplicate()
	for s in SIDES:
		_foot[s] = skel.get_bone_global_rest(_b["foot_" + s])
	_foot_rest = _foot.duplicate()
	_setup_materials()
	apply_look(Game.data.look)
	if rider:
		_connect()


func _read_poses() -> void:
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://data/poses.json"))
	for n: String in _meta.poses:
		var p: Dictionary = _meta.poses[n]
		var rots: Array[Quaternion] = []
		for i in skel.get_bone_count():
			rots.append(skel.get_bone_rest(i).basis.get_rotation_quaternion())
		for k: String in p.rot:
			var q: Array = p.rot[k]
			rots[_b[k.replace(".", "_")]] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
		_lib[n] = [rots, Vector3(p.hips[0], p.hips[1], p.hips[2])] # höften i brädans rum: y är uppåt
	_align()
	var rest := {"board": Quaternion.IDENTITY}
	for n: String in Ragdoll.BONES:
		rest[n] = skel.get_bone_global_rest(_b[n]).basis.get_rotation_quaternion()
	JointLimits.setup(rest)


# ------------------------------------------------------------------ material och utseende

func _setup_materials() -> void:
	# färg, råhet, metall, fladder, [väv, rutor per meter, styrka], slitage, sömmar
	var spec := {
		"under": ["8a8578", 0.95, 0.0, 0.002, ["v_knit", 14.0, 0.55], 0.45, 0.45], "jacket": ["5f6636", 0.90, 0.0, 0.0032, ["v_canvas", 16.0, 0.6], 0.8, 0.8],
		"pants": ["3a3835", 0.93, 0.0, 0.003, ["v_twill", 16.0, 0.7], 0.9, 0.8], "lining": ["d6cdb8", 0.95, 0.0, 0.0, ["v_knit", 14.0, 0.45], 0.3, 0.0], "boxer": ["b9301f", 0.95, 0.0, 0.0, ["v_knit", 30.0, 0.35], 0.12, 0.35], "cord": ["d8d0bc", 0.9, 0.0, 0.0, ["v_rib", 60.0, 0.5], 0.3, 0.0],
		"metal": ["a9a7a0", 0.35, 0.85, 0.0], "zip": ["161617", 0.5, 0.2, 0.0, ["v_rib", 70.0, 1.0], 0.2, 0.0],
		"buff": ["b8442a", 0.95, 0.0, 0.0015, ["v_knit", 22.0, 0.5], 0.4, 0.0], "beanie": ["1d1d1f", 1.0, 0.0, 0.0, ["v_rib", 13.0, 1.0], 0.35, 0.0],
		"cap": ["1d1d1f", 0.92, 0.0, 0.0, ["v_twill", 18.0, 0.7], 0.6, 0.0], "lens": ["ef8420", 0.07, 0.8, 0.0], "frame": ["17171a", 0.45, 0.0, 0.0], "foam": ["141416", 1.0, 0.0, 0.0], "foam_a": ["6d6a66", 1.0, 0.0, 0.0],
		"strap": ["1b1b1d", 0.9, 0.0, 0.0, ["v_canvas", 26.0, 0.7], 0.4, 0.0],
		"glove": ["26231f", 0.72, 0.0, 0.0, ["v_leather", 11.0, 0.8], 0.8, 0.0], "glove_cuff": ["3a3631", 0.9, 0.0, 0.0, ["v_canvas", 20.0, 0.6], 0.5, 0.0],
		"boot": ["6b5236", 0.78, 0.0, 0.0, ["v_leather", 9.0, 0.8], 0.9, 0.0], "sole": ["bdb29c", 0.9, 0.0, 0.0, ["v_leather", 7.0, 0.4], 0.9, 0.0], "lace": ["d8ccb0", 0.9, 0.0, 0.0],
		"binding": ["1c1c1f", 0.45, 0.1, 0.0], "board_edge": ["8d9096", 0.3, 0.8, 0.0], "board_top": ["ffffff", 0.35, 0.0, 0.0], "board_base": ["ffffff", 0.3, 0.0, 0.0]}
	var cloth: Shader = load("res://shaders/cloth.gdshader")
	for m: MeshInstance3D in parts.values():
		for i in m.mesh.get_surface_count():
			var n := m.mesh.surface_get_material(i).resource_name
			if not mats.has(n):
				var mt := ShaderMaterial.new()
				match n:
					"skin", "face", "bust":
						mt.shader = load("res://shaders/skin.gdshader")
						mt.set_shader_parameter("face", n == "face")
						mt.set_shader_parameter("pore", load(TEX + "v_pore.png"))
						for k: String in ["a", "b", "c"]:
							mt.set_shader_parameter("mask_" + k, load(TEX + "face_%s.png" % k))
					"lens":
						mt.shader = load("res://shaders/lens.gdshader")
					"shoe": Shoes.setup(mt)
					"eye":
						mt.shader = load("res://shaders/eye.gdshader")
					"hair", "hair_a", "beard", "beard_a", "brow", "brow_a", "tie", "lash":
						mt.shader = load("res://shaders/hair%s.gdshader" % ("_a" if n.ends_with("_a") else ""))
						if n != "tie" and n != "lash":
							mt.set_shader_parameter("tex", load(TEX + ("strands.png" if n.ends_with("_a") else "hair.png")))
					_:
						mt.shader = load("res://shaders/board.gdshader") if n in BOARD_MATS else cloth
						if n == "binding": mt.set_shader_parameter("stiff", true)
						var s: Array = spec.get(n, ["ff00ff", 0.8, 0.0, 0.0])
						for k: Array in [["tint", Color(s[0])], ["rough", s[1]], ["metal", s[2]], ["flutter", s[3]]]:
							mt.set_shader_parameter(k[0], k[1])
						if s.size() > 4:
							for k: Array in [["cloth", true], ["detail", load(TEX + s[4][0] + ".png")], ["detail_scale", s[4][1]], ["detail_amt", s[4][2]], ["worn", s[5]], ["stitch_amt", s[6]],
									["rib_tex", load(TEX + "v_rib.png")], ["wear_tex", load(TEX + "wear.png")]]:
								mt.set_shader_parameter(k[0], k[1])
				mats[n] = mt
			m.set_surface_override_material(i, mats[n])


func _mat(mat_: String, key: String, v: Variant) -> void:
	if mats.has(mat_):
		(mats[mat_] as ShaderMaterial).set_shader_parameter(key, v)


## Vilka delar som syns och hur de färgas. Det som ligger under ett annat plagg göms, så att inget skär igenom.
func apply_look(look: Dictionary) -> void:
	var it := {}
	for c: String in Looks.ITEMS:
		it[c] = Looks.item(c, look)
	var show_ := ["Board", "Bindings", "arms", "bust", "face", "eyes"]
	show_.append_array(it.boots.mesh)
	var face_i := Looks.index("face", look)
	var fem: bool = it.face.get("fem", false)
	var hat := Looks.hat_mesh(look)
	var jacket: bool = it.jacket.color != ""
	var hoodie: bool = it.under.mesh == "hoodie"
	show_.append("lash_f" if fem else "lash"); show_.append("brow_f" if fem else "brow")
	var sag := Looks.index("pantsfit", look) == 1
	# med häng sitter överdelen en storlek kortare, så att kalsongerna syns
	var size := func(c: String) -> String: return {"l": "m", "m": "s", "s": "s"}[c] if sag else c
	show_.append(it.under.mesh + "_" + size.call(it.under.get("len", "l")))
	if jacket: show_.append("jacket_" + (it.jacket.mesh if it.jacket.has("mesh") else size.call(it.jacket.get("len", "l"))))
	show_.append("sag" if sag else "pants")
	if sag: show_.append("boxers")
	if hat != "": show_.append(hat)
	var veil: int = {"buff_up": 1, "bala": 2, "robber": 3, "bala_down": 4, "tube": 5}.get(it.buff.mesh, 0) # vad tyget täcker av ansiktet
	var hood := veil >= 2 and veil <= 4 # huvan ligger över håret, bara längder sticker ut i nacken
	if it.hair.mesh != "": show_.append("hair_" + it.hair.mesh)
	if it.beard.mesh != "" and (veil == 0 or (veil == 4 and it.beard.mesh != "full")): show_.append("beard_" + it.beard.mesh)
	if it.buff.mesh != "": show_.append(it.buff.mesh)
	if it.gloves.mesh != "": show_.append(it.gloves.mesh)
	match it.goggles.mesh:
		"on": show_.append("gog")
		"up": show_.append("gog_up")
	var form := {"hat": 1.0 if hat != "" else 0.0, "over": 1.0 if jacket else 0.0, "strap": 1.0 if hat == "" and it.goggles.mesh == "on" else 0.0,
		"strap_up": 1.0 if hat == "" and it.goggles.mesh == "up" else 0.0, "huva": 1.0 if hood else 0.0, "hat_bak": 1.0 if hat == "cap_back" else 0.0}
	if it.buff.mesh == "snus": # överläppen putar ut över prillan
		form["mun_snus"] = 1.0
		for n: String in parts:
			if n == "face" or n.begins_with("beard_"): MouthBit.shape(parts[n])
	HairExtra.fit(self, it) # frisyrerna med krull i nacken
	WearExtra.fit(self, it, show_) # badrock och björnfitta
	for n: String in parts:
		var m: MeshInstance3D = parts[n]
		m.visible = n in show_
		var gog := n.begins_with("gog") # bandet ligger an mot det som sitter ytterst
		for i in m.get_blend_shape_count():
			var bs := String((m.mesh as ArrayMesh).get_blend_shape_name(i))
			if bs.begins_with("lyft_") or bs.begins_with("sitt_") or bs == "djup": continue
			if gog: m.set_blend_shape_value(i, 1.0 if bs == (hat if hat != "" else ("huva" if veil >= 2 else "")) else 0.0)
			else: m.set_blend_shape_value(i, form.get(bs, 1.0 if bs == "f%d" % face_i else 0.0))
	if it.buff.mesh == "spliff":
		if _spliff == null: _spliff = Spliff.new(); skel.add_child(_spliff)
		_spliff.setup(self, face_i)
	if _spliff: _spliff.visible = it.buff.mesh == "spliff"
	if it.buff.mesh in MouthBit.KINDS:
		if _bit == null: _bit = MouthBit.new(); skel.add_child(_bit)
		_bit.setup(self, face_i, it.buff.mesh)
	if _bit: _bit.visible = it.buff.mesh in MouthBit.KINDS
	# hud, ögon, hår
	var hc: Vector3 = it.haircol.col
	for n: String in ["skin", "face", "bust"]:
		_mat(n, "tone", it.skin.col); _mat(n, "hair", hc)
	_mat("face", "stub", it.beard.stub); _mat("face", "freckles", it.face.get("freckles", 0.0)); _mat("face", "makeup", 1.0 if fem else 0.0)
	_mat("face", "scalp", 1.0)
	_mat("bust", "neck", 0.30)
	_mat("face", "veil", veil)
	_mat("eye", "iris", it.face.iris)
	Shoes.dress(mats.shoe, it.boots, it.skin.col)
	for n: String in ["hair", "hair_a", "beard", "beard_a", "brow", "brow_a"]:
		var root_col: Vector3 = it.haircol.get("root", hc) if n.begins_with("brow") or n.begins_with("beard") else hc
		_mat(n, "color", root_col * (0.55 if n.begins_with("brow") else 1.0))
		_mat(n, "tip", it.haircol.get("tip", hc) if n.begins_with("hair") else root_col)
	for n: String in ["hair", "hair_a", "tie"]:
		_mat(n, "goggles", it.goggles.mesh == "on"); _mat(n, "hood", hood)
		_mat(n, "hat", 0 if hat == "" else (2 if hat.begins_with("cap") else 1))
	_mat("tie", "color", Vector3(0.35, 0.03, 0.03)); _mat("tie", "tip", Vector3(0.35, 0.03, 0.03))
	_mat("lash", "color", Vector3(0.012, 0.008, 0.006)); _mat("lash", "tip", Vector3(0.012, 0.008, 0.006))
	# kläder
	_mat("under", "under", jacket); _mat("cord", "under", jacket); _mat("metal", "under", jacket and false)
	for n: String in LAYER: _mat(n, "lager", LAYER[n])
	if veil >= 2 and veil != 5: _mat("buff", "lager", 0.011) # rånarluvan ligger tätt mot huden
	if jacket: _mat("under", "lager", 0.024) # det enda som syns av tröjan är huvan, och den ligger utanpå jackan
	_mat("under", "detail", load(TEX + "v_knit.png"))
	_mat("jacket", "under", hoodie); _mat("zip", "under", hoodie) # huvan ligger där kragen annars sitter
	for n: String in ["boot", "lace", "sole", "buff"]:
		_mat(n, "under", true)
	_mat("pants", "under", not it.pants.get("cargo", true)) # släta byxor saknar benfickor
	_mat("lining", "tint", Color(it.under.color)) # undertröjan mellan kalsong och fåll, så att ingen hud syns
	_print("under", it.under, "under"); _print("jacket", it.jacket, "jacket"); _print("pants", it.pants, "pants"); _print("boxer", it.boxers, "boxers")
	for c: Array in [["under", "under", 0.45], ["jacket", "jacket", 0.8], ["pants", "pants", 0.9]]: # rena plagg: mindre slitage och sömmar i samma färg
		var plain: bool = it[c[1]].get("clean", false)
		_mat(c[0], "worn", 0.22 if plain else c[2])
		var col := Color(it[c[1]].color if it[c[1]].color != "" else "808080")
		_mat(c[0], "stitch", (col.lightened(0.22) if col.get_luminance() < 0.35 else col.darkened(0.25)) if plain else Color(0.8, 0.75, 0.6))
	for n: String in ["beanie", "cap"]:
		_print(n, it.hat, "hat")
	_print("glove", it.gloves, "glove"); _mat("glove", "map_back", true)
	var knit: bool = it.gloves.get("knit", false)
	_mat("glove", "detail", load(TEX + ("v_knit.png" if knit else "v_leather.png"))); _mat("glove", "detail_scale", 26.0 if knit else 11.0); _mat("glove", "rough", 0.95 if knit else 0.72)
	_mat("glove_cuff", "tint", Color(it.gloves.get("color", "26231f")).darkened(0.25))
	_print("frame", it.frame, "frame"); _mat("frame", "cloth", true); _mat("frame", "worn", 0.15); _mat("frame", "detail_amt", 0.0)
	_print("strap", {"color": it.frame.strap, "id": it.frame.id + "_strap"}, "strap")
	_print("buff", it.buffcol, "buff"); _mat("buff", "rib_tint", Color(it.buffcol.get("rim", it.buffcol.color))); _mat("buff", "rib_own", 1.0)
	_mat("buff", "detail", load(TEX + ("v_rib.png" if hood else "v_knit.png"))); _mat("buff", "detail_scale", 13.0 if hood else 22.0); _mat("buff", "detail_amt", 1.0 if hood else 0.5); _mat("buff", "stitch_amt", 0.5 if hood else 0.0)
	_mat("lens", "tint", Color(it.lens.color)); _mat("lens", "tint_b", Color(it.lens.low))
	# armarna syns bara där inget täcker dem
	var gl: bool = it.gloves.mesh != ""
	_mat("skin", "cut_lo", 0.545 if jacket else (0.53 if hoodie else 0.20))
	_mat("skin", "cut_hi", 0.515 if gl else 2.0)
	for n: String in ["glove", "glove_cuff"]: _mat(n, "under", jacket or hoodie) # ärmen ligger utanpå vantens skaft
	for side: String in ["top", "base"]:
		var p := "res://assets/textures/board_%d_%s.png" % [Looks.index("board", look), side]
		if ResourceLoader.exists(p):
			_mat("board_" + side, "tex", load(p)); _mat("board_" + side, "use_tex", true)
	Rides.dress(self, look)
	WearExtra.paint(self, it)
	BackItem.wear(self, it.back)


## Färg, helmönster och tryck för ett plagg
func _print(mat_: String, item: Dictionary, area: String) -> void:
	if item.get("color", "") == "": return
	var id: String = item.get("id", "")
	_mat(mat_, "tint", Color(item.color))
	var mp := Looks.art(id, "map")
	_mat(mat_, "map_tex", mp); _mat(mat_, "map_rect", Looks.MAP[area] if mp else Vector4.ZERO)
	for k: String in ["a", "b"]:
		var t := Looks.art(id, k) if item.has(k) else null
		_mat(mat_, "print_" + k, t); _mat(mat_, "rect_" + k, item[k] if t else Vector4.ZERO)


func _connect() -> void:
	_build_ragdoll()
	rider.landed.connect(func(q: RiderBody.Landing, impact: float) -> void:
		_hit += clampf(impact * 0.42, 0.0, 5.0)
		_land = clampf(impact / 9.0, 0.25, 1.0)
		if q == RiderBody.Landing.SLOPPY:
			_wobble = 1.0
		elif q == RiderBody.Landing.CLEAN and rider.air_time > 1.3:
			_stoked = 1.0)
	rider.popped.connect(func(p: float, _l: bool) -> void: _pop = clampf(p / 4.0, 0.4, 1.0))
	rider.bailed.connect(func(_c: String) -> void: _start_ragdoll())
	rider.recovered.connect(_end_ragdoll)
	rider.teleported.connect(func() -> void:
		_rag.stop(); _sink = 0.0; _sink_v = 0.0; _hit = 0.0; _push = 0.0; _pivot = 0.0; _wobble = 0.0; _stoked = 0.0; _w.clear(); _last_vy = 0.0)


# ------------------------------------------------------------------ val av pose

func _targets() -> Dictionary:
	var g := {}
	if force_pose != "":
		return {force_pose: 1.0} if force_flex.y == 0.0 else {force_pose: press_weight(force_flex.y), "ride": 1.0 - press_weight(force_flex.y)}
	var lead_l := rider.switch_stance == is_goofy() # vänster fot främst
	var sx := "" if lead_l else "_sw"
	match rider.state:
		RiderBody.State.GROUND:
			if rider.waiting:
				g["idle" + sx] = 1.0
				_press_pose(g, lead_l, sx)
				return g
			var ln := clampf(rider.lean / deg_to_rad(rider.t.lean_max_deg), -1.2, 1.2)
			var toe := (ln > 0.0) == lead_l
			var a := absf(ln)
			var deep := smoothstep(0.62, 1.05, a)
			g["ride" + sx] = maxf(0.0, 1.0 - a * 1.6)
			g[("carve_toe" if toe else "carve_heel") + sx] = clampf(a * 1.6, 0.0, 1.0) * (1.0 - deep)
			g[("deep_toe" if toe else "deep_heel") + sx] = deep
			_mix(g, "tuck" + sx, rider.tuck * 0.9)
			_mix(g, ("eurocarve" if (rider.laid_side > 0.0) == lead_l else "layback") + sx, smoothstep(0.0, 1.0, rider.laid))
			if rider.brake > 0.05:
				_mix(g, ("carve_heel" if (rider.brake_side > 0.0) == lead_l else "carve_toe") + sx, rider.brake)
			_carry = g.duplicate(); _carry.erase("ride" + sx); _carry.erase("tuck" + sx) # svängen, som den såg ut på snön
			_mix(g, "stoked" + sx, smoothstep(0.0, 0.3, _stoked) * smoothstep(1.0, 0.85, _stoked) * (1.0 - a) * 0.9)
			_mix(g, "crouch" + sx, rider.crouch)
			_mix(g, "land" + sx, _land * 0.8)
			_mix(g, "wobble" + sx, _wobble * (0.6 + 0.4 * sin(_t * 9.0)))
			_press_pose(g, lead_l, sx)
			_mix(g, "getup" + sx, smoothstep(0.25, 0.9, rider.recover))
		RiderBody.State.AIR:
			g["air" + sx] = 1.0
			var sr := clampf(rider.spin_rate / 6.0, -1.0, 1.0)
			_mix(g, ("spin_l" if (sr > 0.0) == lead_l else "spin_r") + sx, absf(sr) * 0.9)
			_mix(g, "flip" + sx, clampf(absf(rider.flip_rate) / 5.0, 0.0, 1.0) * 0.85)
			for n: String in _carry: # kroppen står kvar i svängen och släpper mjukt
				if n.ends_with("_sw") != lead_l: _mix(g, n, _carry[n] * rider.hold * rider.t.loosen_pose)
			_mix(g, "pop" + sx, _pop * (1.0 - 0.5 * rider.hold * minf(absf(_edge0) * 4.0, 1.0)))
			if rider.grab != RiderInput.Grab.NONE:
				g.clear()
				var n: String = "grab_" + GRABS[rider.grab]
				var tw := rider.tweak
				g[n + sx] = 1.0 - absf(tw)
				if absf(tw) > 0.01:
					g[n + ("_a" if (tw < 0.0) == lead_l else "_b") + sx] = absf(tw)
			elif rider.land_eta < 0.35: # sträck ut benen och möt snön
				_mix(g, "ride" + sx, (0.35 - rider.land_eta) / 0.35 * 0.7)
				_press_pose(g, lead_l, sx)
		RiderBody.State.GRIND:
			_carry.clear()
			var sl := absf(sin(rider.grind.turn))
			g["grind" + sx] = 1.0 - sl
			g["slide" + sx] = sl
			_mix(g, ("noseslide" if ((rider.grind.shift > 0.0) == is_goofy()) == lead_l else "tailslide") + sx, sl * clampf(absf(rider.grind.shift) / GrindState.REACH, 0.0, 1.0))
			if rider.grind.end != 0.0 and sl < 0.5: _press_pose(g, lead_l, sx)
			_mix(g, "crouch" + sx, rider.crouch * 0.8)
			_mix(g, "wobble" + sx, smoothstep(0.55, 1.0, absf(rider.grind.balance)) * 0.8)
		RiderBody.State.BAIL:
			g["getup" + sx] = 1.0
	return g


## Höger fot fram? De andra åkarna har sin egen fot, se rival_visual.gd
func is_goofy() -> bool:
	return Game.data.goofy


## Vikten över änden som är nere. L sitter vid modellens nos (minus z).
func _press_pose(g: Dictionary, lead_l: bool, sx: String) -> void:
	_mix(g, ("nose_press" if (_model_end() < 0.0) == lead_l else "tail_press") + sx, press_weight(rider.flex) if rider.butter or rider.state != RiderBody.State.GROUND else 0.0)


## Kroppen går före: höften är över änden innan brädan är färdigböjd
static func press_weight(f: float) -> float:
	f *= 1.3
	return 0.5 * (smoothstep(0.0, 1.0, f) + clampf(f, 0.0, 1.0))


## Pressad ände i modellens rum: -1 = nosen (minus z)
func _model_end() -> float:
	return force_flex.x if rider == null else rider.press_end * (1.0 if is_goofy() else -1.0)


## Böjer brädan och flyttar fästena för fötterna dit bindningarna hamnar
func _bend_board() -> void:
	var f := force_flex.y if rider == null else lerpf(rider.prev_flex, rider.flex, Engine.get_physics_interpolation_fraction())
	var on := absf(f) > 0.0005
	if not on and _curve.is_empty():
		return
	_curve = BoardFlex.table(_model_end(), f, deg_to_rad(Game.tuning.butter_bend) * (ride.bend if ride else 1.0)) if on else PackedVector3Array()
	for n in BOARD_MATS:
		_mat(n, "bent", on)
		if on: _mat(n, "curve", _curve)
	for s in SIDES:
		_foot[s] = foot_board(s) * (_foot_rest[s] as Transform3D)


## Från rak till böjd bräda vid en bindning
func foot_board(s: String) -> Transform3D:
	return Transform3D.IDENTITY if _curve.is_empty() else BoardFlex.xf(_curve, -BoardFlex.STANCE if s == "L" else BoardFlex.STANCE)


func _mix(g: Dictionary, n: String, w: float) -> void:
	if w <= 0.001:
		return
	w = minf(w, 1.0)
	for k: String in g:
		g[k] *= 1.0 - w
	g[n] = g.get(n, 0.0) + w


func _process(dt: float) -> void:
	_t += dt
	_land = move_toward(_land, 0.0, dt * 2.6)
	_wobble = move_toward(_wobble, 0.0, dt * 1.3)
	_stoked = move_toward(_stoked, 0.0, dt * 0.75) if _land < 0.2 else _stoked
	_pop = move_toward(_pop, 0.0, dt * 3.4)
	var tg := _targets()
	var rate := 13.0
	if rider and rider.state == RiderBody.State.AIR:
		rate = rider.t.grab_speed if rider.grab != RiderInput.Grab.NONE else 9.0
	elif rider and rider.state == RiderBody.State.GROUND:
		rate = 15.0
	if rider:
		_let_go = 0.0 if rider.grab != RiderInput.Grab.NONE else minf(1.0, _let_go + dt / 0.09)
		if rider.grab == RiderInput.Grab.NONE: rate *= smoothstep(-0.05, 1.0, _let_go)
	var k := 1.0 if _w.is_empty() or force_pose != "" else 1.0 - exp(-rate * dt)
	var sum := 0.0
	for n: String in tg:
		if not _w.has(n):
			_w[n] = 0.0
	for n: String in _w.keys():
		_w[n] = lerpf(_w[n], tg.get(n, 0.0), k)
		if _w[n] < 0.002 and not tg.has(n):
			_w.erase(n)
		else:
			sum += _w[n]
	_blend(sum, dt)
	if ride: ride.follow()
	_bend_board()
	if rider and force_pose == "":
		_place(dt)
		_springs(dt)
		_grab_target(dt)
	_feet()
	if _grab_w > 0.01:
		_reach(_grab_hand, _grab_pt, smoothstep(0.0, 1.0, _grab_w))
		if _grab_two: _reach("R" if _grab_hand == "L" else "L", _grab_pt2, smoothstep(0.0, 1.0, _grab_w))
	if rider and force_pose == "":
		_plant_w = lerpf(_plant_w, 1.0 if rider.plant > 0.12 and rider.plant < RiderBody.PLANT_IN + RiderBody.PLANT_HOLD + 0.08 else 0.0, 1.0 - exp(-16.0 * dt))
		if _plant_w > 0.01: _reach("R" if _grab_hand == "L" else "L", global_transform.affine_inverse() * (rider.plant_at + Vector3.UP * 0.06), smoothstep(0.0, 1.0, _plant_w))
	if rider and ((_rag and _rag.active) or rider.recover > 0.0) and force_pose == "":
		_ragdoll_layer(dt)
	_commit()
	var wind := force_wind if rider == null else clampf(rider.speed() / 16.0, 0.12, 1.6)
	mats["jacket"].set_shader_parameter("wind", wind)
	mats["pants"].set_shader_parameter("wind", wind)
	mats["under"].set_shader_parameter("wind", wind)
	mats["buff"].set_shader_parameter("wind", wind)
	if robe: _mat("robe", "wind", wind); _mat("skort", "wind", wind); _mat("skarp", "wind", wind); _mat("krage", "wind", wind)


## Vägd summa av alla poser. Poserna ligger på samma halvklot (_align), så summan är alltid
## kontinuerlig och oberoende av ordning: ingen led kan slå runt när vikterna ändras.
func _blend(sum: float, dt: float) -> void:
	var out: Array[Quaternion] = []
	out.resize(_rot.size()); out.fill(Quaternion(0, 0, 0, 0))
	var hp := Vector3.ZERO
	for n: String in _w:
		var w: float = _w[n] / maxf(sum, 0.001)
		var src: Array = _lib[n]
		for i in out.size():
			out[i] += (src[0][i] as Quaternion) * w
		hp += (src[1] as Vector3) * w
	var k := 1.0 if force_pose != "" or _base.is_empty() else 1.0 - exp(-26.0 * dt)
	if _base.is_empty():
		_base = out.duplicate(); _base_hips = hp
	_base_hips = _base_hips.lerp(hp, k)
	for i in out.size(): # ett andra led ger mjuk start och mjukt stopp
		_base[i] = _base[i].normalized().slerp(out[i].normalized(), k).normalized()
		_rot[i] = _base[i]
	_hips = _base_hips


## Samma halvklot som viloläget "ride" för varje ben
static func _align() -> void:
	var ref: Array = _lib["ride"][0]
	for n: String in _lib:
		var r: Array = _lib[n][0]
		for i in r.size():
			if (r[i] as Quaternion).dot(ref[i]) < 0.0:
				r[i] = -(r[i] as Quaternion)


# ------------------------------------------------------------------ placering

func _place(dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var pos := rider.prev_pos.lerp(rider.global_position, f)
	var q := rider.prev_q.slerp(rider.cur_q, f)
	if is_goofy():
		q = q * Quaternion(Vector3.UP, PI)
	# landning, rail och avstamp byter räknesätt: låt vinkeln glida över i stället för att hoppa
	if _q_state != rider.state:
		_q_off = q.inverse() * _q_last if _q_state >= 0 and _q_state != RiderBody.State.BAIL and rider.state != RiderBody.State.BAIL else Quaternion.IDENTITY
		if _q_off.get_angle() > 1.2:
			_q_off = Quaternion.IDENTITY
		_q_state = rider.state; _q_t = 0.0
	_q_t += dt
	var left := (1.0 + 20.0 * _q_t) * exp(-20.0 * _q_t) # startar och slutar utan ryck
	q = q * Quaternion.IDENTITY.slerp(_q_off, left)
	var up0 := q * Vector3.UP
	_up_f = _up_f.lerp(up0, 1.0 - exp(-(30.0 if rider.state == RiderBody.State.GROUND else 90.0) * dt)).normalized()
	if up0.dot(_up_f) > 0.7:
		q = Quaternion(up0, _up_f) * q if up0.distance_squared_to(_up_f) > 1e-9 else q
	else:
		_up_f = up0
	_q_last = q
	var dip := 0.0
	if rider.state == RiderBody.State.GROUND: # nos eller svans tar i först
		for e_: float in [-0.7, 0.7]:
			var end := pos + q * Vector3(0, 0, e_)
			dip = maxf(dip, rider.field.height(end.x, end.z) - end.y)
	_dip_go = lerpf(_dip_go, minf(dip, 0.3), 1.0 - exp(-40.0 * dt))
	_dip = lerpf(_dip, _dip_go, 1.0 - exp(-40.0 * dt))
	pos.y += _dip - lerpf(rider.prev_sunk, rider.sunk, f)
	_arch = lerpf(_arch, -BoardFlex.low(_curve) if rider.state == RiderBody.State.GROUND or rider.state == RiderBody.State.GRIND else 0.0, 1.0 - exp(-24.0 * dt))
	pos += up0 * _arch
	var air := rider.state == RiderBody.State.AIR
	var goal := minf(clampf(rider.air_time / 0.18, 0.0, 1.0), clampf(rider.land_eta / 0.22, 0.0, 1.0)) if air else 0.0
	_pivot = lerpf(_pivot, goal, 1.0 - exp(-14.0 * dt))
	var tip: Vector2 = GRAB_TILT.get(rider.grab, Vector2.ZERO) * smoothstep(0.12, 0.45, rider.land_eta) if air else Vector2.ZERO
	_tip = _tip.lerp(tip, 1.0 - exp(-9.0 * dt))
	if _tip.length_squared() > 0.01:
		q = q * Quaternion(Vector3.RIGHT, deg_to_rad(_tip.x) * (1.0 if rider.lead_left() else -1.0)) * Quaternion(Vector3.BACK, -deg_to_rad(_tip.y))
	var up := q * Vector3.UP
	pos += (Vector3.UP - up) * RiderBody.COM * _pivot + up * maxf(0.0, 0.78 - _hips.y) * 0.75 * _pivot
	# kantning: brädan reser sig på kanten men skär aldrig ner i snön
	var e := rider.lean * 0.62 if rider.state == RiderBody.State.GROUND else (rider.grind.balance * 0.4 if rider.state == RiderBody.State.GRIND else 0.0)
	if rider.state == RiderBody.State.GROUND:
		e += rider.brake * rider.brake_side * -0.32 + rider.slip * 0.4
	if rider.state == RiderBody.State.AIR: e = _edge0 * rider.hold # samma lutning som på snön, släpper mjukt
	else: _edge0 = _edge
	if rider.laid > 0.0: e = lerpf(e, rider.laid_side * (0.96 if (rider.laid_side > 0.0) == rider.lead_left() else 0.87), smoothstep(0.0, 1.0, rider.laid))
	_edge = lerpf(_edge, e, 1.0 - exp(-16.0 * dt))
	var travel := RiderBody.yaw_dir(rider.heading)
	if rider.state == RiderBody.State.AIR: travel = Quaternion(rider.air_right, lerpf(rider.prev_flip, rider.flip, f)) * travel # samma axel som på snön, följer bara med i en flip
	var axis := (travel - up * travel.dot(up)).normalized()
	if absf(_edge) > 0.001:
		q = Quaternion(axis, _edge) * q
		pos += up * 0.135 * absf(sin(_edge))
	global_transform = Transform3D(Basis(q), pos)


func _springs(dt: float) -> void:
	# knän: kroppen har egen tröghet i höjdled och brädan rör sig under den
	_vy_s = lerpf(_vy_s, rider.velocity.y, 1.0 - exp(-32.0 * dt)) # fysiken går i egna steg: jämna ut
	var vy := _vy_s
	var gr := rider.state == RiderBody.State.GROUND
	var acc := clampf((vy - _last_vy) / maxf(dt, 0.001), -60.0, 60.0) if gr and rider.time_in_state > 0.05 else 0.0
	_last_vy = vy
	var h := minf(dt, 0.033)
	var push := _hit * (1.0 - exp(-38.0 * dt)) # stöten går in i knäna över några bilder
	_hit -= push
	_push = lerpf(_push, push / maxf(dt, 0.001), 1.0 - exp(-60.0 * dt))
	_sink_v -= _push * h
	_sink_v += (-acc * 0.55 - 150.0 * _sink - 17.0 * _sink_v) * h
	_sink = clampf(_sink + _sink_v * h, -0.30, 0.10)
	_arm_go = lerpf(_arm_go, _sink_v, 1.0 - exp(-22.0 * dt)) # armarna känner stöten lite efter benen
	_arm_v = lerpf(_arm_v, _arm_go, 1.0 - exp(-22.0 * dt))
	var room := maxf(0.0, _hips.y - 0.40)
	_hips.y += maxf(_sink, -room)
	# överkroppen släpar efter i svängarna
	var st := rider.steer_s
	var ds := clampf((st - _last_steer) / maxf(dt, 0.001), -8.0, 8.0)
	_last_steer = st
	_twist_v += (ds * 1.6 - 60.0 * _twist - 9.0 * _twist_v) * h
	_twist += _twist_v * h
	var bob := sin(_t * 2.1) * 0.012 + sin(_t * 5.3) * 0.006 * clampf(rider.speed() / 15.0, 0.0, 1.0)
	_hips.y += bob * (1.0 if gr else 0.0)
	# uppvridning: axlarna vrids emot och släpps lös i avstampet
	_wind_v += (120.0 * ((rider.wind if rider.state != RiderBody.State.BAIL else 0.0) - _wind) - 21.0 * _wind_v) * h
	_wind += _wind_v * h
	_add("spine", Vector3.UP, _wind * 0.30)
	_add("chest", Vector3.UP, _wind * 0.50)
	_add("head", Vector3.UP, -_wind * 0.45)
	_lead = lerpf(_lead, rider.swing_v if rider.butter else 0.0, 1.0 - exp(-9.0 * dt))
	_press = lerpf(_press, clampf(rider.flex, 0.0, 1.0) if rider.butter else 0.0, 1.0 - exp(-14.0 * dt))
	_hips.y -= rider.crouch * 0.10 * _press
	_add("spine", Vector3.UP, _lead * 0.035)
	_add("chest", Vector3.UP, _lead * 0.055)
	_add("chest", Vector3.UP, _twist * 0.9)
	_add("spine", Vector3.UP, _twist * 0.5)
	_add("head", Vector3.UP, -_twist * 0.9)
	_add("chest", Vector3.RIGHT, -_sink * 0.9)
	for s in SIDES: # armarna gungar lite för sig
		var sg := 1.0 if s == "L" else -1.0
		var free := 1.0 - smoothstep(0.0, 0.7, _grab_w) if s == _grab_hand or _grab_two else 1.0 # handen som håller i brädan gungar inte
		_add("uarm_" + s, Vector3.RIGHT, (_arm_v * 0.10 + _twist * 0.4 * sg + sin(_t * 2.1 + sg) * 0.03) * free)
		_add("farm_" + s, Vector3.RIGHT, (_arm_v * 0.08 + sin(_t * 2.7 + sg * 2.0) * 0.04) * free)


func _add(bone: String, axis: Vector3, a: float) -> void:
	_rot[_b[bone]] = _rot[_b[bone]] * Quaternion(axis, a)


# ------------------------------------------------------------------ IK i brädans rum

func _global(i: int) -> Transform3D:
	var p := skel.get_bone_parent(i)
	var org := skel.get_bone_rest(_b["root"]).affine_inverse() * _hips if i == _b["hips"] else skel.get_bone_rest(i).origin
	var x := Transform3D(Basis(_rot[i]), org)
	return x if p < 0 else _global(p) * x


func _set_global_rot(i: int, q: Quaternion) -> void:
	_rot[i] = (_global(skel.get_bone_parent(i)).basis.get_rotation_quaternion().inverse() * q).normalized()


## Vrider två ben så att kedjans ände hamnar i target, med leden kvar åt samma håll.
## soft: så stor del av längden där leden bromsar in mjukt i stället för att slå i rakt läge
func _two_bone(a: int, b: int, l1: float, l2: float, target: Vector3, soft := 0.0) -> void:
	var ga := _global(a)
	var gb := _global(b)
	var d := target - ga.origin
	var l := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.9995)
	if soft > 0.001:
		var lim := (l1 + l2) * (1.0 - soft); var over := d.length() - lim
		if over > 0.0: l = lim + (l1 + l2 - lim) * (1.0 - exp(-over / (l1 + l2 - lim))) * 0.999
	var dn := d.normalized()
	var pole := gb.origin - ga.origin
	pole += ga.basis.z.normalized() * 0.12 # benets z pekar dit leden böjs: stadigt även när benet är nästan rakt
	pole -= dn * pole.dot(dn)
	pole = pole.normalized()
	var c := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	var mid := ga.origin + dn * l1 * c + pole * l1 * sqrt(1.0 - c * c)
	var qa := ga.basis.get_rotation_quaternion()
	_set_global_rot(a, _arc(ga.basis.y.normalized(), (mid - ga.origin).normalized()) * qa)
	gb = _global(b)
	_set_global_rot(b, _arc(gb.basis.y.normalized(), (ga.origin + dn * l - mid).normalized()) * gb.basis.get_rotation_quaternion())


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(a, b) if a.dot(b) > -0.9999 and a.distance_squared_to(b) > 1e-10 else Quaternion.IDENTITY


func _feet() -> void:
	for s in SIDES:
		var ft: Transform3D = _foot[s]
		_two_bone(_b["thigh_" + s], _b["shin_" + s], THIGH, SHIN, ft.origin)
		_set_global_rot(_b["foot_" + s], ft.basis.get_rotation_quaternion())


func _grab_target(dt: float) -> void:
	var on := rider.state == RiderBody.State.AIR and rider.grab != RiderInput.Grab.NONE
	if on:
		var m: Dictionary = _meta.grabs[GRABS[rider.grab]]
		var lead_l := rider.switch_stance == is_goofy()
		var hand: String = m.hand if lead_l else ("R" if m.hand == "L" else "L")
		if hand != _grab_hand:
			_grab_w = 0.0; _grab_go = 0.0
		_grab_hand = hand
		_grab_pt = Vector3(m.point[0], m.point[1], m.point[2] if lead_l else -m.point[2])
		_grab_two = m.has("point2")
		if _grab_two: _grab_pt2 = Vector3(m.point2[0], m.point2[1], m.point2[2] if lead_l else -m.point2[2])
		if ride:
			_grab_pt = ride.hand(_grab_pt)
			if _grab_two: _grab_pt2 = ride.hand(_grab_pt2)
		if not _curve.is_empty(): _grab_pt = BoardFlex.xf(_curve, _grab_pt.z) * _grab_pt
	_grab_go = lerpf(_grab_go, 1.0 if on else 0.0, 1.0 - exp(-rider.t.grab_speed * 1.9 * dt))
	_grab_w = lerpf(_grab_w, _grab_go, 1.0 - exp(-rider.t.grab_speed * 1.9 * dt))


## Handen sätts på greppunkten. Handens egen vinkel kommer från posen, så handled och fingrar ser rätt ut.
func _reach(s: String, pt: Vector3, w: float) -> void:
	var a: int = _b["uarm_" + s]; var b: int = _b["farm_" + s]; var h: int = _b["hand_" + s]
	var q := _global(h).basis.get_rotation_quaternion()
	var sh := _global(a).origin
	var wrist := pt - q * _grip()
	# når armen inte fram sänks kroppen, så att handen alltid är på brädan
	var gap := (wrist - sh).length() - (UARM + FARM) * 0.995
	gap = (gap + sqrt(gap * gap + 0.0009)) * 0.5 # mjuk övergång i stället för en skarp gräns
	_hips += (wrist - sh).normalized() * gap * w
	_feet()
	var ra := _rot[a]; var rb := _rot[b]; var rh := _rot[h]
	_two_bone(a, b, UARM, FARM, wrist, 0.06) # mjuk gräns: armbågen slår aldrig i rakt läge med ett ryck
	_set_global_rot(h, q)
	# glid från animationen till greppet led för led: armbågen kan aldrig slå runt
	_rot[a] = ra.slerp(_rot[a], w); _rot[b] = rb.slerp(_rot[b], w); _rot[h] = rh.slerp(_rot[h], w)


static func _grip() -> Vector3:
	return Vector3(_meta.grip[0], _meta.grip[1], _meta.grip[2])


## Kroppsdelarnas vinklar i brädans rum, för ledgränserna
func body_rotations() -> Dictionary:
	var o := {"board": Quaternion.IDENTITY}
	for n: String in Ragdoll.BONES:
		o[n] = _global(_b[n]).basis.get_rotation_quaternion()
	return o


## Avstånd mellan handflatan och greppunkten i meter (för tester)
func grab_error() -> float:
	var g := _global(_b["hand_" + _grab_hand])
	return (g * _grip()).distance_to(_grab_pt)


func foot_error() -> float:
	var e := 0.0
	for s in SIDES:
		e = maxf(e, _global(_b["foot_" + s]).origin.distance_to((_foot[s] as Transform3D).origin))
	return e


func _commit() -> void:
	for s in SIDES: # underarmen följer med handens vridning till hälften, annars snörps handleden ihop
		var tw: int = _b["twist_" + s]; var h: int = _b["hand_" + s]
		var rest := skel.get_bone_rest(h).basis.get_rotation_quaternion()
		var q := (_rot[h] * rest.inverse()).normalized()
		if q.w < 0.0:
			q = -q
		_rot[tw] = Quaternion(Vector3.UP, atan2(q.y, q.w)) * skel.get_bone_rest(tw).basis.get_rotation_quaternion()
	for i in _rot.size():
		skel.set_bone_pose_rotation(i, _rot[i])
	skel.set_bone_pose_position(_b["hips"], skel.get_bone_rest(_b["root"]).affine_inverse() * _hips)
	# löst tyg under armen stramas när armen lyfts, och fållen lägger sig utanpå låren när höften böjs
	var ch := _global(_b["chest"]).basis.get_rotation_quaternion() * skel.get_bone_global_rest(_b["chest"]).basis.get_rotation_quaternion().inverse()
	var hq := _global(_b["hips"]).basis.get_rotation_quaternion() * skel.get_bone_global_rest(_b["hips"]).basis.get_rotation_quaternion().inverse()
	var amount := {"djup": 0.0}
	for s in SIDES:
		var arm := ch.inverse() * (_global(_b["farm_" + s]).origin - _global(_b["uarm_" + s]).origin).normalized()
		amount["lyft_" + s] = smoothstep(-0.35, 0.55, arm.y)
		var th := hq.inverse() * (_global(_b["shin_" + s]).origin - _global(_b["thigh_" + s]).origin).normalized()
		var rest := (skel.get_bone_global_rest(_b["shin_" + s]).origin - skel.get_bone_global_rest(_b["thigh_" + s]).origin).normalized()
		var bend := th.angle_to(rest) # samma formler som i tools/blender/sitt.py
		amount["sitt_" + s] = smoothstep(0.30, 1.80, bend); amount["djup"] = maxf(amount["djup"], smoothstep(1.40, 1.95, bend))
	for m: Array in _lift:
		if (m[0] as MeshInstance3D).visible: m[0].set_blend_shape_value(m[1], amount[m[2]])
	if robe and parts.has("jacket_robe") and parts.jacket_robe.visible: robe.step(get_process_delta_time())


# ------------------------------------------------------------------ ragdoll

func _build_ragdoll() -> void:
	var rest := {}
	for n: String in Ragdoll.BONES:
		rest[n] = skel.get_bone_global_rest(_b[n])
	_rag = Ragdoll.new()
	_rag.name = "Ragdoll"
	add_child(_rag)
	_rag.build(rest, skel.get_bone_global_rest(_b["spine"]).origin, skel.get_bone_global_rest(_b["neck"]).origin,
		{"L": (_foot["L"] as Transform3D).origin, "R": (_foot["R"] as Transform3D).origin}, rider.field, rider.t)
	_rag.slammed.connect(rider.slammed.emit)
	rider.ragdoll = _rag


func _start_ragdoll() -> void:
	var keep := _rot.duplicate()
	if not _curve.is_empty(): # fysiken har en rak bräda: fötterna börjar där, bilden glider över
		_foot = _foot_rest.duplicate()
		_feet()
	# exakt den pose som syntes på senaste bilden, flyttad till fysikens läge just nu
	var g := global_transform
	g.origin += rider.global_position - rider.prev_pos.lerp(rider.global_position, Engine.get_physics_interpolation_fraction())
	var pose := {"board": g}
	for n: String in Ragdoll.BONES:
		pose[n] = g * _global(_b[n])
	var spin := Vector3.UP * (rider.bail_spin.x) + rider.air_right * rider.bail_spin.y
	var v := rider.bail_from
	var flat := Vector3(v.x, 0, v.z)
	var trip := Vector3.ZERO
	if rider.hit_wall.normal == Vector3.ZERO: # kanten hugger: fötterna bromsas och resten slungas över brädan, åt sidan om man lutade
		if rider.bail_ground: trip = Vector3.UP.cross(flat).limit_length(20.0) * rider.t.slam_trip
		if flat.length() > 0.5: trip += flat.normalized() * rider.lean * 6.0
	_rag.blend = lerpf(0.30, 0.14, smoothstep(5.0, 16.0, v.length()))
	_rag.start(pose, v, spin.limit_length(14.0), trip, rider.hit_wall)
	rider.hit_wall = Plane()
	_rot = keep
	_anim_rot = _rot.duplicate(); _anim_hips = _hips


func _end_ragdoll() -> void:
	_rag.stop()


func _ragdoll_layer(_dt: float) -> void:
	if _rag.active:
		var f := Engine.get_physics_interpolation_fraction()
		var bx := _rag.bone("board", f)
		var q := {}
		for n: String in Ragdoll.BONES:
			q[n] = _rag.rel(n, f).basis.get_rotation_quaternion()
		for j: String in ["spine", "neck", "shoulder_L", "shoulder_R", "elbow_L", "elbow_R", "hip_L", "hip_R"]:
			var d: Array = JointLimits.JOINTS[j]
			q[d[1]] = JointLimits.clamped(j, q[d[0]], q[d[1]]) # fysiken kan ge efter någon grad, bilden aldrig
		_hips = _rag.rel("hips", f).origin - _rag.slack(f)
		var rest := func(n: String) -> Quaternion: return skel.get_bone_rest(_b[n]).basis.get_rotation_quaternion()
		var spine_rel: Quaternion = ((q.hips as Quaternion).inverse() * (q.chest as Quaternion) * (rest.call("chest") as Quaternion).inverse() * (rest.call("spine") as Quaternion).inverse()).normalized()
		_set_global_rot(_b["hips"], q.hips)
		_rot[_b["spine"]] = Quaternion.IDENTITY.slerp(spine_rel, 0.5) * rest.call("spine")
		_set_global_rot(_b["chest"], q.chest)
		_rot[_b["neck"]] = rest.call("neck")
		var hn := _global(_b["neck"]).basis.get_rotation_quaternion()
		var hd: Quaternion = (q.head as Quaternion) * (rest.call("head") as Quaternion).inverse()
		_set_global_rot(_b["neck"], hn.slerp(hd, 0.5))
		_set_global_rot(_b["head"], q.head)
		for s in SIDES:
			_rot[_b["shoulder_" + s]] = rest.call("shoulder_" + s)
			_set_global_rot(_b["uarm_" + s], q["uarm_" + s])
			_set_global_rot(_b["farm_" + s], q["farm_" + s])
			_rot[_b["hand_" + s]] = (rest.call("hand_" + s) as Quaternion) * Quaternion(Vector3.RIGHT, 0.15 * sin(_rag.time * 5.0 + _b["hand_" + s]))
			var lg := Ragdoll.leg(_global(_b["thigh_" + s]).origin, _rag.ankle(s, f) - _rag.slack(f), Basis(q["thigh_" + s] as Quaternion), THIGH, SHIN)
			var sh := JointLimits.clamped("ankle_" + s, Quaternion.IDENTITY, lg[1])
			if sh.angle_to(lg[1]) > 0.001: # vristen tar emot: knäet flyttas, inte foten
				var hip := _global(_b["thigh_" + s]).origin
				var y := (_rag.ankle(s, f) - _rag.slack(f) - sh * Vector3(0, SHIN, 0) - hip).normalized()
				var x := (sh * Vector3.RIGHT - y * y.dot(sh * Vector3.RIGHT)).normalized()
				lg = [Basis(x, y, x.cross(y)).get_rotation_quaternion(), sh]
				lg[0] = (sh * JointLimits.clamped("knee_" + s, lg[0], sh).inverse() * (lg[0] as Quaternion)).normalized() # och knät böjs inte för långt för det
			lg[0] = JointLimits.clamped("hip_" + s, q.hips, lg[0]); lg[1] = JointLimits.clamped("knee_" + s, lg[0], lg[1]) # det som inte går ihop hamnar vid bindningen
			_set_global_rot(_b["thigh_" + s], lg[0])
			_set_global_rot(_b["shin_" + s], lg[1])
			_set_global_rot(_b["foot_" + s], (_foot[s] as Transform3D).basis.get_rotation_quaternion())
		var w := smoothstep(_rag.blend, 0.0, _rag.time + (f - 1.0) / 120.0) # animationen glider över i fysiken
		if w > 0.0:
			for i in _rot.size():
				_rot[i] = _rot[i].slerp(_anim_rot[i], w)
			_hips = _hips.lerp(_anim_hips, w)
			_feet()
		_rag_rot = _rot.duplicate(); _rag_hips = _hips; _rag_xf = bx
		_rag_off = bx.origin - rider.prev_pos.lerp(rider.global_position, f)
		global_transform = bx
		return
	# res sig: blanda från sista ragdollposen till animationen
	var w := smoothstep(0.45, 1.0, lerpf(maxf(rider.prev_recover, rider.recover), rider.recover, Engine.get_physics_interpolation_fraction()))
	if w > 0.0:
		for i in _rot.size():
			_rot[i] = _rot[i].slerp(_rag_rot[i], w)
		_hips = _hips.lerp(_rag_hips, w)
		var gt := global_transform
		gt.origin += _rag_off.limit_length(2.5) * w
		gt.basis = Basis(gt.basis.get_rotation_quaternion().slerp(_rag_xf.basis.get_rotation_quaternion(), w))
		global_transform = gt
		_feet()
