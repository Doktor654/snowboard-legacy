extends TestHarness
## Vad en bild kostar i farten på en bana: --shot takt:berget_2 (bana och kvalitet 0-2). Ett dygn av siffror behövs inte: fyra ställen, 60 bilder var.

func before() -> void: main.course_id = part.get_slice("_", 0)

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	main.panel.visible = false; Game.data.quality = int(part.get_slice("_", 1)); main.atmo.set_quality(Game.data.quality)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var all: Array[float] = []; var line := []
	for s: float in ([125.0, 470.0, 760.0, 825.0, 1010.0] if main.course.id == "berget" else [60.0, 200.0, 330.0, 480.0]):
		await at(s, 0.0, 14.0); await secs(0.7); left(0.8)
		var g: Array[float] = []; var c: Array[float] = []
		for i in 60:
			await get_tree().process_frame
			g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu() + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		left(0); g.sort(); c.sort(); all.append(g[30]); line.append("s%.0f gpu %.2f cpu %.2f anrop %d tri %dk" % [s, g[30], c[30], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	print("  %s: %s" % [part, "  |  ".join(line)])
