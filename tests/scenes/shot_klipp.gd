extends TestHarness
## Sticker något plagg igenom ett annat? Mäter alla plagg mot varandra i alla poser, i åkning, hopp, grabs, butters och bail.
##   --shot klipp:spela      spelar in riktiga ögonblick ur spelet -> tests/klipp_poser.json
##   --shot klipp:3          mäter klädset 3 -> shots/klipp_3.json och klipp_3.png (de värsta)
##   --shot klipp:matriser   skriver benens läge i alla poser -> shots/blender/poser_alla.json, som tools/blender/sitt.py väljer ur
##   --shot klipp:bild       ritar fallen i shots/klipp_fall.json i vanlig bild -> shots/klipp_fall_N.png
## Så mäts det: ena vyn ritar det yttre lagrets djup, den andra tänder pixlar där det inre lagret ligger 0.5-20 mm framför utsidan av det yttre och syns.
## Avståndet är det riktiga, men det räknas bara om det syns efter lagerordningen (lager i cloth.gdshader).
const TOPS := ["tee", "hoodie", "jacket"]
const NECK := ["buff", "tube", "bala", "robber"]
## namn: [inre, yttre]
## namn: [inre, yttre, del av inre, del av yttre]   1 = bara bål, 2 = bara ärm, 0 = allt
const PAIRS := {"byxa genom tröja/jacka": [["pants", "sag"], ["tee", "hoodie", "jacket"], 0, 1], "kalsong genom plagg": [["boxers"], ["tee", "hoodie", "jacket", "sag"], 0, 1],
	"jacka genom huva": [["jacket"], ["hoodie"], 1, 0], "tröja genom jacka": [["tee"], ["jacket"], 0, 1], "handske genom ärm": [["gloves", "mittens"], ["hoodie", "jacket"], 0, 2],
	"hud genom tröja/jacka": [["arms", "bust"], ["tee", "hoodie", "jacket"], 0, 0], "hud genom byxa": [["arms", "bust"], ["pants", "sag"], 0, 0], "hud genom handske/buff": [["arms", "bust"], ["gloves", "mittens", "buff", "tube", "bala", "robber"], 0, 0],
	"känga genom byxa": [["boots"], ["pants", "sag"], 0, 0], "ansikte genom tyg": [["face"], ["buff", "tube", "bala", "robber"], 0, 0], "skägg genom tyg": [["beard"], ["buff", "tube", "bala", "robber"], 0, 0],
	"hår genom huva": [["hair"], ["bala", "robber"], 0, 0], "buff genom krage": [["buff", "tube", "bala", "robber"], ["tee", "hoodie", "jacket"], 0, 1]}
## under, jacka, byxa, passform, vantar, buff, hår, skägg, mössa. Tillsammans täcker de alla nät mot alla de kan möta.
const K := ["under", "jacket", "pants", "pantsfit", "gloves", "buff", "hair", "beard", "hat"]
const SETS := [[2, 6, 0, 0, 0, 0, 10, 4, 0], [0, 6, 7, 0, 1, 1, 5, 4, 1], [1, 6, 10, 0, 4, 3, 13, 3, 0], [8, 6, 6, 0, 0, 1, 10, 4, 0], [10, 6, 0, 0, 2, 2, 12, 4, 0], [7, 6, 12, 0, 5, 4, 10, 2, 0],
	[2, 6, 1, 1, 1, 6, 10, 3, 0], [1, 6, 7, 1, 0, 5, 9, 4, 0], [8, 6, 10, 1, 4, 3, 5, 4, 0], [7, 6, 14, 1, 1, 1, 10, 4, 1],
	[0, 3, 0, 0, 1, 1, 10, 4, 0], [1, 0, 7, 0, 4, 3, 13, 4, 0], [2, 1, 10, 0, 0, 2, 12, 4, 0], [9, 5, 6, 0, 5, 6, 10, 4, 0], [11, 2, 1, 0, 2, 5, 6, 4, 0], [7, 4, 7, 0, 1, 1, 7, 4, 0],
	[0, 3, 7, 1, 4, 2, 10, 4, 0], [7, 0, 0, 1, 1, 4, 11, 4, 0], [10, 1, 10, 1, 0, 3, 13, 4, 0],
	[14, 15, 0, 0, 1, 0, 1, 4, 21], [19, 18, 7, 1, 0, 0, 9, 4, 22]] ## sist: badrock med t-shirt och med huvtröja
