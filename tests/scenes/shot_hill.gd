extends TestHarness
## Bilder från The Hill: --shot hill:<del>. bild = fasta kameror, uppe = hela backen från luften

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
		"kamera": # spelets egen kamera på väg mot hoppen
			for id: String in ["morfar", "gammelmorfar", "big"]:
				var k: SnowField.Kicker = main.course.kicker_by_id[id]
				await at(k.s0 - 75.0, k.x, 21.0)
				for d: float in [-34.0, -10.0, 8.0, k.ramp + 12.0]:
					await until(func() -> bool: return -rider.global_position.z > k.s0 + d, 8.0); await shot("hill_k_%s_%d" % [id, int(d) + 40])
	Game.quit()


func _mega_look() -> void:
	for id: String in ["morfar", "gammelmorfar"]:
		var k: SnowField.Kicker = main.course.kicker_by_id[id]; var sd := -1.0 if id == "morfar" else 1.0
		await at(k.s0 - 60.0, 0)
		await look(id, Vector3(-sd * 3.0, 3.2, k.s0 - 26.0), Vector3(sd * 4.0, 2.0, k.lip), 62)
		await look(id + "_stol", Vector3(sd * 12.0, 6, k.lip - 34.0), Vector3(k.x + MegaLook.SEAT[k.title].x, 4, k.lip - 7.0), 58)


func _all() -> void:
	for a: Array in [["r_mitten", Vector3(4, 4, 272), Vector3(-1, 0, 305)], ["r_long", Vector3(-6, 4, 584), Vector3(1, 0, 625)], ["r_ormen", Vector3(5, 6, 880), Vector3(0, 0, 925)], ["r_trossen", Vector3(11, 5, 700), Vector3(17, 0, 745)],
			["r_mormor", Vector3(-12, 5, 990), Vector3(-18, 0, 1035)], ["stora", Vector3(-1, 6, 384), Vector3(-6, 0, 430)], ["mal", Vector3(4, 6, 1140), Vector3(0, 2, 1185)], ["uppifran", Vector3(30, 60, 640), Vector3(0, 0, 780)]]:
		await at(a[1].z, a[1].x); await look(a[0], a[1], a[2], 65)


## Fast kamera från sidan. Bilderna läggs ihop till en sekvens av shots/h/sekvens.py, åkarens plats i bilden skrivs ut.
func _side() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080)); await secs(0.2)
	for a: Array in [["morfar", Vector3(40, 15, 40), Vector3(-4, 1, 36)], ["gammelmorfar", Vector3(-38, 15, 46), Vector3(4, 1, 36)]]:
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
