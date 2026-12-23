extends TestHarness
## De andra åkarna. --shot rivals:gata / :backe (gänget runt spelaren), :gpu / :s_gpu (kostnad med 0, 5 och 8, utan --fixed-fps),
## :trick, :rail, :krock, :gang (alla åtta på rad)

func before() -> void:
	main.course_id = "hill" if part in ["backe", "gpu", "trick", "gang_dag"] else "street"


func cam(at_: Vector3, to: Vector3, fov := 55.0) -> Camera3D:
	var c := Camera3D.new(); add_child(c); c.far = 2000; c.fov = fov
	c.look_at_from_position(at_, to); c.make_current()
	return c


func on(s: float, x: float, y: float) -> Vector3:
	var f: SnowField = main.field; var q := f.center(s) + x
	return Vector3(q, f.height(q, -s) + y, -s)


func run() -> void:
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1920, 1080)); main.hud.visible = false
	var rv: Rivals = main.rivals
	match part:
		"gpu", "s_gpu": await _gpu(rv)
		"gang", "gang_dag":
			rv.start(8, true); rv.player.visible = false; main.vis.visible = false; rv.tags = false
			var s := 60.0 if part == "gang_dag" else 262.0
			for i in 8:
				var p := on(s, (i - 3.5) * 1.15, 0); rv.list[i].place(p, 0.35); rv.list[i].vis.force_pose = "ride"
			rv.set_process(false)
			for r in rv.list: r.vis.show_me = true; r.vis.stride = 1; r.vis.force_pose = ""
			for k in 2:
				var c := cam(on(s + 4.6, (-2.4 if k == 0 else 2.4) , 1.3), on(s, (-2.3 if k == 0 else 2.3), 0.95), 50.0)
				main.comic.crew(rv.list)
				await secs(0.5); main.comic.crew(rv.list); await secs(0.05); await shot("rivals_%s%d" % [part, k + 1]); c.queue_free()
		"gata", "backe":
			rv.start(8)
			var i := 0
			for s: float in ([120.0, 160.0, 290.0, 420.0] if part == "gata" else [40.0, 180.0, 330.0, 480.0]):
				i += 1
				await at(s, main.field.center(s), 11.0)
				var a := 7.0
				for r in rv.list:
					r.fresh_run(); r.brain.hold = false; rv._put(r, s + a, 9.5); a += 6.5
				var bot := RideBot.new(self); bot.way.assign([Vector2(s, main.field.center(s)), Vector2(s + 60, main.field.center(s + 60))])
				for n in 170: await bot.drive()
				await shot("rivals_%s%d" % [part, i])


func _gpu(rv: Rivals) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var sum := {0: [0.0, 0.0, 0.0], 5: [0.0, 0.0, 0.0], 8: [0.0, 0.0, 0.0]}
	rv.start(8); await at(60, 0.0); await secs(2.0) # värm upp så att första platsen inte räknas dyrare
	for s: float in [60, 165, 300, 440]:
		var line := "  s%d " % s
		for n: int in [0, 5, 8, 0, 5, 8]:
			await at(s, main.field.center(s), 0.0)
			for i in rv.list.size(): # på rad framför kameran, som i en klunga
				var r := rv.list[i]; r.fresh_run(); r.brain.hold = true
				if i < n: rv._put(r, s + 5.0 + 6.0 * i, 0.0)
				r.vis.process_mode = Node.PROCESS_MODE_INHERIT if i < n else Node.PROCESS_MODE_DISABLED
				if i >= n: r.launch(Vector3(0, 0, 40.0), 0.0); r.vis.visible = false
			await secs(0.35)
			var g: Array[float] = []; var c: Array[float] = []
			for i in 50:
				await get_tree().process_frame
				g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); c.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
			g.sort(); c.sort()
			sum[n][0] += g[25]; sum[n][1] += c[25]; sum[n][2] += 1.0
			line += "| %d: %.1f/%.2f, %d anrop " % [n, g[25], c[25], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
		print(line)
	for n: int in sum: print("  %d ute: gpu %.2f ms, cpu %.2f ms  (+%.2f, +%.2f)" % [n, sum[n][0] / sum[n][2], sum[n][1] / sum[n][2], (sum[n][0] - sum[0][0]) / sum[n][2], (sum[n][1] - sum[0][1]) / sum[n][2]])
