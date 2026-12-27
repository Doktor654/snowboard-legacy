class_name WearExtra
extends RefCounted
## Badrocken och björnfittan. De ligger i robe.glb och läses in först när någon tar på sig dem.

const MODEL := "res://assets/models/robe.glb"
const LAGER := {"robe": 0.012, "skort": 0.018, "skarp": 0.035, "krage": 0.024, "huva_in": 0.026} ## som jackan och huvan i RiderVisual.LAYER: axelremmar (0.017) går under kragen


static func wants(it: Dictionary) -> bool:
	return it.jacket.get("mesh", "") == "robe" or it.hat.get("mesh", "") == "ushanka"


## Byter ut de delar som ska synas. Anropas ur RiderVisual.apply_look innan delarna tänds.
static func fit(v: RiderVisual, it: Dictionary, show_: Array) -> void:
	if not wants(it):
		return
	if not v._b.has("kjol_0_0"): _load(v)
	if it.jacket.get("mesh", "") == "robe":
		if it.under.mesh == "hoodie": # huvan finns i rockens modell, formad efter den
			for n: String in show_.duplicate(): if n.begins_with("hoodie_"): show_.erase(n)
			show_.append("hoodie_robe")
		else: show_.append("tee_robe")
		if v.robe == null: v.robe = RobeCloth.new(v)
		v.robe.reset()
	if it.hat.mesh == "ushanka":
		var i := show_.find("gog_up") # remmen går utanpå pälsen
		if i >= 0: show_[i] = "gog_up_b" if "ushanka" in show_ else "gog_up_n"
		if "ushanka_down" in show_: # lapparna och nackstycket täcker allt hår: annars sticker lösa toppar fram ur halsen
			for n: String in show_.duplicate(): if n.begins_with("hair_"): show_.erase(n)


static func _load(v: RiderVisual) -> void:
	var root: Node3D = (load(MODEL) as PackedScene).instantiate()
	var from: Skeleton3D = root.find_children("*", "Skeleton3D")[0]
	for i in from.get_bone_count():
		var n := from.get_bone_name(i)
		if v.skel.find_bone(n) >= 0: continue
		var k := v.skel.add_bone(n)
		v.skel.set_bone_parent(k, v.skel.find_bone(from.get_bone_name(from.get_bone_parent(i))))
		v.skel.set_bone_rest(k, from.get_bone_rest(i)); v.skel.reset_bone_pose(k)
		v._b[n] = k
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		m.owner = null
		m.get_parent().remove_child(m)
		v.skel.add_child(m)
		m.skeleton = NodePath("..")
		m.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
		v.parts[String(m.name)] = m
		for i in m.get_blend_shape_count():
			var bs := String((m.mesh as ArrayMesh).get_blend_shape_name(i))
			if bs.begins_with("lyft_"): v._lift.append([m, i, bs])
		for i in m.mesh.get_surface_count():
			var n := m.mesh.surface_get_material(i).resource_name
			if not v.mats.has(n): v.mats[n] = _material(n)
			m.set_surface_override_material(i, v.mats[n])
	root.free()


static func _material(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fur.gdshader" if n == "pals" else "res://shaders/cloth.gdshader")
	if n == "marke":
		m.set_shader_parameter("use_tex", true); m.set_shader_parameter("rough", 0.32); m.set_shader_parameter("metal", 0.25)
	if n == "hatt":
		for k: Array in [["rough", 0.95], ["cloth", true], ["detail", load(RiderVisual.TEX + "v_twill.png")], ["detail_scale", 20.0], ["detail_amt", 0.6], ["rib_tex", load(RiderVisual.TEX + "v_rib.png")], ["rib_scale", 60.0], ["rib_own", 1.0], ["worn", 0.15],
				["stitch_amt", 0.4], ["wear_tex", load(RiderVisual.TEX + "wear.png")]]:
			m.set_shader_parameter(k[0], k[1])
	if n in ["robe", "skort", "skarp", "krage"]:
		var terry: Texture2D = load(RiderVisual.TEX + "v_terry.png")
		for k: Array in [["rough", 1.0], ["flutter", 0.0022], ["cloth", true], ["detail", terry], ["detail_scale", 9.0], ["detail_amt", 0.9], ["rib_tex", terry], ["rib_scale", 9.0], ["rib_own", 1.0], ["worn", 0.10],
				["stitch_amt", 0.35], ["wear_tex", load(RiderVisual.TEX + "wear.png")], ["lager", LAGER[n]]]:
			m.set_shader_parameter(k[0], k[1])
	return m


## Färger, och vad som göms när rocken är på. Anropas sist i apply_look.
static func paint(v: RiderVisual, it: Dictionary) -> void:
	if it.jacket.get("mesh", "") == "robe":
		var hoodie: bool = it.under.mesh == "hoodie"
		var col := Color(it.jacket.color)
		for n: String in ["robe", "skort", "skarp", "krage"]:
			v._print(n, it.jacket, "jacket")
			v._mat(n, "rib_tint", Color(it.jacket.get("trim", it.jacket.color)))
			v._mat(n, "stitch", col.lightened(0.2) if col.get_luminance() < 0.35 else col.darkened(0.2))
		v._mat("skarp", "lager", 0.055 if v.parts.sag.visible else LAGER.skarp) # hängbyxan buktar mer i knät
		for n: String in ["robe", "skort", "skarp", "krage"]: v._mat(n, "under", hoodie) # huvan ligger där kragen annars står
		# tröjan i halsöppningen: samma färg och tryck som den riktiga
		var inner: ShaderMaterial = (v.mats["under"] as ShaderMaterial).duplicate()
		inner.set_shader_parameter("under", false); inner.set_shader_parameter("lager", 0.0)
		v.mats["under_in"] = inner
		var hood: ShaderMaterial = inner.duplicate(); hood.set_shader_parameter("lager", LAGER.huva_in); v.mats["huva_in"] = hood
		for n: String in ["tee_robe", "hoodie_robe"]:
			for i in v.parts[n].mesh.get_surface_count(): v.parts[n].set_surface_override_material(i, v.mats[v.parts[n].mesh.surface_get_material(i).resource_name])
		if not hoodie: v._mat("under", "lager", 0.0)
		v._mat("skin", "cut_lo", 0.53 if hoodie else 0.36) # ärmen är vid: underarmen syns i den
		for n: String in ["glove", "glove_cuff"]: v._mat(n, "under", hoodie)
	if it.hat.mesh == "ushanka":
		var f: Array = it.hat.fur
		for i in 3: v._mat("pals", ["root", "mid", "tip"][i], Color(f[i]))
		v._mat("pals", "spots", 1.0 if f.size() > 3 else 0.0)
		if f.size() > 3: v._mat("pals", "spot", Color(f[3]))
		var col := Color(it.hat.color)
		v._mat("hatt", "tint", col); v._mat("hatt", "rib_tint", Color(it.hat.cord))
		v._mat("hatt", "stitch", col.lightened(0.2) if col.get_luminance() < 0.35 else col.darkened(0.25))
		v._mat("marke", "tex", Looks.art(it.hat.badge, "map"))
