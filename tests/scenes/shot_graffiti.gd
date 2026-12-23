extends TestHarness
## Graffitispåren: --shot graffiti:spel (vanliga kameran), graffiti:niva (uppifrån per nivå), graffiti:brador, graffiti:land eller land+<bräda> (stänket och hur det försvinner)

func fake(n: int) -> void:
	var t: TrickTracker = main.session.tracker
	t.reset_run()
	for i in n: t._add({"kind": "air", "name": "T%d" % i, "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})
	t.combo_left = 60.0


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	if part == "spel": DisplayServer.window_set_size(Vector2i(1920, 1080))
	var arg := [int(part.get_slice("+", 1))] if "+" in part else []
	callv(part.get_slice("+", 0), arg)
	await done


signal done

func spel() -> void:
	main.vis.apply_look(Looks.DEFAULT.merged({"board": 4, "jacket": 4, "pants": 5}, true)); Game.data.look.board = 4
	await at(60, -5, 15.0); fake(8); await secs(0.6)
	for i in 4:
		left(-0.95 if i % 2 else 0.95); await secs(0.75); await shot("graf_spel_%d" % i)
	left(0); await secs(0.4); var c := Camera3D.new(); main.add_child(c); c.fov = 60
	var p: Vector3 = main.vis.global_position
	c.look_at_from_position(p + Vector3(2.0, 3.2, -4.5), p + Vector3(0, 0, 9)); c.make_current()
	await secs(0.02); await shot("graf_spel_4"); done.emit()


func niva() -> void:
	var c := Camera3D.new(); main.add_child(c); c.fov = 50
	for n: int in [5, 7, 9]:
		await at(60, 0, 12.0); fake(n); await secs(0.3); left(0.5); await secs(0.6); left(-0.5); await secs(0.5)
		var p: Vector3 = main.vis.global_position
		c.look_at_from_position(p + Vector3(1.5, 6.0, 1.0), p + Vector3(0, 0, 4)); c.make_current()
		await secs(0.02); await shot("graf_niva_%d" % n); main.cam.make_current()
		main.terrain.clear_tracks(); await secs(0.1)
	done.emit()


## Alla brädor, eller brador+14 för dem från och med 14. _h = uppifrån med åkriktningen uppåt, _s = spelets kamera
func brador(from := 0) -> void:
	var c := Camera3D.new(); main.add_child(c); c.fov = 40
	for b in range(from, Looks.ITEMS.board.size()):
		Game.data.look.board = b; main.vis.apply_look(Looks.DEFAULT.merged({"board": b}, true))
		for n: int in [5, 7, 9]:
			await at(60, 0, 12.0); fake(n); await secs(0.8); await shot("graf_brada_%02d_%d_s" % [b, n])
			var p: Vector3 = main.graffiti._pts[-1].pos # bandets främre ände
			c.look_at_from_position(p + Vector3(0, 8.4, 4.1), p + Vector3(0, 0, 3.0)); c.make_current()
			await secs(0.02); await shot("graf_brada_%02d_%d_h" % [b, n]); main.cam.make_current()
			main.session.tracker.reset_run(); await secs(0.05); main.terrain.clear_tracks()
	done.emit()


func land(b := 4) -> void:
	main.vis.apply_look(Looks.DEFAULT.merged({"board": b, "jacket": 4, "pants": 5}, true)); Game.data.look.board = b
	var c := Camera3D.new(); main.add_child(c); c.fov = 62
	await at(60, 0, 12.0); fake(9); await secs(0.5)
	button(JOY_BUTTON_A, true); await secs(0.3); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 1.0); await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3.0)
	main.session.tracker.combo_changed.emit(); await secs(0.10); await shot("graf_land_0"); await secs(0.35)
	var p: Vector3 = main.vis.global_position; await shot("graf_land_1")
	c.look_at_from_position(p + Vector3(2.4, 2.6, 0.5), p + Vector3(0, 0, 5.5)); c.make_current(); main.session.tracker.reset_run()
	await secs(1.0); await shot("graf_land_2")
	var g: Graffiti = main.graffiti; var born: float = g.bits[-1].born
	for i in 3:
		while g.now - born < 6.3 + i * 0.5: await get_tree().process_frame
		await shot("graf_land_%d" % (i + 3))
	done.emit()
