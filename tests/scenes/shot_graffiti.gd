extends TestHarness
## Graffitispåren: --shot graffiti:spel (vanliga kameran), graffiti:niva (uppifrån per nivå), graffiti:brador

func fake(n: int) -> void:
	var t: TrickTracker = main.session.tracker
	t.reset_run()
	for i in n: t._add({"kind": "air", "name": "T%d" % i, "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})
	t.combo_left = 60.0


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	if part == "spel": DisplayServer.window_set_size(Vector2i(1920, 1080))
	call(part); await done


signal done

func spel() -> void:
	main.vis.apply_look(Looks.DEFAULT.merged({"board": 4, "jacket": 4, "pants": 5}, true)); Game.data.look.board = 4
	await at(60, -5, 15.0); fake(5); await secs(0.6)
	for i in 4:
		left(-0.95 if i % 2 else 0.95); await secs(0.75); await shot("graf_spel_%d" % i)
	left(0); await secs(0.4); var c := Camera3D.new(); main.add_child(c); c.fov = 60
	var p: Vector3 = main.vis.global_position
	c.look_at_from_position(p + Vector3(2.0, 3.2, -4.5), p + Vector3(0, 0, 9)); c.make_current()
	await secs(0.02); await shot("graf_spel_4"); done.emit()


func niva() -> void:
	var c := Camera3D.new(); main.add_child(c); c.fov = 50
	for n: int in [2, 3, 4, 6]:
		await at(60, 0, 12.0); fake(n); await secs(0.3); left(0.5); await secs(0.6); left(-0.5); await secs(0.5)
		var p: Vector3 = main.vis.global_position
		c.look_at_from_position(p + Vector3(1.5, 6.0, 1.0), p + Vector3(0, 0, 4)); c.make_current()
		await secs(0.02); await shot("graf_niva_%d" % n); main.cam.make_current()
		main.terrain.clear_tracks(); await secs(0.1)
	done.emit()


func brador() -> void:
	var c := Camera3D.new(); main.add_child(c); c.fov = 40
	for b in 14:
		Game.data.look.board = b
		await at(60, 0, 12.0); fake(5); await secs(0.8)
		var p: Vector3 = main.vis.global_position
		c.look_at_from_position(p + Vector3(0, 5.0, 3.0), p + Vector3(0, 0, 3.4)); c.make_current()
		await secs(0.02); await shot("graf_brada_%02d" % b); main.cam.make_current()
		main.terrain.clear_tracks(); await secs(0.1)
	done.emit()
