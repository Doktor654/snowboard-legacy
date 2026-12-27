extends TestHarness
## Vad inspelningen, spöket och filmen kostar per bild: --shot kamkostnad:hill_0 (bana och kvalitet 0-2)

func before() -> void: main.course_id = part.get_slice("_", 0)

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	main.panel.visible = false; Game.data.quality = int(part.get_slice("_", 1)); main.atmo.set_quality(Game.data.quality)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var g: Ghost = main.ghost; var rec: RideRecorder = main.recorder
	main.session.restart_top(); await secs(0.3); rider.waiting = false; rider.velocity = Vector3.FORWARD * 6.0; await secs(5.0)
	g._use(g.run.clip(g.run.first(), g.run.last()), 1000, 5.0, {})
	for turn in 2: # två varv, så att uppvärmningen inte räknas
		for k: String in ["utan allt", "inspelning", "inspelning och spöke"]:
			rec.set_process(k != "utan allt"); Game.data.ghost = k.ends_with("spöke"); g.enable(Game.data.ghost)
			main.session.restart_top(); await secs(0.3); rider.waiting = false; rider.velocity = Vector3.FORWARD * 4.5; await secs(1.6); left(0.1)
			var m := await _measure()
			if turn: print("  %s %s: %s, spöket %s" % [part, k, m, "%.2f" % g.vis.fade if g.vis and g.vis.visible else "borta"])
	Game.data.ghost = false; g.enable(false)
	rec.set_process(true); await at(200, 0, 14.0); await secs(4.0)
	main.film.clip = {"tape": rec.ring.clip(rec.now - 3.8, rec.now), "up": rec.now - 2.5, "down": rec.now - 1.2, "name": "Test", "points": 1}
	var t0 := Time.get_ticks_usec(); main.film.start(); print("  film start %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for s in 2:
		if not main.film.on: break
		main.film._shot = s - 1; main.film._next()
		for i in 20: await get_tree().process_frame
		print("  %s film %s: %s" % [part, main.film.plan.shots[main.film._shot].kind, await _measure()])
	main.film.stop()


func _measure() -> String:
	var vp := get_viewport().get_viewport_rid(); var a: Array[float] = []; var b: Array[float] = []; var c: Array[float] = []
	for i in 80:
		await get_tree().process_frame
		a.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		b.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()); c.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	a.sort(); b.sort(); c.sort()
	return "gpu %.2f ms, rita %.2f, skript %.2f" % [a[40], b[40], c[40]]
