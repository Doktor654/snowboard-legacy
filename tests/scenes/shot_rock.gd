extends TestHarness
## Badrock och björnfitta. --shot rock:ark (alla rockar: fram, snett, bak) | rock:poser+<fil> (poser i studio) | rock:hatt (alla mössor, flikar uppe och nere)
## rock:har (alla frisyrer under mössan) | rock:nara+<n> | i spelet: rock:carve, rock:grab, rock:euro, rock:plant, rock:bail, rock:butter
const BG := Color("8f9aa5")
var vp: SubViewport
var cam: Camera3D
var sun: DirectionalLight3D
var v: RiderVisual


static func id(cat: String, n: String) -> int:
	var i: int = Looks.ITEMS[cat].find_custom(func(d: Dictionary) -> bool: return d.name == n); assert(i >= 0, n); return i


static func robes() -> Array:
	return range(Looks.ITEMS.jacket.size()).filter(func(i: int) -> bool: return Looks.ITEMS.jacket[i].get("mesh", "") == "robe")


static func hats() -> Array:
	return range(Looks.ITEMS.hat.size()).filter(func(i: int) -> bool: return Looks.ITEMS.hat[i].mesh == "ushanka")


func studio(size: Vector2i) -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	vp = SubViewport.new(); vp.size = size; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = BG; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("b8c4dc"); env.ambient_light_energy = 0.8
	sun = DirectionalLight3D.new(); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.1; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 14.0; vp.add_child(sun)
	cam = Camera3D.new(); vp.add_child(cam); cam.environment = env; cam.make_current()
	v = RiderVisual.new(); v.force_pose = "idle"; vp.add_child(v); await get_tree().process_frame


func snap_() -> Image:
	await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); return im


func board(on: bool) -> void:
	for n in ["Board", "Bindings"]: v.parts[n].visible = on


## rows = [[{val}, pose, [vinklar]]], alla i samma ruta
func sheet(file: String, rows: Array, w: int, h: int, aim: Vector3, size: float, brada := true, tilt := 0.06) -> void:
	await studio(Vector2i(w, h)); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = size
	var cols := 0
	for r: Array in rows: cols = maxi(cols, r[2].size())
	var out := Image.create(cols * w, rows.size() * h, false, Image.FORMAT_RGB8); out.fill(BG)
	for i in rows.size():
		v.force_pose = rows[i][1]; v._w.clear(); v._base.clear(); v.apply_look(Looks.DEFAULT.merged(rows[i][0], true)); board(brada); await secs(0.6)
		for k in rows[i][2].size():
			var a: float = rows[i][2][k]; var d := Vector3(cos(a), tilt, sin(a)) # 0 = rakt framifrån (åkaren tittar längs +x)
			cam.look_at_from_position(aim + d * 6.0, aim); sun.global_basis = cam.global_basis * Basis.from_euler(Vector3(-0.65, 0.6, 0))
			out.blit_rect(await snap_(), Rect2i(0, 0, w, h), Vector2i(k * w, i * h))
	out.save_png("res://shots/%s.png" % file); print("  ", file)


const LOOK := [{"under": 13, "pants": 9, "hair": 1, "goggles": 0, "gloves": 0, "hat": 0}, {"under": 20, "pants": 6, "hair": 6, "face": 1, "goggles": 0, "gloves": 0, "hat": 0}, {"under": 14, "pants": 7, "hair": 9, "face": 3, "skin": 2, "goggles": 0, "gloves": 0, "hat": 0}, {"under": 28, "pants": 11, "pantsfit": 1, "hair": 7, "face": 4, "skin": 4, "goggles": 0, "gloves": 0, "hat": 0}]


func before() -> void:
	if part.begins_with("plant"): main.course_id = "berget"
	Game.data.goofy = not part.ends_with("r")


# ------------------------------------------------------------------ i spelet. Slutar delen på r åker den regular

var gcam: Camera3D
var _off := Vector3.ZERO

func _process(_dt: float) -> void:
	if _off == Vector3.ZERO: return
	var sk: Skeleton3D = main.vis.skel
	var p: Vector3 = (main.vis.global_position + sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin) * 0.5
	gcam.look_at_from_position(p + _off, p)


func take(n: String, off: Vector3, world := false) -> void:
	gcam.current = true; main.hud.visible = false; _off = off if world else Basis(Vector3.UP, rider.heading) * off
	await get_tree().process_frame; await get_tree().process_frame; await shot("rock_" + part.replace("+", "_") + "_" + n); _off = Vector3.ZERO


