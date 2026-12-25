extends TestHarness
## Hur tungt varje del av banan är, från åkarens kamera. --shot perf:hill_0 = backen på Low, perf:berget_2 = Berget på High.
## Lägg till --tag=efter för att få andra filnamn. Kör utan --fixed-fps. Bilderna hamnar i shots/perf_<tag>_<bana>_<nr>.png.

var course_ := "hill"
var quality := 0
var tag := "fore"
## Fria kameror över skogen: [Vector3(x, meter över snön, s) kameran står, samma för det den tittar på]
const VIEWS := {
	"hill": [[Vector3(-40, 22, 60), Vector3(10, 0, 220)], [Vector3(30, 6, 330), Vector3(70, 4, 420)]],
	"berget": [[Vector3(26, 34, 585), Vector3(-4, 0, 690)], [Vector3(36, 30, 940), Vector3(0, 0, 1080)]],
}


func before() -> void:
	var p := part.split("_")
	course_ = p[0] if p.size() > 0 and p[0] != "" else "hill"
	quality = int(p[1]) if p.size() > 1 else 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
	main.course_id = course_
	Game.data.quality = quality


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	main.panel.visible = false; main.hud.visible = false; main.menu.visible = false
	main.atmo.set_quality(quality)
	var off: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--off="): off = a.trim_prefix("--off=").split(",")
	_switch_off(off)
	await secs(1.0)
	var f: SnowField = main.field
	var rows: Array[String] = []; var gs := 0.0; var cs := 0.0; var fs := 0.0; var worst := 0.0
	var spots: Array[float] = [0.03, 0.14, 0.26, 0.38, 0.5, 0.62, 0.74, 0.86, 0.95]
	var views: Array = VIEWS[course_] if VIEWS.has(course_) else []
	for i in spots.size() + views.size():
		var s := spots[mini(i, spots.size() - 1)] * f.length
		var cam: Camera3D = null
		if i < spots.size():
			await at(s, f.center(s)); await secs(1.2)
		else: # skogen från luften, med en egen kamera
			var v: Array = views[i - spots.size()]; var a: Vector3 = v[0]; var b: Vector3 = v[1]; s = a.z
			cam = Camera3D.new(); main.add_child(cam); cam.far = 1600.0; cam.fov = 60.0
			cam.look_at_from_position(Vector3(a.x, f.height(a.x, -a.z) + a.y, -a.z), Vector3(b.x, f.height(b.x, -b.z) + b.y, -b.z)); cam.make_current()
			await secs(0.6)
		var g: Array[float] = []; var c: Array[float] = []; var fr: Array[float] = []
		var last := Time.get_ticks_usec()
		for k in 120:
			await get_tree().process_frame
			var now := Time.get_ticks_usec(); fr.append((now - last) / 1000.0); last = now
			g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		g.sort(); c.sort(); fr.sort()
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var tri := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var obj := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		gs += g[60]; cs += c[60]; fs += fr[60]; worst = maxf(worst, fr[60])
		rows.append("  %d  s%4d  bild %5.1f ms  gpu %5.1f  cpu-rend %4.1f  spel %4.1f/%4.1f  ritanrop %5d  objekt %5d  trianglar %8d" % [i, int(s), fr[60], g[60], c[60],
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, dc, obj, tri])
		await shot("perf_%s_%s_%d" % [tag, course_, i])
		if cam: cam.queue_free(); main.cam.make_current()
	print("  == %s  %s  kvalitet %s  av: %s  (%s)" % [tag, course_, Atmosphere.QUALITY[quality].name, ",".join(off), RenderingServer.get_video_adapter_name()])
	for r in rows: print(r)
	var n := float(spots.size() + views.size())
	print("  SNITT bild %.1f ms (%.0f fps)  gpu %.1f ms  cpu-rend %.1f ms  värst %.1f ms" % [fs / n, 1000.0 / (fs / n), gs / n, cs / n, worst])
	print("  noder %d  fysikobjekt %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])


## Stänger av delar för att se vad de kostar: trees, treeshadow, shadow, toon, post, ssao, glow, fog, terrain, scenery
func _switch_off(off: PackedStringArray) -> void:
	var trees: Array[GeometryInstance3D] = []
	for n: Node in main.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (n as MultiMeshInstance3D).multimesh
		if mm and mm.mesh and mm.mesh.get_surface_count() == 3 and mm.instance_count > 0 and mm.mesh.get_aabb().size.y > 7.0: trees.append(n)
	print("  trädrutor %d, träd %d" % [trees.size(), trees.reduce(func(a: int, t: MultiMeshInstance3D) -> int: return a + t.multimesh.instance_count, 0)])
	for o in off:
		match o:
			"trees": for t in trees: t.visible = false
			"treeshadow": for t in trees: t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"shadow": main.atmo.sun.shadow_enabled = false
			"toon": main.comic.enable(false)
			"post": main.atmo.post.visible = false
			"ssao": main.atmo.env.ssao_enabled = false
			"glow": main.atmo.env.glow_enabled = false
			"fog": main.atmo.env.fog_enabled = false
			"terrain": main.terrain.visible = false
			"scenery": main.scenery.visible = false
			"snowshade": main.terrain.set_snow("shade_dist", 0.0)
			"glitter": main.terrain.set_snow("glitter_dist", 0.0)
			"snowshade30": main.terrain.set_snow("shade_dist", 30.0)
			"glitter40": main.terrain.set_snow("glitter_dist", 40.0)
