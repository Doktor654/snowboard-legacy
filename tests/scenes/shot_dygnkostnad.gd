extends TestHarness
## Grafikkortets tid per bild på Low och High, med och utan pannlampa: --shot dygnkostnad:hill_day, hill_night, berget_night. Kör utan --fixed-fps.

func before() -> void:
	main.course_id = part.get_slice("_", 0); Game.data.hours = {main.course_id: part.get_slice("_", 1)}


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	main.panel.visible = false; main.menu.visible = false
	for q: int in [0, 2]:
		Game.data.quality = q; main.atmo.set_quality(q)
		for on: bool in [false, true]:
			Game.data.lamp = on; main.lamp.fit(); var all: Array[String] = []
			for s: float in ([330.0, 640.0] if main.course_id == "hill" else [300.0, 1100.0]):
				await at(s, main.field.center(s), 12.0); await secs(0.6)
				var g: Array[float] = []; var c: Array[float] = []
				for i in 90:
					await get_tree().process_frame
					g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
				g.sort(); c.sort(); all.append("%.2f/%.2f" % [g[45], c[45]])
			print("  KOST %s %s lampa %s  gpu/cpu ms  %s" % [part, "Low" if q == 0 else "High", on, ", ".join(all)])
