extends TestHarness
## Bilder från The Hill: --shot hill:<del>. mega och alla = fasta kameror, kamera = spelets egen, sida = ett hopp från sidan.
## Film med --write-movie: film_ake = spelets kamera från långa räcket till mål, film_sida = hoppen och räcket från sidan, film_stora = stora hoppet

func look(n: String, from: Vector3, to: Vector3, fov := 60.0) -> void: ## x, meter över marken, s
	var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = fov
	var f: SnowField = main.field
	c.look_at_from_position(Vector3(from.x, f.height(from.x, -from.z) + from.y, -from.z), Vector3(to.x, f.height(to.x, -to.z) + to.y, -to.z)); c.make_current()
	await secs(0.2); await shot("hill_" + n); c.queue_free()


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	match part.get_slice("_", 0):
		"mega": await _mega_look()
		"alla": await _all()
		"sida": await _side()
		"film": await _film(part.get_slice("_", 1))
		"kamera": # spelets egen kamera på väg mot hoppen
			for id: String in ["morfar", "gammelmorfar", "big"]:
				var k: SnowField.Kicker = main.course.kicker_by_id[id]
				await at(k.s0 - 75.0, k.x, 21.0)
				for d: float in [-34.0, -10.0, 8.0, k.ramp + 12.0]:
					await until(func() -> bool: return -rider.global_position.z > k.s0 + d, 8.0); await shot("hill_k_%s_%d" % [id, int(d) + 40])
	Game.quit()


func _mega_look() -> void:
	for id: String in ["morfar", "gammelmorfar"]:
		var k: SnowField.Kicker = main.course.kicker_by_id[id]; var sd := signf(MegaLook.SEAT[k.title].x)
		await at(k.s0 - 60.0, 0)
		await look(id, Vector3(-sd * 3.0, 3.2, k.s0 - 26.0), Vector3(sd * 4.0, 2.0, k.lip), 62)
		await look(id + "_stol", Vector3(sd * 12.0, 6, k.lip - 34.0), Vector3(k.x + MegaLook.SEAT[k.title].x, 4, k.lip - 7.0), 58)


func _all() -> void:
	for a: Array in [["r_mitten", Vector3(4, 4, 272), Vector3(-1, 0, 305)], ["r_long", Vector3(-6, 4, 584), Vector3(1, 0, 625)], ["r_ormen", Vector3(5, 6, 890), Vector3(0, 0, 935)], ["r_trossen", Vector3(11, 5, 708), Vector3(17, 0, 753)],
			["r_mormor", Vector3(-12, 5, 1016), Vector3(-18, 0, 1060)], ["stora", Vector3(-1, 6, 384), Vector3(-6, 0, 430)], ["mal", Vector3(4, 6, 1180), Vector3(0, 2, 1225)], ["uppifran", Vector3(30, 60, 640), Vector3(0, 0, 780)]]:
		await at(a[1].z, a[1].x); await look(a[0], a[1], a[2], 65)


## Fast kamera från sidan. Bilderna läggs ihop till en sekvens av shots/h/sekvens.py, åkarens plats i bilden skrivs ut.
func _side() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080)); await secs(0.2)
	for a: Array in [["morfar", Vector3(40, 15, 40), Vector3(-4, 1, 36)], ["gammelmorfar", Vector3(40, 16, 46), Vector3(-4, 1, 38)]]:
		if "_" in part and part.get_slice("_", 1) != a[0]: continue
		var k: SnowField.Kicker = main.course.kicker_by_id[a[0]]; var f: SnowField = main.field
		var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = 62.0; var o: Vector3 = a[1]; var to: Vector3 = a[2]
		c.look_at_from_position(Vector3(o.x, f.height(0, -k.lip - o.z) + o.y, -k.lip - o.z), Vector3(to.x, f.height(0, -k.lip - to.z) + 6.0, -k.lip - to.z)); c.make_current()
		await at(k.lip - 84.0, k.x, 27.5); left(0, -0.8); await secs(0.5); await shot("hill_q_%s_0" % a[0])
		await until(func() -> bool: return -rider.global_position.z > k.lip - 15.0, 8.0); button(JOY_BUTTON_A, true)
		await until(func() -> bool: return -rider.global_position.z > k.lip - 1.6, 8.0); left(0.8 if a[0] == "morfar" else 0.0, 0.0 if a[0] == "morfar" else 0.8); button(JOY_BUTTON_A, false)
		for i in range(1, 11):
			await secs(0.38); right(1 if i < 8 else 0)
			if i == 5: left(0)
			var q := c.unproject_position(rider.global_position + Vector3.UP * 0.9); print("  sek %s %d %.0f %.0f %s" % [a[0], i, q.x, q.y, rider.state]); await shot("hill_q_%s_%d" % [a[0], i])
		left(0); right(0); await until(func() -> bool: return rider.state != RiderBody.State.AIR, 5.0); c.queue_free()


