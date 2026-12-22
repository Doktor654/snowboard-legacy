extends TestHarness
## Åkare på rad med olika val, fram och bak. --shot val:<kategori> (val:kal = måttrutor, val:hat+1 = andra passformen)
## Handskar får dessutom närbild på vänster och höger handrygg (l, r), bågar en bild från sidan (s)
func run() -> void:
	main.queue_free()
	await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("b8c4dc"); env.environment.ambient_light_energy = 0.9
	root.add_child(env)
	var suns: Array[DirectionalLight3D] = []
	for a: float in [52.0, -128.0]:
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, a, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.4; root.add_child(sun); suns.append(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 20; cam.make_current()
	var cat := part.get_slice("+", 0)
	var sets: Array[Dictionary] = []
	var clean := {"jacket": 6, "hat": 0, "goggles": 0, "gloves": 0, "buff": 0}
	if cat == "kal":
		sets = [{"jacket": 6}, {}, {"jacket": 6, "under": 0, "hat": 6, "gloves": 4}]
	else:
		for i in Looks.ITEMS[cat].size():
			var d := clean.duplicate()
			if cat == "frame": d.goggles = 1; d.lens = i
			if cat == "gloves": d.under = 0
			if cat == "pants": d.under = 0
			if cat == "boxers": d.pantsfit = 1; d.pants = i; d.under = [0, 7, 1, 8, 4, 10][i]; d.jacket = [6, 6, 6, 1, 6, 0][i]
			if "+sag" in part: d.pantsfit = 1
			d.hair = [0, 1, 6, 7, 5, 9, 2, 12, 13, 3, 4, 11, 8][i % 13]; d.skin = i % 6; d.haircol = i % 7; d.face = i % 5
			d[cat] = i
			if "+1" in part: d.hatfit = 1
			if Looks.item(cat, d).get("mesh", "x") != "" and Looks.item(cat, d).get("color", "x") != "": sets.append(d)
	var all: Array[RiderVisual] = []
	for i in sets.size():
		var v := RiderVisual.new(); v.force_pose = "idle"; root.add_child(v); v.apply_look(Looks.DEFAULT.merged(sets[i], true)); v.position.z = -i * 1.3
		if cat == "kal":
			var k := "res://assets/textures/wear/kal_%s.png"
			for a: Array in [["under", "cloth"], ["jacket", "cloth"], ["pants", "pants"], ["beanie", "hat"], ["cap", "hat"], ["glove", "glove"], ["frame", "frame"], ["strap", "strap"]]:
				v._mat(a[0], "map_tex", load(k % a[1])); v._mat(a[0], "map_rect", Looks.MAP[{"beanie": "hat", "cap": "hat"}.get(a[0], a[0])]); v._mat(a[0], "rect_a", Vector4.ZERO); v._mat(a[0], "rect_b", Vector4.ZERO)
		all.append(v)
	await secs(0.3)
	var hi := {"board": 0.12, "gloves": 0.95, "pants": 0.55, "boxers": 0.88, "hat": 1.62, "frame": 1.62}.get(cat, 1.15) as float
	var span := {"board": 1.75, "gloves": 1.5, "pants": 1.3, "boxers": 0.8, "hat": 0.42, "frame": 0.36}.get(cat, 1.35) as float
	for i in all.size():
		for o in all: o.visible = o == all[i]
		var c := all[i].position + Vector3(0, hi, 0)
		if hi > 1.5: c = all[i].skel.global_transform * all[i].skel.get_bone_global_pose(all[i]._b["head"]) * Vector3(0, 0.09 if cat == "hat" else 0.06, 0)
		if cat == "gloves":
			suns[0].visible = true; suns[1].visible = true
			for sd: String in ["L", "R"]:
				var h := all[i].skel.global_transform * all[i].skel.get_bone_global_pose(all[i]._b["hand_" + sd])
				var g := h * Vector3(0, 0.07, 0)
				cam.look_at_from_position(g - h.basis.z * 0.75, g, h.basis.y); await secs(0.04); await shot("val_gloves_%d%s" % [i, sd.to_lower()])
		if cat == "frame":
			suns[0].visible = true; suns[1].visible = false
			cam.look_at_from_position(c + Vector3(0.25, 0.1, -1).normalized() * 1.02, c); await secs(0.04); await shot("val_frame_%ds" % i)
		var ds := span / 2.0 / tan(deg_to_rad(10.0))
		if cat == "board": all[i].rotation = Vector3.ZERO
		for d: Array in ([["f", Vector3(1, 1.1, 0)], ["b", Vector3(0.6, -1, 0)]] if cat == "board" else [["f", Vector3(1, 0.12, -0.25)], ["b", Vector3(-1, 0.16, 0.25)]]):
			suns[0].visible = d[0] == "f"; suns[1].visible = d[0] == "b"
			cam.look_at_from_position(c + (d[1] as Vector3).normalized() * ds, c); await secs(0.04); await shot("val_%s_%d%s" % [part, i, d[0]])
