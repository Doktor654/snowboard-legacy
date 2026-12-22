extends TestHarness
## Skär något plagg igenom ett annat? --shot clip:N  (N = klädset, tomt = alla)
## Ena vyn ritar det yttre lagrets djup, den andra ritar det inre lagret och tänder pixlar där det ligger
## upp till 2 cm framför det yttre. Alla poser, sju håll.
const SETS := [
	["hoodie+jacka+handskar", {"under": 5, "jacket": 0, "gloves": 1, "buff": 1}], ["tee+jacka+vantar", {"under": 0, "jacket": 2, "gloves": 4, "buff": 0}],
	["hoodie+bara händer", {"under": 7, "jacket": 6, "gloves": 0, "buff": 1}], ["tee+handskar", {"under": 1, "jacket": 6, "gloves": 2, "buff": 1}]]
const PAIRS := {"hud": [["arms", "bust", "face"], ["tee", "hoodie", "jacket", "pants", "gloves", "mittens", "buff", "boots"]],
	"tröja": [["tee", "hoodie"], ["jacket"]], "byxa": [["pants"], ["tee", "hoodie", "jacket"]], "känga": [["boots"], ["pants"]], "buff": [["buff"], ["tee", "hoodie", "jacket"]]}
const N := 6
const W := 400
const DBG := "\n	float dbg_d = -VERTEX.z - 7.0; vec3 dbg_e = vec3(max(dbg_d, 0.002), 0.0, 0.0);\n	if (dbg_mode == 1) { float o = texture(dbg_outer, SCREEN_UV).r; dbg_e = vec3((o > 0.001 && o - dbg_d > 0.003 && o - dbg_d < 0.02) ? 1.0 : 0.0); }\n	ALBEDO = vec3(0.0); EMISSION = dbg_e; SPECULAR = 0.0; ROUGHNESS = 1.0; METALLIC = 0.0;\n"
var vp: Array[SubViewport] = []
var cams: Array[Camera3D] = []
var made: Array[RiderVisual] = []
var cache := {}

func dbg_shader(s: Shader) -> Shader:
	if not cache.has(s):
		var c := s.code; var i := c.rfind("}"); var n := Shader.new(); var h := c.find("void ")
		n.code = c.substr(0, h) + "uniform int dbg_mode = 0;\nuniform sampler2D dbg_outer : filter_nearest, repeat_disable;\n" + c.substr(h, i - h) + DBG + "}\n"
		cache[s] = n
	return cache[s]

func spawn(poses: Array, look: Dictionary, dbg: bool) -> void:
	for v in made: v.queue_free()
	made.clear()
	for i in poses.size():
		var v := RiderVisual.new(); v.force_pose = poses[i]; add_child(v); v.apply_look(Looks.DEFAULT.merged(look, true)); v.position.z = (i - (N - 1) * 0.5) * -2.2; made.append(v)
	for k in 8: await get_tree().process_frame
	for v in made:
		v.set_process(false)
		if dbg:
			for m: ShaderMaterial in v.mats.values(): m.shader = dbg_shader(m.shader); m.set_shader_parameter("dbg_outer", vp[0].get_texture())

func turn(k: int) -> void: # sex håll runt om och ett uppifrån
	for v in made:
		var q := Quaternion(Vector3.UP, k * TAU / 6.0) if k < 6 else Quaternion(Vector3(0, 0, 1), -1.1)
		v.basis = Basis(q); v.position.y = 0.0 if k < 6 else 0.25

func drawn() -> void: # flyttningar når bilden först vid nästa ruta
	await get_tree().process_frame; await RenderingServer.frame_post_draw

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	for i in 2:
		var s := SubViewport.new(); s.size = Vector2i(N * W, W); s.use_hdr_2d = true; s.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(s); vp.append(s)
		var c := Camera3D.new(); s.add_child(c); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 2.2; c.look_at_from_position(Vector3(8, 0.85, 0), Vector3(0, 0.85, 0)); c.cull_mask = 1 << (10 + i); c.near = 0.1; c.far = 20.0; cams.append(c)
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; c.environment = e
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/poses.json")).poses.keys()
	var hits: Array = []; var tot := {}
	var pick: Array = range(SETS.size()) if part == "" else [int(part)]
	for si: int in pick:
		for b in ceili(names.size() / float(N)):
			var ps := names.slice(b * N, b * N + N)
			await spawn(ps, SETS[si][1], true)
			for pn: String in PAIRS:
				var any := false
				for v in made:
					for n: String in v.parts:
						var m: MeshInstance3D = v.parts[n]; var r := 0 if n in PAIRS[pn][1] else (1 if n in PAIRS[pn][0] else -1)
						m.layers = 0 if r < 0 else 1 << (10 + r)
						if r == 1 and m.visible: any = true
						if r >= 0:
							for i in m.mesh.get_surface_count(): (m.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("dbg_mode", r)
				if not any: continue
				for k in 7:
					turn(k); await drawn()
					var im := vp[1].get_texture().get_image(); im.convert(Image.FORMAT_L8)
					for i in ps.size():
						var c := im.get_region(Rect2i(i * W, 0, W, W)).get_data(); var cnt := c.size() - c.count(0)
						tot[pn] = int(tot.get(pn, 0)) + cnt
						if cnt > 25: hits.append([cnt, si, ps[i], pn, k, im.get_region(Rect2i(i * W, 0, W, W))])
	hits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("  poser %d  summa %s" % [names.size(), tot])
	var sum := {}
	for h: Array in hits: var key := "%s | %s" % [SETS[h[1]][0], h[3]]; sum[key] = sum.get(key, []) + ["%s/%d:%d" % [h[2], h[4], h[0]]]
	for k: String in sum: print("  %s (%d)  %s" % [k, sum[k].size(), ", ".join(sum[k].slice(0, 8))])
	# de värsta i vanlig bild, med felet i rosa bredvid
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 52, 0); sun.light_energy = 1.4; add_child(sun)
	cams[1].environment.background_color = Color("8f9aa5"); cams[1].environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; cams[1].environment.ambient_light_color = Color("a8b8d8"); cams[1].environment.ambient_light_energy = 0.7; vp[1].use_hdr_2d = false; cams[1].cull_mask = 0xFFFFF
	var seen := {}; var sheet := Image.create(W * 6, W * 4, false, Image.FORMAT_RGB8); var j := 0
	for h: Array in hits:
		var key := "%d%s%s" % [h[1], h[2], h[3]]
		if seen.has(key) or j >= 24: continue
		seen[key] = true; await spawn([h[2]], SETS[h[1]][1], false); turn(h[4]); await drawn()
		var im := vp[1].get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im = im.get_region(Rect2i(0, 0, W, W))
		for y in W:
			for x in W:
				if h[5].get_pixel(x, y).r > 0.5 and (x + y) % 2 == 0: im.set_pixel(x, y, Color.MAGENTA)
		sheet.blit_rect(im, Rect2i(0, 0, W, W), Vector2i((j % 6) * W, (j / 6) * W)); print("  ruta %d: %s %s %s håll %d (%d)" % [j, SETS[h[1]][0], h[2], h[3], h[4], h[0]]); j += 1
	sheet.save_png("res://shots/clip%s.png" % part)