const N := 8
const W := 360
const SIZE := 2.0
const DBG := "\n	float dbg_v = 1.6 * (1.0 - UV.y); bool dbg_sleeve = dbg_v > 0.0 && dbg_v < 0.62; if ((dbg_part == 1 && dbg_sleeve) || (dbg_part == 2 && !dbg_sleeve)) { discard; }\n	float dbg_b = -VERTEX.z - 7.0; float dbg_d = dbg_b + dbg_l; vec3 dbg_e = vec3(max(dbg_d, 0.003), max(dbg_b, 0.0), 0.0);\n	if (dbg_mode == 1) { vec2 o = texture(dbg_outer, SCREEN_UV).rg; dbg_e = vec3((o.r > 0.0025 && o.r - dbg_d > 0.0005 && o.r - dbg_d < 0.02 && o.g - dbg_b > 0.0) ? 1.0 : 0.0); } else if (!FRONT_FACING) { dbg_e = vec3(0.001, 0.0, 0.0); }\n	ALBEDO = vec3(0.0); EMISSION = dbg_e; SPECULAR = 0.0; ROUGHNESS = 1.0; METALLIC = 0.0;\n"
const FILE := "res://tests/klipp_poser.json"
var vp: Array[SubViewport] = []
var cams: Array[Camera3D] = []
var made: Array[RiderVisual] = []
var cache := {}
var poses: Array = [] ## [namn, vinklar, höft]


static func look_of(i: int) -> Dictionary:
	var d := {"haircol": 3, "goggles": 0}
	for j in K.size(): d[K[j]] = SETS[i][j]
	return Looks.DEFAULT.merged(d, true)


func dbg_shader(s: Shader) -> Shader:
	if not cache.has(s):
		var c := s.code; var i := c.rfind("}"); var n := Shader.new(); var h := c.find("void ")
		n.code = c.substr(0, h) + "uniform int dbg_mode = 0;\nuniform int dbg_part = 0;\nuniform float dbg_l = 0.0;\nuniform sampler2D dbg_outer : filter_nearest, repeat_disable;\n" + c.substr(h, i - h) + DBG + "}\n"
		cache[s] = n
	return cache[s]


# ------------------------------------------------------------------ poser

var _rec: Array = []
func snap(n: String) -> void:
	var v: RiderVisual = main.vis; var r: Array = []
	for i in v.skel.get_bone_count():
		var q := v.skel.get_bone_pose_rotation(i)
		for x: float in [q.x, q.y, q.z, q.w]: r.append(snappedf(x, 0.0001))
	var h := v._hips; _rec.append([n, r, [snappedf(h.x, 0.0001), snappedf(h.y, 0.0001), snappedf(h.z, 0.0001)]])


func kicker() -> SnowField.Kicker:
	var k: SnowField.Kicker = main.field.kickers[0]
	for q: SnowField.Kicker in main.field.kickers: if q.lip > 120.0 and q.width > k.width: k = q
	return k


func film(n: String, count: int, dt: float) -> void:
	for i in count: await secs(dt); await get_tree().process_frame; snap("%s %d" % [n, i])


func record() -> void:
	main.panel.visible = false
	await at(60, -6, 17.0); left(0.9); await film("sväng höger", 2, 0.35); left(-1.0); await film("sväng vänster", 3, 0.3); left(0, 1.0); await film("broms", 3, 0.2); left(0, -1.0); await film("tuck", 2, 0.3)
	for s: float in [-1.0, 1.0]: # ladda och vrid upp
		await at(60, -6, 14.0); button(JOY_BUTTON_A, true); await secs(0.4); left(s); await film("ladda", 3, 0.22); left(0)
	var k := kicker(); var g := 0
	for r: Array in [[-1, 0, 1], [1, 0, -1], [0, -1, 1], [0, 1, -1], [-0.7, -0.7, 1], [0.7, -0.7, -1], [-0.7, 0.7, 1], [0.7, 0.7, 1]]: # hopp med alla grabs, tweak och spin
		await at(k.lip - 26.0, k.x, 17.0, g % 3 == 2); button(JOY_BUTTON_A, true); await until(func() -> bool: return -rider.global_position.z > k.lip - 1.0, 4.0); button(JOY_BUTTON_A, false); left(0.8 if g % 2 else 0.0)
		await secs(0.15); right(r[0], r[1]); await secs(0.3); axis(JOY_AXIS_TRIGGER_RIGHT if r[2] > 0 else JOY_AXIS_TRIGGER_LEFT, 1.0); await film("grab%d" % g, 2, 0.2); right(0); axis(JOY_AXIS_TRIGGER_RIGHT, 0); axis(JOY_AXIS_TRIGGER_LEFT, 0); left(0); await film("släpp%d" % g, 1, 0.2)
		await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4.0); await film("landning%d" % g, 1, 0.1); g += 1
	for t: int in [JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT]:
		for s: float in [1.0, -1.0]: await at(62, 0, 10.0); trig(t as JoyAxis, 1.0); await secs(0.4); left(s); await film("butter", 3, 0.25)
	for s: Array in [[330.0, 3.0, 17.0], [120.0, 0.0, 12.0]]:
		await at(s[0], s[1], s[2]); await secs(0.2); rider.do_bail("Test"); await film("bail", 7, 0.3)
		await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 6.0); await film("res sig", 4, 0.12)
	neutral()
	FileAccess.open(FILE, FileAccess.WRITE).store_string(JSON.stringify(_rec)); print("  %d ögonblick" % _rec.size())


