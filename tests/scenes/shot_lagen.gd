extends TestHarness
## Fps i farten med åtta åkare på varje grafikläge: lagen:hill, lagen:street. Kör utan --fixed-fps.
func before() -> void:
	main.course_id = "street" if part == "street" else "hill"
	main.riders = 8
func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080)); main.panel.visible = false
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	for k in [2, 1, 0]:
		main.atmo.set_quality(k); var g: Array[float] = []; var t: Array[float] = []
		for s: float in [60, 125, 230, 375, 500]:
			await at(s, 0.0, 12.0); await secs(0.35); var last := Time.get_ticks_usec()
			for i in 70:
				await get_tree().process_frame; var now := Time.get_ticks_usec(); t.append((now - last) / 1000.0); last = now
				g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		var sum := 0.0
		for v in t: sum += v
		g.sort(); t.sort()
		print("  %-7s fps snitt %.0f, sämsta procenten %.0f fps, grafikkort %.2f ms (värst %.2f)" % [Atmosphere.QUALITY[k].name, 1000.0 * t.size() / sum, 1000.0 / t[int(t.size() * 0.99)], g[g.size() / 2], g[int(g.size() * 0.98)]])
