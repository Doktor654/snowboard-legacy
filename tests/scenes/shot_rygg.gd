extends TestHarness
## Sakerna på ryggen. --shot rygg:ark (alla bakifrån, snett och från sidan) | rygg:nara+N (en sak stort) | rygg:poser+N | rygg:plagg+N
const LOOKS := [{"under": 13, "jacket": 6, "pants": 9}, {"under": 25, "jacket": 6, "pants": 7}, {"under": 14, "jacket": 6, "pants": 9}, {"under": 13, "jacket": 10, "pants": 7}, {"under": 26, "jacket": 6, "pants": 9}, {"under": 13, "jacket": 9, "pants": 6},
	{"under": 25, "jacket": 6, "pants": 6}, {"under": 13, "jacket": 9, "pants": 9}, {"under": 13, "jacket": 6, "pants": 7}, {"under": 27, "jacket": 6, "pants": 9}, {"under": 18, "jacket": 6, "pants": 9}, {"under": 14, "jacket": 6, "pants": 7}, {"under": 32, "jacket": 6, "pants": 6}, {"under": 18, "jacket": 14, "pants": 8}]
var root: Node3D
var cam: Camera3D

func stage(size: Vector2i) -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	root = Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X; DisplayServer.window_set_size(size)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("b8c4dc"); env.environment.ambient_light_energy = 0.9
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.3; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 20.0; root.add_child(sun); sun.rotation_degrees = Vector3(-38, 30, 0)
	cam = Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.make_current(); cam.position = Vector3(0, 0, 9)

func put(look: Dictionary, pose: String, yaw: float, at: Vector3) -> RiderVisual:
	var v := RiderVisual.new(); v.force_pose = pose; root.add_child(v); v.apply_look(Looks.DEFAULT.merged(look, true)); v.rotation.y = yaw; v.position = at
	return v

