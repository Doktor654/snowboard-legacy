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
			rv.start(8, true); rv.player.visible = false; main.vis.visible = false
			var s := 60.0 if part == "gang_dag" else 262.0
			for i in 8:
				var p := on(s, (i - 3.5) * 1.15, 0); rv.list[i].place(p, 0.35); rv.list[i].vis.force_pose = "ride"
			rv.set_process(false)
			for r in rv.list: r.vis.show_me = true; r.vis.stride = 1; r.vis.force_pose = ""
			for k in 2:
				var c := cam(on(s + 4.6, (-2.4 if k == 0 else 2.4) , 1.3), on(s, (-2.3 if k == 0 else 2.3), 0.95), 50.0)
				main.comic.crew(rv.list)
				await secs(0.5); main.comic.crew(rv.list); await secs(0.05); await shot("rivals_%s%d" % [part, k + 1]); c.queue_free()
		"trick", "rail": await _hunt(rv, part == "rail")
		"krock": await _krock(rv)
		"gatan": await _gatan(rv)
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


## Kör ett åk och tar en bild när någon är mitt i ett trick eller på ett räcke
func _hunt(rv: Rivals, rail: bool) -> void:
	await at(-10.0, 0.0); main.vis.visible = false
	rv.start(8, true); rv.go()
	var c := cam(Vector3.ZERO, Vector3.FORWARD, 42.0); var n := 0; var last := {}
	for i in 120 * 50:
		await ticks(1)
		for r in rv.list:
			if n >= 8 or i - last.get(r, -999) < 700: continue
			var ok: bool = (r.state == RiderBody.State.GRIND and r.grind.time > 0.5 and r.grind.dist < r.grind.rail.length - 3.0) if rail \
				else (r.state == RiderBody.State.AIR and r.grab != RiderInput.Grab.NONE and r.air_time > 0.45 and r.land_eta > 0.3)
			if not ok: continue
			last[r] = i; n += 1
			var side := -1.0 if r.global_position.x > main.field.center(r.s()) else 1.0
			for k in 5: # kameran följer med några bilder så att pose och tusch hinner ikapp
				var q := r.prev_pos.lerp(r.global_position, Engine.get_physics_interpolation_fraction()); c.look_at_from_position(q + Vector3(side * 3.0, 0.5, -3.4), q + Vector3(0, 0.8, 0)); await get_tree().process_frame
			print("  %d %s %s s%.0f" % [n, r.info.name, r.tracker.live_name, r.s()])
			await shot("rivals_%s%d" % [part, n])
			c.position = Vector3(0, 60, 0)
		if n >= 8: return


## Flera åkare tätt på Gågatan, sedda framifrån med gatan bakom
func _gatan(rv: Rivals) -> void:
	await at(-10.0, 0.0); main.vis.visible = false
	rv.start(8, true); rv.go()
	for i in rv.list.size():
		var s := 178.0 + i * 3.4; var r := rv.list[i]
		r.launch(Vector3(main.field.center(s) + [-3.5, 2.5, -0.5, 4.5, -5.0, 1.0, -2.5, 3.5][i], 0, -s), 9.0 - i * 0.15)
	var c := cam(Vector3.ZERO, Vector3.FORWARD, 48.0)
	for k in 4:
		for q in 45:
			var m := Vector3.ZERO
			for r in rv.list: m += r.global_position / rv.list.size()
			var z := m.z - 16.0; var x: float = main.field.center(-z)
			c.look_at_from_position(Vector3(x + 1.5, main.field.height(x + 1.5, z) + 1.5, z), m + Vector3(0, 1.0, 0)); await get_tree().process_frame
		await shot("rivals_gatan%d" % (k + 1))


## Spelaren kör in i någon bakifrån på Gågatan, sedd ur spelets egen kamera och från sidan
func _krock(rv: Rivals) -> void:
	rv.start(5)
	for k in 2:
		var s := 146.0 + k * 118.0; var x: float = main.field.center(s)
		await at(s, x, 13.0)
		for i in rv.list.size():
			var r := rv.list[i]; r.fresh_run(); r.brain.hold = false
			rv._put(r, s + 9.0 + 9.0 * i, 6.0)
		var v := rv.list[3 if k == 0 else 1]
		v.brain.peers.clear(); v.launch(Vector3(x + 0.1, 0, -s - 4.0), 3.0); v.calm = 0.0; rider.velocity = Vector3(0, 0, -17.0); rider.heading = 0.0
		print("  krock ", await until(func() -> bool: return rider.state == RiderBody.State.BAIL, 3.0))
		var c: Camera3D = null
		if k == 1: c = cam(rider.global_position + Vector3(-3.6, 1.1, -3.4), rider.global_position + Vector3(0, 0.7, -0.8), 50.0)
		for q in 4:
			await secs([0.12, 0.2, 0.25, 0.35][q])
			if c: c.look_at_from_position(rider.global_position + Vector3(-3.6, 1.1, -3.4), (rider.global_position + v.global_position) * 0.5 + Vector3(0, 0.6, 0))
			await shot("rivals_krock%d" % (k * 4 + q + 1))
		if c: c.queue_free()
		await secs(1.5)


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
