extends TestHarness
## Mäter bildtakten i 1920x1080 utan vsync medan boten åker banan. Kör utan --fixed-fps.
const C := preload("res://tests/test_course.gd")
var t: Array[float] = []
var last := 0

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if last: t.append((now - last) / 1000.0)
	last = now

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main.panel.visible = false
	await secs(2.0)
	t.clear()
	var bot := RideBot.new(self); bot.way.assign(C.LEFT)
	var gpu := 0.0; var n := 0; var worst_at := {}
	var c0 := 0
	while -rider.global_position.z < 640.0 and t.size() < 60000:
		await bot.drive()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); n += 1
		for i in range(c0, t.size()):
			if t[i] > 14.0: worst_at["%d" % int(-rider.global_position.z)] = snappedf(t[i], 0.1)
		c0 = t.size()
	var s := t.duplicate(); s.sort()
	var sum := 0.0
	for v in s: sum += v
	print("  fps snitt %.0f, median %.1f ms, 99%% %.1f ms, värst %.1f ms, gpu %.1f ms, bilder %d" % [1000.0 * s.size() / sum, s[s.size() / 2], s[int(s.size() * 0.99)], s[-1], gpu / n, s.size()])
	print("  ritanrop %d, trianglar %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	print("  hack över 14 ms: ", worst_at)