func run() -> void:
	var what := part.get_slice("+", 0); var n := int(part.get_slice("+", 1)); var all: int = Looks.ITEMS.back.size()
	if what.begins_with("spel"): await spel(); return
	if what == "plant": await plant(); return
	if what == "film": await film(n); return
	if what == "bandat": await taped(n); return
	if what == "meny":
		main.menu.front.visit("locker"); await secs(0.6); main.menu._locker_tab(4); await secs(2.0); await shot("rygg_meny_%d" % n); return
	match what:
		"ark", "vaska": # vaska = de sex ryggsäckarna, ark = resten
			var first := 1 if what == "vaska" else 7; var per := 3 if what == "vaska" else 4
			await stage(Vector2i(1400 if per == 3 else 1800, 1000)); cam.size = 3.66
			for i in range(first, 7 if per == 3 else all):
				var row := (i - first) / per; var x := ((i - first) % per - (per - 1) * 0.5) * 1.62
				var k := 0
				for yaw: float in [PI / 2, PI / 2 + 0.75, PI]:
					put(LOOKS[i - 1].merged({"back": i, "hair": [1, 6, 2, 7, 9, 5, 0, 4][(i - first) % 8], "face": i % 5, "haircol": i % 6, "hat": [0, 1, 0, 0, 0, 7, 0, 0][(i - first) % 8], "goggles": 0}), "idle", yaw, Vector3(x + [-0.52, 0.02, 0.55][k], 0.06 - row * 1.80, 0)); k += 1
		"nara":
			await stage(Vector2i(1700, 1000)); cam.size = 1.25
			var k := 0
			for yaw: float in [PI / 2, PI / 2 + 0.8, PI, -PI / 2]: put(LOOKS[(n - 1) % 14].merged({"back": n, "hat": 0, "goggles": 0}), "idle", yaw, Vector3([-0.78, -0.24, 0.32, 0.80][k], -1.18, 0)); k += 1
		"poser":
			await stage(Vector2i(1800, 1000)); cam.size = 3.6
			var ps := ["ride", "carve_heel", "deep_heel", "layback", "eurocarve", "crouch", "tuck", "grab_method", "grab_indy_b", "grab_stalefish", "grab_melon", "grab_rocket", "flip", "land"]
			for i in ps.size(): put(LOOKS[(n - 1) % 14].merged({"back": n}), ps[i], PI / 2 + 0.7, Vector3((i % 7 - 3) * 0.92, 0.10 - (i / 7) * 1.75, 0))
		"sida": # rakt från sidan: sitter den an mot ryggen? tröja, luva, jacka, luva + jacka
			await stage(Vector2i(1800, 1000)); cam.size = 3.6; var i := 0
			for pose: String in (["idle", "ride"] if part.ends_with("a") else ["crouch", "tuck"] if part.ends_with("c") else ["grab_method", "eurocarve"]):
				for l: Dictionary in [{"under": 13, "jacket": 6}, {"under": 25, "jacket": 6}, {"under": 25, "jacket": 9}, {"under": 13, "jacket": 9}]:
					put(l.merged({"back": n, "hat": 0, "goggles": 0, "hair": 0, "pants": 9}), pose, PI, Vector3((i % 4 - 1.5) * 1.5, 0.12 - i / 4 * 1.8, 0)); i += 1
		"arm": # armen bakom ryggen, alla sorter
			await stage(Vector2i(1800, 1000)); cam.size = 3.6
			for i in 5:
				for k in 2: put({"under": 13, "jacket": 6, "back": [1, 4, 7, 11, 12][i], "pants": 9}, "grab_dracula_a" if k == 0 else "grab_dracula", PI / 2 + 0.5 + k * 0.6, Vector3((i - 2) * 1.25, 0.12 - k * 1.8, 0))
		"huva": # huvan uppfälld och nerfälld
			await stage(Vector2i(1700, 1000)); cam.size = 1.7
			for i in 4: put({"under": 25, "jacket": 6 if i < 2 else 9, "back": n, "buff": 0 if i % 2 else Looks.ITEMS.buff.find_custom(func(d: Dictionary) -> bool: return d.mesh == ("robber" if i < 2 else "bala"))}, "ride", PI / 2 + 0.7, Vector3((i - 1.5) * 0.68, -1.0, 0))
		"luva", "luvg": # närbild på huvan: bakifrån, snett, från sidan och uppifrån, först bara luvtröja och sedan med jacka över. luvg = sväng, grepp och volt
			await stage(Vector2i(1800, 640)); cam.size = 0.96
			for i: int in ([1, 4, 7, 11, 12, 13, 14] if n == 0 else [n]):
				for l: Dictionary in [{"under": 25, "jacket": 6}, {"under": 26, "jacket": 9}]:
					var all_ := []
					for k in 4:
						var a: Vector2 = [Vector2(PI / 2, 0), Vector2(PI / 2 + 0.75, 0), Vector2(PI, 0), Vector2(PI / 2 + 0.3, 1.0)][k]
						var h := Node3D.new(); root.add_child(h); h.position = Vector3((k - 1.5) * 0.68, 0.0, -k * 2.0); h.rotation.x = a.y; all_.append(h)
						var v := put(l.merged({"back": i, "hat": 0, "goggles": 0, "hair": 0}), "idle" if what == "luva" else ["deep_toe", "eurocarve", "grab_method", "flip"][k], a.x if what == "luva" else PI / 2 + 0.5, Vector3.ZERO); v.reparent(h, false); v.position = Vector3(0, -1.30 if what == "luva" else -0.95, 0)
					await secs(0.4); await shot("rygg_%s_%d_%d" % [what, i, 0 if l.jacket == 6 else 1])
					for h: Node3D in all_: h.queue_free()
			return
		"spoke": # spöket med varje sak
			await stage(Vector2i(2200, 760)); cam.size = 2.3; var i := 0
			for it: int in [1, 4, 7, 11, 12, 13, 14]:
				var v := GhostVisual.new(); v.look = Looks.DEFAULT.merged({"back": it, "under": 25 if i % 2 else 13, "jacket": 9 if i % 3 else Looks.ITEMS.jacket.size() - 1}, true); root.add_child(v)
				v.rotation.y = PI / 2 + 0.7; v.position = Vector3((i - 3) * 0.92, -0.95, 0); v.force_pose = "ride"; v.set_process(true); i += 1
		"rockb": # nära: grepp och böj i badrock, med saken (övre raden) och utan
			await stage(Vector2i(2000, 1300)); cam.size = 2.3; var robe := Looks.ITEMS.jacket.find_custom(func(d: Dictionary) -> bool: return d.get("mesh", "") == "robe")
			for k in 8:
				put({"under": 13, "jacket": robe + 1, "back": n if k < 4 else 0, "hat": 0, "goggles": 0, "hair": 0, "pants": 9}, "crouch" if k % 4 == 3 else "grab_method", [PI / 2 + 0.6, PI, -PI / 2 + 0.3, PI][k % 4], Vector3((k % 4 - 1.5) * 0.9, 0.15 if k < 4 else -1.0, 0))
		"rock", "rocka": # badrocken: varje sak bakifrån, snett, från sidan och framifrån. rocka = åker, böj, grepp och volt. udda rader har luvtröja under
			await stage(Vector2i(2400, 620)); cam.size = 1.36; var robe := Looks.ITEMS.jacket.find_custom(func(d: Dictionary) -> bool: return d.get("mesh", "") == "robe")
			for i in [1, 4, 7, 11, 12, 13, 14].size():
				var it: int = [1, 4, 7, 11, 12, 13, 14][i]
				if n and it != n: continue
				var all_ := []
				for k in 8:
					var yaw: float = [PI / 2, PI / 2 + 0.75, PI, -PI / 2 + 0.35][k % 4] if what == "rock" else [PI / 2 + 0.6, PI][k / 4]
					all_.append(put({"under": 13 if k < 4 or what == "rocka" else 25, "jacket": robe + i % 4, "back": it, "hat": 0, "goggles": 0, "hair": 0, "pants": 9}, "idle" if what == "rock" else ["ride", "crouch", "grab_method", "flip"][k % 4], yaw, Vector3((k - 3.5) * 0.65, -1.12 if what == "rock" else -0.95, -k * 0.01)))
				await secs(0.7); await shot("rygg_%s_%d" % [what, it])
				for v: Node3D in all_: v.queue_free()
			return
		"plagg":
			await stage(Vector2i(1800, 1000)); cam.size = 2.0; var i := 0
			for l: Dictionary in [{"under": 13, "jacket": 6}, {"under": 25, "jacket": 6}, {"under": 25, "jacket": 9}, {"under": 13, "jacket": 9}]:
				for yaw: float in [-PI / 2 + 0.3, PI / 2 + 0.7]: put(l.merged({"back": n, "hat": 0, "goggles": 0, "hair": 0}), "idle" if yaw < 0.0 else "ride", yaw, Vector3((i - 3.5) * 0.46, -1.1, 0)); i += 1
	await secs(0.4); await shot("rygg_" + part.replace("+", "_"))


