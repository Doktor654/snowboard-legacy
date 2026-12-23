extends TestHarness
## Vad varje del av bilden kostar: slår av en sak i taget och mäter grafikkort, ritning och spellogik. kostnad:hill, kostnad:street. Kör utan --fixed-fps.

func before() -> void:
	main.course_id = "street" if part == "street" else "hill"
	main.riders = 8

func measure(n := 45) -> Array:
	var vp := get_viewport().get_viewport_rid()
	for i in 6: await get_tree().process_frame
	var g: Array[float] = []; var c: Array[float] = []; var p: Array[float] = []; var f: Array[float] = []
	for i in n:
		await get_tree().process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		p.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0); f.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	var out := []
	for a: Array[float] in [g, c, p, f]: a.sort(); out.append(a[a.size() / 2])
	return out

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	var vp := get_viewport(); RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true); main.panel.visible = false
	var env: Environment = main.atmo.env; var sun: DirectionalLight3D = main.atmo.sun; var rs := RenderingServer
	var fx: Array[Node] = main.find_children("*", "GPUParticles3D", true, false)
	var tests := {
		"kantutj. av": [func() -> void: vp.msaa_3d = Viewport.MSAA_DISABLED, func() -> void: vp.msaa_3d = Viewport.MSAA_4X],
		"kantutj. 2x": [func() -> void: vp.msaa_3d = Viewport.MSAA_2X, func() -> void: vp.msaa_3d = Viewport.MSAA_4X],
		"skuggkarta 4096": [func() -> void: rs.directional_shadow_atlas_set_size(4096, true), func() -> void: rs.directional_shadow_atlas_set_size(8192, true)],
		"skuggkarta 2048": [func() -> void: rs.directional_shadow_atlas_set_size(2048, true), func() -> void: rs.directional_shadow_atlas_set_size(8192, true)],
		"skuggfilter lågt": [func() -> void: rs.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW), func() -> void: rs.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)],
		"2 skuggsteg": [func() -> void: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, func() -> void: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS],
		"skuggor av": [func() -> void: sun.shadow_enabled = false, func() -> void: sun.shadow_enabled = true],
		"sken av": [func() -> void: env.glow_enabled = false, func() -> void: env.glow_enabled = true],
		"himmel av": [func() -> void: env.background_mode = Environment.BG_COLOR, func() -> void: env.background_mode = Environment.BG_SKY],
		"tusch av": [func() -> void: main.comic.visible = false, func() -> void: main.comic.visible = true],
		"filter av": [func() -> void: main.atmo.post.visible = false, func() -> void: main.atmo.post.visible = true],
		"HUD av": [func() -> void: main.hud.visible = false, func() -> void: main.hud.visible = true],
		"partiklar av": [func() -> void: for n: Node3D in fx: n.visible = false, func() -> void: for n: Node3D in fx: n.visible = true],
		"snö av": [func() -> void: main.terrain.visible = false, func() -> void: main.terrain.visible = true],
		"kulisser av": [func() -> void: main.scenery.visible = false, func() -> void: main.scenery.visible = true],
		"spelaren av": [func() -> void: main.vis.visible = false, func() -> void: main.vis.visible = true],
		"andra åkare av": [func() -> void: main.rivals.visible = false, func() -> void: main.rivals.visible = true],
		"upplösning 75%": [func() -> void: vp.scaling_3d_scale = 0.75, func() -> void: vp.scaling_3d_scale = 1.0],
		"upplösning 50%": [func() -> void: vp.scaling_3d_scale = 0.5, func() -> void: vp.scaling_3d_scale = 1.0],
	}
	var sum := {}
	for s: float in [125.0, 375.0]:
		await at(s, 0.0, 0.0); await secs(1.2)
		get_tree().paused = true; process_mode = PROCESS_MODE_ALWAYS # samma bild hela tiden
		var base := await measure()
		print("  s%d allt på: gpu %.2f, ritning cpu %.2f ms, ritanrop %d, trianglar %d" % [s, base[0], base[1], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		for k: String in tests:
			(tests[k][0] as Callable).call(); var m := await measure(24); (tests[k][1] as Callable).call()
			sum[k] = sum.get(k, []) + ["gpu %+.2f cpu %+.2f" % [m[0] - base[0], m[1] - base[1]]]
		var again := await measure()
		print("  kontroll: gpu %.2f cpu %.2f" % [again[0], again[1]])
		get_tree().paused = false
	for k: String in sum: print("  %-18s %s" % [k, "   |   ".join(sum[k])])
	await at(60, 0.0, 12.0); await secs(1.0); var run_ := await measure(200)
	print("  i farten med 8 åkare: gpu %.2f, ritning cpu %.2f, skript per bild %.2f, fysik per steg %.2f ms (120 steg/s)" % run_)
	main.rivals.enable(false); await secs(0.5); await at(60, 0.0, 12.0); await secs(1.0); run_ = await measure(200)
	print("  i farten ensam:       gpu %.2f, ritning cpu %.2f, skript per bild %.2f, fysik per steg %.2f ms" % run_)
