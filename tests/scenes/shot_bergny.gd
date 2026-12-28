extends TestHarness
## Genomgång av Berget: --shot bergny:syn_<från>_<till> = vänster, mitten och höger var fyrtionde meter från spelets kamera, i ark.
## bergny:platser = fasta kameror till före och efter. Filerna får namnet ur --tag=.

var tag := "ny"


func before() -> void:
	main.course_id = "berget"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	await secs(0.3)
	var p := part.split("_")
	match p[0]:
		"syn": await _walk(int(p[1]), int(p[2]))
		"platser": await _spots()
		"karta": _map()
		"antal": _count()
		"sol": _sunny(int(p[1]), int(p[2]), int(p[3]))
		"del": await _parts(float(p[1]), float(p[2]))
		"film": await _film(float(p[1]), float(p[2]))
		"tid": await _time(int(p[1]))


func grab_() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _walk(a: int, b: int) -> void:
	var f: SnowField = main.field; var rows := []; var s := a
	while s < b:
		var row := []
		for k: float in [-0.66, 0.0, 0.66]:
			await at(s, f.center(s) + f.half(s) * k); await secs(0.12)
			var i := await grab_(); i.convert(Image.FORMAT_RGB8); i.resize(640, 360, Image.INTERPOLATE_LANCZOS); row.append(i)
		rows.append(row); s += 40
	var sheet := Image.create(1920, 360 * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size():
		for c in 3: sheet.blit_rect(rows[r][c], Rect2i(0, 0, 640, 360), Vector2i(c * 640, r * 360))
	sheet.save_png("res://shots/bergny_syn_%s_%04d.png" % [tag, a])
	print("  klart ", a)


## Fasta kameror: [namn, från (x, meter över snön, s), mot, fov]. x räknas från banans mitt.
const SPOTS := [
	["topp", Vector3(3, 2.2, 74), Vector3(-10, 3, 48), 62.0], ["skal", Vector3(16, 16, 60), Vector3(-8, 0, 170), 60.0], ["hyllan", Vector3(4, 2.4, 186), Vector3(-14, 3, 158), 60.0],
	["hang", Vector3(6, 4, 306), Vector3(-15, 5, 270), 62.0], ["stock_a", Vector3(-13, 1.8, 226), Vector3(-19, 1, 206), 60.0], ["falt", Vector3(24, 14, 330), Vector3(-8, 0, 450), 60.0],
	["kuddar", Vector3(-6, 2.5, 512), Vector3(-16, 1.5, 488), 60.0], ["ravin", Vector3(20, 14, 590), Vector3(-8, -2, 690), 60.0], ["stock_b", Vector3(-15, 3, 690), Vector3(-21, 0, 660), 60.0],
	["klippan", Vector3(-4, 4, 902), Vector3(-10, 9, 862), 66.0], ["klippan2", Vector3(24, 6, 925), Vector3(-10, 8, 864), 55.0], ["skog", Vector3(-11, 2.6, 1064), Vector3(-17, 3, 1034), 62.0],
	["glantan", Vector3(-3, 3, 1162), Vector3(-17, 3, 1134), 60.0], ["stugan", Vector3(12, 5, 1250), Vector3(-8, 4, 1218), 62.0], ["sista", Vector3(8, 4, 1322), Vector3(-13, 4, 1290), 60.0],
	["kron", Vector3(-12, 9, 876), Vector3(-22, 14, 864), 60.0], ["kron2", Vector3(-3, 12, 872), Vector3(6, 13, 865), 60.0],
	["lapp1", Vector3(-15, 3, 1008), Vector3(-17, 2, 1034), 60.0], ["lapp2", Vector3(-15, 3, 1104), Vector3(-16, 3, 1134), 60.0], ["lapp3", Vector3(-10, 4, 1252), Vector3(-13, 3, 1290), 60.0], ["lapp4", Vector3(-20, 3, 922), Vector3(-20, 2, 945), 60.0],
	["kudde2", Vector3(-8, 3, 536), Vector3(-15, 1, 516), 60.0], ["lapp5", Vector3(-14, 3, 24), Vector3(-13, 1, 45), 60.0], ["lapp6", Vector3(-4, 3, 1062), Vector3(-17, 2, 1036), 60.0],
	["sjon", Vector3(4, 7, 1340), Vector3(-4, 0, 1450), 62.0], ["is", Vector3(12, 2, 1400), Vector3(-10, 1, 1440), 62.0], ["start", Vector3(10, 4, -14), Vector3(-6, 0, 20), 62.0]]

func _spots() -> void:
	var f: SnowField = main.field; var names := part.split("_"); var row: Array[Image] = []
	main.vis.visible = false
	for a: Array in SPOTS:
		if names.size() > 1 and not str(a[0]) in part.trim_prefix("platser_").split(","): continue
		var p: Vector3 = a[1]; var q: Vector3 = a[2]; var c := Camera3D.new(); main.add_child(c); c.far = 1600; c.fov = a[3]
		p.x += f.center(p.z); q.x += f.center(q.z)
		c.look_at_from_position(Vector3(p.x, f.height(p.x, -p.z) + p.y, -p.z), Vector3(q.x, f.height(q.x, -q.z) + q.y, -q.z)); c.make_current()
		await secs(0.12); var i := await grab_(); i.convert(Image.FORMAT_RGB8); i.save_png("res://shots/bergny_%s_%s.png" % [tag, a[0]]); c.queue_free()
		i.resize(960, 540, Image.INTERPOLATE_LANCZOS); row.append(i)
	var sheet := Image.create(1920, 540 * ((row.size() + 1) / 2), false, Image.FORMAT_RGB8)
	for r in row.size(): sheet.blit_rect(row[r], Rect2i(0, 0, 960, 540), Vector2i(r % 2 * 960, r / 2 * 540))
	sheet.save_png("res://shots/bergny_ark_%s_%s.png" % [tag, names[1] if names.size() > 1 else "alla"])


## Höjder var meter, s -20..1500 och u -60..60, till en rå fil: underlag för kartan och profilen
func _map() -> void:
	var f: SnowField = main.field; var out := PackedFloat32Array(); var xs := PackedFloat32Array(); xs.resize(121)
	for s in range(-20, 1500):
		for i in 121: xs[i] = f.center(s) + i - 60
		out.append_array(f.heights(xs, s))
	for s in range(-20, 1500): out.append(f.center(s)); out.append(f.half(s))
	FileAccess.open("res://shots/karta_%s.bin" % tag, FileAccess.WRITE).store_buffer(out.to_byte_array())


## Tid per bild längs hela banan i 1920x1080: tid_0 = Low, tid_2 = High. Kör utan --fixed-fps, växla gammalt och nytt.
func _time(q: int) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	Game.data.quality = q; main.atmo.set_quality(q)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var out := []
	for s in range(30, 1390, 113):
		for u: float in [-16.0, 6.0]:
			await at(s, u, 3.0); await secs(0.12)
			var g: Array[float] = []; var c: Array[float] = []; var w: Array[float] = []; var t0 := Time.get_ticks_usec()
			for i in 60:
				await get_tree().process_frame
				w.append((Time.get_ticks_usec() - t0) / 1000.0); t0 = Time.get_ticks_usec() # hela bilden, på riktigt
				g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()) # inte TIME_PROCESS: den är värsta värdet den senaste sekunden
			g.sort(); c.sort(); w.sort(); out.append([s, u, g[18], c[18], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), w[18]])
	var f := FileAccess.open("res://shots/tid_%d.txt" % q, FileAccess.READ_WRITE if FileAccess.file_exists("res://shots/tid_%d.txt" % q) else FileAccess.WRITE); f.seek_end(); f.store_line(JSON.stringify(out))


