extends TestHarness
## Grafikkortets tid per bild i 1920x1080 vid åtta platser. gpu = backen, gpu:street = gatan. Kör utan --fixed-fps.

func before() -> void:
	main.course_id = "street" if part == "street" else "hill"

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	main.panel.visible = false
	var all: Array[String] = []; var worst := 0.0
	for s: float in [14, 60, 125, 165, 230, 300, 375, 440, 500]:
		await at(s, 0.0, 4.0); await secs(0.5)
		var g: Array[float] = []; var c: Array[float] = []
		for i in 90:
			await get_tree().process_frame
			g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		g.sort(); c.sort(); worst = maxf(worst, g[45]); all.append("%d: %.1f/%.1f" % [s, g[45], c[45]])
	print("  gpu/cpu ms  ", ", ".join(all), "  värst gpu %.1f  ritanrop %d  trianglar %d" % [worst, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