# ------------------------------------------------------------------ i spelet: rygg:spel+N, goofy som spelaren kör. rygg:spelr+N = regular

var _off := Vector3.ZERO

func before() -> void:
	var n := int(part.get_slice("+", 1)); Game.data.goofy = not part.begins_with("spelr")
	if part.begins_with("spel") or part.begins_with("film") or part.begins_with("meny") or part.begins_with("snack"):
		Game.data.look = Looks.DEFAULT.merged(LOOKS[maxi(n - 1, 0) % 14].merged({"back": n}), true)
	if part.begins_with("bandat"): Game.data.look = Looks.DEFAULT.merged({"back": n, "under": 25, "hat": 13, "jacket": Looks.ITEMS.jacket.find_custom(func(d: Dictionary) -> bool: return d.get("mesh", "") == "robe") + 1}, true)
	if part.begins_with("plant"): main.course_id = "berget"; Game.data.look = Looks.DEFAULT.merged({"back": n}, true)


func _process(_dt: float) -> void:
	if _off == Vector3.ZERO: return
	var sk: Skeleton3D = main.vis.skel
	var p: Vector3 = (main.vis.global_position + sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin) * 0.5
	cam.look_at_from_position(p + _off, p)


## I badrock med saken på från start: spöket från åket, och sedan samma sak i filmen
func taped(n: int) -> void:
	main.panel.visible = false; var g: Ghost = main.ghost
	main.session.restart_top(); await secs(0.3); rider.waiting = false; rider.velocity = Vector3.FORWARD * 9.0; await secs(6.0)
	g._use(g.run.clip(g.run.first(), g.run.last()), 2400, 60.0, (Game.data.look as Dictionary).duplicate())
	main.session.restart_top(); await secs(0.3); rider.waiting = false; rider.velocity = Vector3.FORWARD * 5.0; await secs(4.0); await shot("rygg_bandat_%d_0" % n)
	await at(374, -8, 21.0); await until(func() -> bool: return rider.global_position.z < -402.0, 6); button(JOY_BUTTON_A, true)
	await until(func() -> bool: return rider.global_position.z < 5.0 - stora.lip or rider.state == RiderBody.State.AIR, 6); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2); left(1.0); right(1); await secs(1.2); left(0); await secs(0.35); right(0)
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4); await secs(1.5)
	main.film.start()
	for k in 4: await secs(0.9); await shot("rygg_bandat_%d_%d" % [n, k + 1])