## Vänsterlinjen med trick, från spelets kamera: film_<från>_<till>, för --write-movie
func _film(a: float, b: float) -> void:
	var f: SnowField = main.field; var bot := RideBot.new(self); bot.tuck = true; bot.calm = true
	for q in Mountain.left: bot.way.append(Vector2(q.x, f.center(q.x) + q.y))
	for o in f.shapes:
		if o is SnowField.Drift and o.s > a: bot.jumps.append(o.s - 1.2)
	bot.jumps.sort()
	if a < 10.0: rider.place(main.course.start_pos(), 0.0)
	else: await at(a, Mountain.left_line(a), 17.0)
	rider.bailed.connect(func(w: String) -> void: print("  föll: %s s%.0f snurr %.0f volt %.0f grepp %s fart %s näsa %s" % [w, -rider.global_position.z, rad_to_deg(rider.spin), rad_to_deg(rider.flip), rider.grab, rider.velocity, -Basis(rider.cur_q).z]))
	var list := [[360, Vector2(-1, 0)], [180, Vector2(0, 1)], [540, Vector2(1, 0)], [360, Vector2(0, -1)], [720, Vector2(-1, 0)], [180, Vector2(1, 0)]]
	var k := int(a / 100.0); var flying := false; var want := 0.0; var dir := 1.0; var left_ := 0.0; var hold := Vector2.ZERO; var t := 0.0
	while -rider.global_position.z < b and t < 60.0:
		t += 1.0 / 120.0
		if rider.state == RiderBody.State.AIR:
			if not flying and rider.air_time > 0.05 and rider.land_eta < 6.0 and rider.land_eta > 0.9:
				flying = true; var q: Array = list[k % list.size()]; k += 1; dir = -dir
				want = deg_to_rad(q[0] if rider.land_eta > 1.9 else (360 if rider.land_eta > 1.4 else 180)); hold = q[1]
			left(0) # annars följer nedhukningen med och blir en volt
			if flying:
				var ahead := absf(rider.spin) + absf(rider.spin_rate) * 0.28
				left(dir if ahead < want else 0.0)
				if rider.air_time > 0.22 and rider.land_eta > 0.62: right(hold.x, hold.y)
				else: right(0, 0)
			await ticks(1)
		else:
			if flying: flying = false; right(0, 0)
			await bot.drive()
	neutral()