func gather() -> void:
	var probe := RiderVisual.new(); add_child(probe); probe.set_process(false)
	for n: String in RiderVisual._lib:
		var src: Array = RiderVisual._lib[n]
		probe._w.clear(); probe.force_pose = n; probe.force_flex = Vector2(-1.0 if n in ["nose_press", "tail_press_sw"] else 1.0, 1.0 if "_press" in n else 0.0); probe._base.clear()
		probe._process(0.016); poses.append([n, probe._rot.duplicate(), probe._hips])
	for e: Array in JSON.parse_string(FileAccess.get_file_as_string(FILE)):
		var r: Array[Quaternion] = []
		for i in probe._rot.size(): r.append(Quaternion(e[1][i * 4], e[1][i * 4 + 1], e[1][i * 4 + 2], e[1][i * 4 + 3]).normalized())
		poses.append([e[0], r, Vector3(e[2][0], e[2][1], e[2][2])])
	probe.queue_free()


func matrices() -> void:
	var v := RiderVisual.new(); v.force_pose = "ride"; add_child(v); v.set_process(false); var out := {}
	for i in poses.size():
		pose(v, poses[i]); var d := {}
		for b in v.skel.get_bone_count():
			var m := v.skel.get_bone_global_pose(b) * v.skel.get_bone_global_rest(b).affine_inverse(); var r: Array = []
			for k: Vector3 in [m.basis.x, m.basis.y, m.basis.z, m.origin]: for x: float in [k.x, k.y, k.z]: r.append(snappedf(x, 0.0001))
			d[v.skel.get_bone_name(b)] = r
		out["%d %s" % [i, poses[i][0]]] = d
	FileAccess.open("res://shots/blender/poser_alla.json", FileAccess.WRITE).store_string(JSON.stringify(out)); v.queue_free()


static func pose(v: RiderVisual, p: Array) -> void:
	v._rot.assign(p[1]); v._hips = p[2]; v._commit()


# ------------------------------------------------------------------ mätning

func spawn(n: int, look: Dictionary, dbg: bool) -> void:
	for v in made: v.queue_free()
	made.clear()
	for i in n:
		var v := RiderVisual.new(); v.force_pose = "ride"; add_child(v); v.apply_look(look); v.set_process(false); made.append(v); v.position.z = (i - (N - 1) * 0.5) * -SIZE
		for m: String in v.parts.keys():
			if not v.parts[m].visible or m in ["Board", "Bindings"]: v.parts[m].visible = false
		if dbg:
			for m: ShaderMaterial in v.mats.values(): m.shader = dbg_shader(m.shader); m.set_shader_parameter("dbg_outer", vp[0].get_texture()); var l: Variant = m.get_shader_parameter("lager"); m.set_shader_parameter("dbg_l", l if l != null else 0.0)
	await get_tree().process_frame


func turn(k: int) -> void: # sex håll runt om, ett snett uppifrån och ett snett underifrån
	for v in made:
		v.basis = Basis(Quaternion(Vector3.UP, k * TAU / 6.0) if k < 6 else Quaternion(Vector3(0, 0, 1), -1.1 if k == 6 else 0.7) * Quaternion(Vector3.UP, 0.0 if k == 6 else PI)); v.position.y = [0.0, 0.25, -0.1][maxi(k - 5, 0)]


func drawn() -> void:
	await get_tree().process_frame; await RenderingServer.frame_post_draw