func mark(n: String) -> void:
	print("  film %s %d" % [n, Engine.get_frames_drawn()])


func _film(which: String) -> void:
	match which:
		"stora": await _pass("big", 26.0, Vector2.ZERO, 0.0, Vector3(25, 8, 26))
		"sida":
			await _pass("morfar", 27.5, Vector2(3, 0), 0.0, Vector3(25, 8, 40))
			await _pass("gammelmorfar", 26.0, Vector2(0, 2), 0.0, Vector3(25, 9, 44))
			await _rail_pass("trossen", Vector3(9, 2.6, 34))
		"ake":
			var bot := RideBot.new(self); var way: Array[Vector2] = [Vector2(570, 0), Vector2(596, 0), Vector2(652, 1.6), Vector2(690, 0), Vector2(1400, 0)]; bot.way = way
			var c: Course = main.course; bot.jumps = [c.kicker_by_id["morfar"].lip - 1.6, c.kicker_by_id["gammelmorfar"].lip - 1.6]
			await at(572, 0, 17.0); await secs(0.2); mark("ake_start"); var todo := [[Vector2(2, 0), Vector2(1, 0)], [Vector2(0, 2), Vector2(-1, 0)]]
			while -rider.global_position.z < c.finish_s + 8.0:
				if rider.state == RiderBody.State.AIR and rider.land_eta > 2.0 and todo.size() and bot.jumps.size() < todo.size():
					var w: Array = todo.pop_front(); await trick(w[0], w[1], 0.0); await secs(0.05)
				else:
					bot.tuck = todo.size() == 2 and -rider.global_position.z > 655.0 and -rider.global_position.z < 690.0
					await bot.drive()
			mark("ake_slut")


## Vrider tills varven är nästan klara, släpper och håller i grabben till strax före landning
func trick(turns: Vector2, grab: Vector2, wait: float) -> void:
	await secs(wait)
	while rider.state == RiderBody.State.AIR:
		var k := (1.0 - exp(-rider.t.spin_drag * clampf(rider.land_eta, 0.0, 0.5))) / rider.t.spin_drag
		left(0.0 if absf(rider.spin + rider.spin_rate * k) >= turns.x * TAU - 0.25 else 1.0, 0.0 if absf(rider.flip + rider.flip_rate * k) >= turns.y * TAU - 0.3 else 1.0)
		var on := rider.land_eta > 0.45 and rider.air_time > 0.25
		right(grab.x if on else 0.0, grab.y if on else 0.0); await ticks(1)
	left(0); right(0)


## Ett hopp från en fast plats vid sidan, kameran vrider sig efter åkaren
func _pass(id: String, v: float, turns: Vector2, off: float, eye: Vector3) -> void:
	var k: SnowField.Kicker = main.course.kicker_by_id[id]; var f: SnowField = main.field
	await at(k.lip - 60.0, k.x + off, v); left(0, -0.8)
	var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = 48.0; c.position = Vector3(k.x + eye.x, f.height(k.x, -k.lip - eye.z) + eye.y, -k.lip - eye.z)
	var aim := [Vector3(k.x, f.height(k.x, -k.lip) + 1.0, -k.lip + 8.0)]; c.look_at(aim[0]); c.make_current(); await secs(0.1); mark(id + "_start") # aim i en lista, annars får funktionen en egen kopia
	var follow := func() -> void:
		var want := rider.global_position + Vector3(0, 0.5, -3.0)
		if -rider.global_position.z > k.lip - 12.0: aim[0] = (aim[0] as Vector3).lerp(want, 0.05)
		c.look_at(aim[0])
	while -rider.global_position.z < k.lip - 1.6 and rider.state != RiderBody.State.BAIL:
		button(JOY_BUTTON_A, -rider.global_position.z > k.lip - 16.0); follow.call(); await ticks(1)
	button(JOY_BUTTON_A, false); left(0)
	get_tree().physics_frame.connect(follow)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 1.0); await trick(turns, Vector2(1, 0), 0.0)
	await secs(1.2); mark(id + "_slut"); get_tree().physics_frame.disconnect(follow); c.queue_free()


func _rail_pass(id: String, eye: Vector3) -> void:
	var g: GrindRail = main.course.rail_by_id[id]; var p := g.points[0]; var f: SnowField = main.field
	await at(-p.z - 14.0, p.x, 16.0)
	var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = 52.0; var q := Vector3(p.x - eye.x, 0, p.z - eye.z); c.position = Vector3(q.x, f.height(q.x, q.z) + eye.y, q.z); c.make_current(); mark(id + "_start")
	var bot := RideBot.new(self); var way: Array[Vector2] = [Vector2(0, p.x), Vector2(1400, p.x)]; bot.way = way
	for i in 120 * 7:
		c.look_at(rider.global_position + Vector3.UP * 0.6); await bot.drive()
		if -rider.global_position.z > -g.points[-1].z + 12.0: break
	mark(id + "_slut"); c.queue_free()