## Vad banan består av: granar, rutor och trianglar
func _count() -> void:
	var near := 0; var far := 0; var trees := 0; var tiles := 0; var tri := 0
	for n: MultiMeshInstance3D in main.scenery.find_children("*", "MultiMeshInstance3D", true, false):
		if n.is_in_group("tree_near"): near += 1; trees += n.multimesh.instance_count
		if n.is_in_group("tree_far"): far += 1
	for n: MeshInstance3D in main.scenery.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null: continue
		tiles += n.mesh.get_surface_count()
		for i in n.mesh.get_surface_count(): tri += (n.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var ter := 0; var tt := 0
	for n: MeshInstance3D in main.terrain.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null: continue
		ter += 1
		for i in n.mesh.get_surface_count(): tt += (n.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	print("  granar %d i %d nära och %d långa rutor | nät %d med %dk trianglar | mark %d med %dk | räls %d" % [trees, near, far, tiles, tri / 1000, ter, tt / 1000, main.course.rails.size()])


## Vad varje del av bilden kostar på Low: del_<s>_<u>
func _parts(s: float, u: float) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080)); Game.data.quality = 0; main.atmo.set_quality(0)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); await at(s, u, 3.0); await secs(0.15); get_tree().paused = true
	var sets := {"allt": [], "mark": main.terrain.find_children("*", "MeshInstance3D", true, false), "granar": main.scenery.find_children("*", "MultiMeshInstance3D", true, false), "stensno": get_tree().get_nodes_in_group("rock_snow"),
		"resten": main.scenery.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return not n.is_in_group("rock_snow"))}
	for k: String in sets:
		var was := []
		for n: Node3D in sets[k]: was.append(n.visible); n.visible = false
		for i in 5: await get_tree().process_frame
		var g: Array[float] = []
		for i in 60: await get_tree().process_frame; g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		g.sort(); print("  utan %s: gpu %.2f anrop %d tri %dk" % [k, g[15], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
		for i in was.size(): sets[k][i].visible = was[i]
	get_tree().paused = false


## Var marken är solbelyst (#), i strykljus (+) eller i egen skugga (.): sol_<från>_<till>_<u i mitten>
func _sunny(a: int, b: int, mid: int) -> void:
	var f: SnowField = main.field; var sun := Atmosphere.sun_dir()
	for s in range(a, b, 4):
		var r := ""
		for u in range(mid - 30, mid + 31, 2):
			var x := f.center(s) + u; var d := absf(f.normal(x, -s).dot(sun)); r += "#" if d > 0.30 else ("+" if d > 0.2 else ".")
		print("  s%d %s" % [s, r])