## Först följkameran, sedan en närbild från sidan
func both(n: String, off: Vector3) -> void:
	main.cam.current = true; await get_tree().process_frame; await get_tree().process_frame; await shot("rygg_%s_%s" % [part.replace("+", "_"), n])
	_off = Basis(Vector3.UP, rider.heading) * off; cam.current = true; await get_tree().process_frame; await get_tree().process_frame; await shot("rygg_%s_%s_n" % [part.replace("+", "_"), n])
	_off = Vector3.ZERO; main.cam.current = true


func spel() -> void:
	main.panel.visible = false; main.hud.visible = false; main.rivals.visible = false
	cam = Camera3D.new(); main.add_child(cam); cam.fov = 34.0; process_priority = 100
	var back := 1.0 if main.vis.is_goofy() else -1.0
	if not part.begins_with("spelg"): # spelg = bara greppen och framåt
		await at(60, 0, 19.0); await secs(0.7); await both("rak", Vector3(3.6 * back, 0.9, 3.0))
		await at(60, 6.0, 18.0); left(-1); await secs(0.6); await both("sväng", Vector3(3.6 * back, 0.9, 3.0)); left(0)
		for x: float in [1.0, -1.0]: # en av dem är layback: ligger på rygg i snön
			await at(60, -6.0 * x, 17.0); button(JOY_BUTTON_RIGHT_SHOULDER, true); left(x); await secs(0.75)
			await both("lag%d" % int(x), Vector3(3.2 * back, 1.2, 3.4)); button(JOY_BUTTON_RIGHT_SHOULDER, false); left(0)
	for w: Array in [["indy", Vector2(1, 0)], ["method", Vector2(0, 1)]]:
		await at(stora.s0 - 14.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
		right(w[1].x, w[1].y); await secs(0.5); await both(w[0], Vector3(3.4 * back, 0.3, 2.2)); neutral()
	await at(stora.s0 - 14.0, stora.x, 22.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
	left(0, 1); await secs(0.45); await both("flip", Vector3(3.8 * back, 0.3, 2.2)); neutral()
	await at(200, 0, 18.0); await secs(0.2); rider.do_bail("test"); await secs(0.5); await both("bail", Vector3(4.0, 1.4, 2.4)); await secs(0.7); await both("bail2", Vector3(3.0, 1.6, 2.4))


## Handplant på ravinens kant i Berget
func plant() -> void:
	main.panel.visible = false; main.hud.visible = false; main.rivals.visible = false
	cam = Camera3D.new(); main.add_child(cam); cam.fov = 34.0; process_priority = 100
	var f: SnowField = main.field; var g: SnowField.Gully = f.shapes.filter(func(o: SnowField.Shape) -> bool: return o is SnowField.Gully)[0]
	for side: float in [1.0, -1.0]:
		var yaw := deg_to_rad(-48.0 * side)
		rider.place(Vector3(f.center(640) + g.mid(640), 0, -640), yaw); rider.waiting = false; rider.velocity = RiderBody.yaw_dir(yaw) * 18.0
		for i in 420:
			if i == 60: button(JOY_BUTTON_RIGHT_SHOULDER, true)
			await ticks(1)
			if rider.plant > RiderBody.PLANT_IN + 0.1: break
		button(JOY_BUTTON_RIGHT_SHOULDER, false)
		_off = Vector3(0.4, 0.8, 4.4); cam.current = true; await get_tree().process_frame; await get_tree().process_frame; await shot("rygg_%s_%d" % [part.replace("+", "_"), int(side)]); _off = Vector3.ZERO


## Kort film: rak fart, svängar, hopp med grepp, landning. Musiken går tyst, så konerna har något att följa.
func film(n: int) -> void:
	main.panel.visible = false; main.hud.visible = false; main.rivals.visible = false
	cam = Camera3D.new(); main.add_child(cam); cam.fov = 40.0; process_priority = 100; cam.current = true
	if n in range(7, 11): # närbild på konerna först
		await at(12, -4, 0.0); _off = Vector3(1.5, 0.75, 0.55); await secs(3.2)
	_off = Vector3(2.6, 0.7, 2.7)
	await at(40, -4, 15.0); await secs(1.2); left(1); await secs(0.7); left(-1); await secs(0.9); left(0); await secs(0.4)
	await at(stora.s0 - 17.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
	right(1, 0); await secs(0.7); right(0, 0); await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4); await secs(1.2)
	if n == 11: await at(stora.s0 - 14.0, stora.x, 22.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6); left(0, 1); await until(func() -> bool: return rider.state != RiderBody.State.AIR or absf(rider.flip) > 5.2, 3); left(0); await secs(1.0)
	_off = Vector3.ZERO; neutral()
