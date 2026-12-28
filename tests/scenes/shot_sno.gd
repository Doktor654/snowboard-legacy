extends TestHarness
## Snön på granar och stenar: --shot sno:hill, sno:berget, sno:street. --tag=namn sätter namn på bilderna,
## --picture=classic byter look, --cartoon=0 stänger av tecknat, --load=0, 1 eller 2 ger alla granar lite, lagom eller mycket.

var tag := "ny"
var hour := ""

func before() -> void:
	main.course_id = part.get_slice("_", 0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
		elif a.begins_with("--load="): SnowLoad.force = int(a.trim_prefix("--load="))


func run() -> void:
	main.panel.visible = false; main.hud.visible = false; main.menu.visible = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--picture="): main.atmo.set_look(a.trim_prefix("--picture="))
		elif a == "--cartoon=0": main.comic.enable(false)
		elif a.begins_with("--quality="): Game.data.quality = int(a.trim_prefix("--quality=")); main.atmo.set_quality(Game.data.quality)
	await secs(0.3)
	await call(part)


func look(n: String, from: Vector3, to: Vector3, fov := 55.0, wait := 0.2) -> void: ## x, meter över marken, s
	var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = fov
	var f: SnowField = main.field
	c.look_at_from_position(Vector3(from.x, f.height(from.x, -from.z) + from.y, -from.z), Vector3(to.x, f.height(to.x, -to.z) + to.y, -to.z)); c.make_current()
	await secs(wait); await shot("sno_%s_%s" % [tag, n]); main.cam.make_current(); c.queue_free()


func hill() -> void:
	await secs(0.6); await shot("sno_%s_h_start" % tag)
	main.vis.visible = false
	var tr := _tree(130.0, 18.0)
	await look("h_nara", tr + Vector3(-4.6, 2.2, -5.5), tr + Vector3(0.6, 2.6, 0), 60.0)
	await look("h_upp", tr + Vector3(-3.0, 1.2, 5.0), tr + Vector3(1.0, 5.0, 0), 65.0)
	await look("h_skog", Vector3(main.field.center(180.0) - 4.0, 3.0, 180.0), Vector3(main.field.center(230.0) + 14.0, 3.0, 232.0), 55.0)
	await look("h_langt", Vector3(main.field.center(300.0), 9.0, 300.0), Vector3(main.field.center(420.0), 0.0, 420.0), 60.0)
	var r := _rock()
	await look("h_sten", r + Vector3(2.6 if r.x < 0.0 else -2.6, 1.5, -3.0), r + Vector3(0, 0.5, 0), 50.0)


## Samma bild för att jämföra snömängder: en gran nära och skogen bakom
func hill_val() -> void:
	main.vis.visible = false
	var tr := _tree(66.0, -20.0)
	await look("tatt", tr + Vector3(4.6, 2.0, -5.2), tr + Vector3(0.4, 2.3, 0.0), 55.0)
	await look("val", tr + Vector3(9.5, 2.4, -11.0), tr + Vector3(-1.4, 4.4, 5.0), 58.0)


func berget() -> void:
	var f: SnowField = main.field
	await secs(0.4); await shot("sno_%s_b_start" % tag)
	main.vis.visible = false
	await look("b_skog", Vector3(f.center(985.0) + 1.0, 2.2, 985.0), Vector3(f.center(1020.0) - 3.0, 3.0, 1020.0), 65.0)
	await look("b_skog2", Vector3(f.center(1040.0) - 14.0, 2.5, 1040.0), Vector3(f.center(1062.0) - 22.0, 5.0, 1062.0), 60.0)
	await look("b_fran", Vector3(34, 26, 940), Vector3(0, 0, 1080))
	await look("b_klippa", Vector3(24, 3, 930), Vector3(-10, 9, 870), 58.0)
	await look("b_klippa2", Vector3(-8, 2.5, 890), Vector3(-10, 9, 864), 70.0)
	await look("b_kudde", Vector3(-2, 2.0, 70), Vector3(-9, 2, 48), 60.0)
	await look("b_block", Vector3(f.center(610.0) - 14.0, 2.2, 612.0), Vector3(f.center(596.0) - 23.5, 0.8, 596.0), 45.0)
	await look("b_sten", Vector3(f.center(604.0) - 19.5, 1.7, 602.5), Vector3(f.center(596.0) - 23.5, 0.7, 596.0), 45.0)
	await look("b_vagg", Vector3(-2, 2.0, 878), Vector3(-7, 6, 866), 65.0)
	await look("b_kant", Vector3(2, 2.5, 852), Vector3(-6, 0.0, 866), 65.0)
	await look("b_as", Vector3(f.center(200.0), 5.0, 190.0), Vector3(f.center(240.0) + f.half(240.0) + 20.0, 3.0, 240.0), 50.0)


func street() -> void:
	await look("s_gran", Vector3(main.field.center(341.0) - 6.0, 3.0, 326.0), Vector3(main.field.center(341.0) + 9.0, 5.0, 341.0), 65.0)
	await look("s_gran2", Vector3(main.field.center(341.0), 7.0, 333.0), Vector3(main.field.center(341.0) + 9.0, 5.0, 341.0), 60.0)


## Granen närmast s och u, som punkt för look()
func _tree(s: float, u: float) -> Vector3:
	var best := Vector3.ZERO; var d := INF; var want := Vector3(main.field.center(s) + u, 0, -s)
	for n in get_tree().get_nodes_in_group("tree_near"):
		for t: Transform3D in n.get_meta("trees"):
			var e := Vector2(t.origin.x - want.x, t.origin.z - want.z).length()
			if e < d: d = e; best = t.origin
	return Vector3(best.x, 0, -best.z)


func _rock() -> Vector3:
	for n in main.scenery.get_children():
		if n is MeshInstance3D and n.mesh in [main.scenery.meshes["rock_0"], main.scenery.meshes["rock_1"]] and -n.position.z > 60.0 and n.position.x < main.field.center(-n.position.z): return Vector3(n.position.x, 0, -n.position.z)
	return Vector3.ZERO


## Åkning genom skogen med spelets egen kamera, till film: Berget genom granarna, backen längs skogskanten
func berget_film() -> void: await _ride(func(s: float) -> float: return main.field.center(s) + Mountain.lanes(s)[1], 940.0, 1150.0, 16.0)
func hill_film() -> void: await _ride(func(s: float) -> float: return main.field.center(s) - main.field.half_width + 2.5, 20.0, 190.0, 13.0)


func _ride(way: Callable, s0: float, s1: float, spd: float) -> void:
	var bot := RideBot.new(self)
	for s in range(int(s0) - 10, int(s1) + 40, 5): bot.way.append(Vector2(s, way.call(float(s))))
	await at(s0, way.call(s0), spd); await secs(0.25); var n := 0; var t := 0.0
	while -rider.global_position.z < s1 and t < 16.0:
		await bot.drive(); t += 1.0 / 120.0
		if not OS.has_feature("movie") and int(t / 1.1) > n: n = int(t / 1.1); await shot("sno_%s_%s_ak%d" % [tag, part, n])


func berget_klippa() -> void:
	main.vis.visible = false
	await look("b_klippa", Vector3(24, 3, 930), Vector3(-10, 9, 870), 58.0)
	await look("b_klippa2", Vector3(-8, 2.5, 890), Vector3(-10, 9, 864), 70.0)
	await look("b_vagg", Vector3(-2, 2.0, 878), Vector3(-7, 6, 866), 65.0)
	await look("b_kant", Vector3(2, 2.5, 852), Vector3(-6, 0.0, 866), 65.0)


## Bytet från gran till avståndsbild: kameran går framåt meter för meter i samma riktning
func berget_byte() -> void:
	main.vis.visible = false
	for i in 4: await look("byte%d" % i, Vector3(main.field.center(940.0), 5.0, 940.0 + i * 5.0), Vector3(main.field.center(940.0) - 8.0, 2.0, 1060.0), 40.0)