func run() -> void:
	if part == "spela": await record(); return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	gather()
	if part == "matriser": matrices(); return
	for i in 2:
		var s := SubViewport.new(); s.size = Vector2i(N * W, W); s.use_hdr_2d = i == 0; s.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(s); vp.append(s)
		var c := Camera3D.new(); s.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = SIZE; c.look_at_from_position(Vector3(8, 0.85, 0), Vector3(0, 0.85, 0)); c.cull_mask = 1 << (10 + i); c.near = 0.1; c.far = 20.0; cams.append(c)
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; c.environment = e
	if part.begins_with("bild"): await pictures(); return
	await measure(int(part))


func measure(si: int) -> void:
	await spawn(N, look_of(si), true)
	var act := {}
	for pn: String in PAIRS:
		var a := [false, false]
		for n: String in made[0].parts:
			if made[0].parts[n].visible:
				for j in 2: if n.get_slice("_", 0) in PAIRS[pn][j]: a[j] = true
		if a[0] and a[1]: act[pn] = [0, 0, 0] # bildpunkter, fall över 25, värsta
	var hits: Array = []
	for b in ceili(poses.size() / float(N)):
		for i in N: pose(made[i], poses[mini(b * N + i, poses.size() - 1)])
		for pn: String in act:
			for v in made:
				for n: String in v.parts:
					var m: MeshInstance3D = v.parts[n]; var k := n.get_slice("_", 0); var r := 0 if k in PAIRS[pn][1] else (1 if k in PAIRS[pn][0] else -1)
					m.layers = 0 if r < 0 else 1 << (10 + r)
					if r >= 0:
						for i in m.mesh.get_surface_count(): (m.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("dbg_mode", r); (m.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("dbg_part", PAIRS[pn][3 if r == 0 else 2])
			for k in 8:
				turn(k); await drawn()
				var im := vp[1].get_texture().get_image(); im.convert(Image.FORMAT_L8)
				for i in N:
					if b * N + i >= poses.size(): continue
					var c := im.get_region(Rect2i(i * W, 0, W, W)).get_data(); var cnt := c.size() - c.count(0)
					act[pn][0] += cnt; act[pn][2] = maxi(act[pn][2], cnt)
					if cnt > 25:
						act[pn][1] += 1; var x := 0; var y := 0; var seen := 0 # var felet sitter, för närbilden
						for j in range(0, c.size(), 3): if c[j] > 127: x += j % W; y += j / W; seen += 1
						hits.append([cnt, si, b * N + i, pn, k, poses[b * N + i][0], x / maxi(seen, 1), y / maxi(seen, 1)])
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("  set %d  poser %d  %s" % [si, poses.size(), look_of(si)])
	for pn: String in act:
		var w: Array = hits.filter(func(h: Array) -> bool: return h[3] == pn).slice(0, 6).map(func(h: Array) -> String: return "%s/%d:%d" % [h[5], h[4], h[0]])
		print("  %-24s punkter %7d  fall %4d  värsta %5d  %s" % [pn, act[pn][0], act[pn][1], act[pn][2], ", ".join(w)])
	var keep: Array = []
	for pn: String in act: keep += hits.filter(func(h: Array) -> bool: return h[3] == pn).slice(0, 60)
	FileAccess.open("res://shots/klipp_%d.json" % si, FileAccess.WRITE).store_string(JSON.stringify({"set": si, "tot": act, "hits": keep}))


## Fall ur mätningen i vanlig bild, nära. klipp_fall.json = lista av [punkter, set, pose, par, håll, namn, x, y]
func pictures() -> void:
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 52, 0); sun.light_energy = 1.4; add_child(sun)
	var e := cams[1].environment; e.background_color = Color("8f9aa5"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a8b8d8"); e.ambient_light_energy = 0.7
	cams[1].cull_mask = 0xFFFFF; vp[1].size = Vector2i(480, 480); vp[1].msaa_3d = Viewport.MSAA_4X
	var j := 0
	for h: Array in JSON.parse_string(FileAccess.get_file_as_string("res://shots/klipp_fall.json")):
		await spawn(1, look_of(h[1]), false); made[0].position.z = 0; pose(made[0], poses[h[2]]); turn(h[4])
		var c := Vector3(8, 0.85 + (0.5 - h[7] / W) * SIZE, (0.5 - h[6] / W) * SIZE); cams[1].size = 0.62
		if h.size() > 8: c = made[0].skel.global_transform * made[0].skel.get_bone_global_pose(made[0]._b[h[8]]) * Vector3(0, 0.03, 0); c.x = 8.0; cams[1].size = h[9] # ett visst ben i stället
		cams[1].look_at_from_position(c, c * Vector3(0, 1, 1)); await drawn(); await drawn()
		vp[1].get_texture().get_image().save_png("res://shots/klipp_fall_%d.png" % j); j += 1