func ingame(p: String, i: int) -> void:
	DisplayServer.window_set_size(Vector2i(1280, 800)); main.panel.visible = false; main.rivals.visible = false
	gcam = Camera3D.new(); main.add_child(gcam); gcam.fov = 32.0; process_priority = 100
	main.vis.apply_look(Looks.DEFAULT.merged((LOOK[i % 4] as Dictionary).merged({"jacket": robes()[i % 4], "hat": hats()[i % 3], "hatfit": [1, 0, 1, 0][i % 4], "gloves": [1, 0, 4, 0][i % 4]}, true), true))
	match p:
		"carve":
			for x: float in [1.0, -1.0]:
				await at(60, -6.0 * x, 17.0); left(0.95 * x); await secs(0.8); await take("fram" if x > 0 else "bak", Vector3(2.6 * x, 0.7, -4.0)); await take("fram2" if x > 0 else "bak2", Vector3(-2.4 * x, 1.1, 4.0)); left(0)
		"grab":
			var g := {"nose": Vector2(0, -1), "tail": Vector2(0, 1), "melon": Vector2(-1, 0), "indy": Vector2(1, 0)}
			for n: String in g:
				await at(stora.s0 - 14.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
				right(g[n].x, g[n].y); await secs(0.55); await take(n, Vector3(3.6, 0.2, -2.4)); right(0, 0)
		"euro":
			for x: float in [1.0, -1.0]:
				await at(60, -6.0 * x, 17.0); button(JOY_BUTTON_RIGHT_SHOULDER, true); left(x); await secs(0.75)
				await take("euro" if x > 0 else "lay", Vector3(1.6 * x, 0.9, -4.2)); await take("euro2" if x > 0 else "lay2", Vector3(-1.2 * x, 1.3, 4.2)); button(JOY_BUTTON_RIGHT_SHOULDER, false); left(0)
		"plant":
			var f: SnowField = main.field; var g: SnowField.Gully
			for o in f.shapes: if o is SnowField.Gully: g = o
			for sd: float in [1.0, -1.0]:
				var yaw := deg_to_rad(-48.0 * sd); rider.place(Vector3(f.center(640) + g.mid(640), 0, -640), yaw); rider.waiting = false; rider.velocity = RiderBody.yaw_dir(yaw) * 18.0
				button(JOY_BUTTON_RIGHT_SHOULDER, true); await until(func() -> bool: return rider.plant > 0.0, 4.0)
				await secs(0.12); await take("a%d" % int(sd), Vector3(-3.6 * sd, 1.0, -3.4), true); await secs(0.2); await take("b%d" % int(sd), Vector3(-3.6 * sd, 1.0, -3.4), true); button(JOY_BUTTON_RIGHT_SHOULDER, false); await secs(1.2)
		"bail":
			await at(330, 3, 17.0); await secs(0.2); rider.do_bail("Test")
			for k in 5: await secs(0.3); await take(str(k), Vector3(3.4, 1.2, -2.4))
		"butter":
			for t: int in [JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT]:
				await at(62, 0, 10.0); trig(t as JoyAxis, 1.0); await secs(0.4); left(1.0); await secs(0.5); await take("h" if t == JOY_AXIS_TRIGGER_RIGHT else "v", Vector3(3.4, 0.8, -2.6)); trig(t as JoyAxis, 0.0); left(0)


func run() -> void:
	var p := part.get_slice("+", 0); var arg := part.get_slice("+", 1) if "+" in part else ""
	if p in ["carve", "grab", "euro", "plant", "bail", "butter"]: await ingame(p, int(arg)); return
	match p:
		"ark":
			var rows := []
			for i in robes().size(): rows.append([(LOOK[i % 4] as Dictionary).merged({"jacket": robes()[i]}, true), "idle", [0.0, 0.75, PI]])
			await sheet("rock_ark", rows, 480, 640, Vector3(0, 0.88, 0), 1.86, false)
		"poser":
			var rows := []; var names: Array = arg.split(",") if arg != "" else ["ride", "crouch", "deep_toe", "deep_heel", "grab_indy", "grab_method", "stoked"]
			for i in names.size(): rows.append([(LOOK[i % 4] as Dictionary).merged({"jacket": robes()[i % 4]}, true), names[i], [0.0, 0.8, 1.6, 2.5, PI, -0.9]])
			await sheet("rock_poser" + ("_" + names[0] if arg != "" else ""), rows, 360, 360, Vector3(0, 0.75, 0), 1.9)
		"rakt": # inspelade ögonblick ur spelet (klipp_poser.json), som på kontrollbilden
			await recorded(arg)
		"nara": # överkroppen stort
			var i := int(arg)
			await sheet("rock_nara", [[(LOOK[i % 4] as Dictionary).merged({"jacket": robes()[i % 4]}, true), "idle", [0.0, 0.8]], [(LOOK[i % 4] as Dictionary).merged({"jacket": robes()[i % 4]}, true), "idle", [1.7, PI]]], 900, 900, Vector3(0, 1.12, 0), 0.95, false)
		"krage":
			var a := {"jacket": robes()[2], "under": 14, "hair": 1, "goggles": 0, "gloves": 0, "hat": 0}
			await sheet("rock_krage", [[a, "idle", [0.0, 0.7, 1.3]], [a, "idle", [1.9, 2.5, PI]]], 640, 480, Vector3(0, 1.42, 0), 0.42, false, 0.35)
		"lapp":
			var a := {"jacket": 6, "under": 14, "hair": 1, "goggles": 0, "gloves": 0, "hat": hats()[0], "hatfit": 1}
			await sheet("rock_lapp", [[a, "idle", [-0.6, -0.2, 0.3]], [a, "idle", [-1.2, 2.4, 1.2]]], 640, 560, Vector3(0.03, 1.60, 0), 0.34, false, 0.0)
		"marke": # märket nära: rakt fram, snett, rakt från sidan och uppifrån
			var rows := []
			for i in hats().size():
				for f in 2: rows.append([{"hat": hats()[i], "hatfit": f, "jacket": 6, "under": 14, "goggles": 0, "gloves": 0, "hair": 1}, "idle", [-0.35, 0.35, 1.2, -1.95]])
			await sheet("rock_marke", rows, 480, 360, Vector3(0.14, 1.65, 0.0), 0.13, false, 0.0)
		"har": # varje frisyr under mössan, lappar uppe och nere. + glasögonläge (0 av, 1 på, 2 uppe)
			var rows := []; var n: int = Looks.ITEMS.hair.size(); var g := int(arg)
			for i in n: rows.append([{"hat": hats()[1 if g == 0 else 0], "hatfit": 0, "jacket": 6, "under": 14, "goggles": g, "gloves": 0, "hair": i, "haircol": 3 if g == 0 else 1, "buff": i % 7 if g > 0 else 0}, "idle", [0.3, 1.57, 2.6]])
			for i in n: rows.append([(rows[i][0] as Dictionary).merged({"hatfit": 1}, true), "idle", [0.3, 1.57, 2.6]])
			await sheet("rock_har_%d" % g, rows, 220, 220, Vector3(0.03, 1.58, 0), 0.46, false, 0.1)
		"hatt": # huvudet stort: fram, snett, sida, bak
			var rows := []
			for i in hats().size():
				for f in 2: rows.append([{"hat": hats()[i], "hatfit": f, "jacket": 6, "under": [20, 14, 19][i], "goggles": 0, "gloves": 0, "hair": [1, 10, 9][i], "face": [0, 1, 3][i], "skin": [1, 3, 1][i], "haircol": [1, 0, 3][i]}, "idle", [0.0, 0.7, 1.57, PI]])
			await sheet("rock_hatt", rows, 420, 400, Vector3(0.03, 1.60, 0), 0.44, false, 0.12)
		_: push_error("okänt: " + p)


## Ögonblick ur riktig åkning: en rad per ögonblick, sex håll
func recorded(which: String) -> void:
	var s := 340 if which.count(",") > 2 else 640; await studio(Vector2i(s, s)); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.75 if s == 340 else 1.35; v.set_process(false)
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/klipp_poser.json")); var idx := []
	for x in which.split(","): idx.append(int(x))
	var out := Image.create((6 if s == 340 else 3) * s, idx.size() * s, false, Image.FORMAT_RGB8)
	for i in idx.size():
		var e: Array = all[idx[i]]; v.apply_look(Looks.DEFAULT.merged((LOOK[i % 4] as Dictionary).merged({"jacket": robes()[i % 4], "hat": hats()[i % 3], "hatfit": i / 3 % 2}, true), true)); board(true)
		for b in v._rot.size(): v._rot[b] = Quaternion(e[1][b * 4], e[1][b * 4 + 1], e[1][b * 4 + 2], e[1][b * 4 + 3]).normalized()
		v._hips = Vector3(e[2][0], e[2][1], e[2][2]); v._commit()
		var aim: Vector3 = v.skel.global_transform * v._global(v._b["hips"]).origin + Vector3(0, 0.05, 0)
		for k in (6 if s == 340 else 3):
			var a := k * TAU / 6.0 if s == 340 else [0.3, -0.9, 2.6][k] as float; var d := Vector3(cos(a), 0.12, sin(a)); cam.look_at_from_position(aim + d * 6.0, aim); sun.global_basis = cam.global_basis * Basis.from_euler(Vector3(-0.65, 0.6, 0))
			out.blit_rect(await snap_(), Rect2i(0, 0, s, s), Vector2i(k * s, i * s))
		print("  %d %s" % [idx[i], e[0]])
	out.save_png("res://shots/rock_rakt.png")
