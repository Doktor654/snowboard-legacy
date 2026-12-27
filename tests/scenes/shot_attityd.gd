extends TestHarness
## De andra åkarnas hållning och gester. --shot attityd:gang (alla åtta i farten, fyra och fyra), :start (hur de står), :gester

func before() -> void:
	main.course_id = "hill"


func cam(at_: Vector3, to: Vector3, fov := 40.0) -> Camera3D:
	var c := Camera3D.new(); add_child(c); c.far = 2000; c.fov = fov
	c.look_at_from_position(at_, to); c.make_current()
	return c


func on(s: float, x: float, y: float) -> Vector3:
	var f: SnowField = main.field; var q := f.center(s) + x
	return Vector3(q, f.height(q, -s) + y, -s)


func run() -> void:
	main.panel.visible = false; main.hud.visible = false; main.vis.visible = false
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var rv: Rivals = main.rivals
	rv.start(8, true); rv.set_process(false); rv.set_physics_process(false)
	var moving := part == "gang"
	for i in 8:
		var r := rv.list[i]
		r.set_physics_process(false)
		r.place(on(60.0, (1.5 - i % 4) * 1.6, 0), -1.15 if r.info.goofy else 1.15) # bröstet mot kameran
		r.waiting = not moving; r.brain.hold = true
		if moving:
			r.velocity = RiderBody.yaw_dir(r.heading) * 13.0; r.heading = r.heading
			r.tuck = 1.0 if r.info.get("fast", false) else 0.4
		r.vis.show_me = true; r.vis.stride = 1
	if part == "ark": # en i taget på samma plats, sätts ihop med tests/ark_attityd.py
		for r in rv.list: r.vis.show_me = false; r.place(on(60.0, 0.0, 0.0), -1.25 if r.info.goofy else 1.25)
		for moving_: bool in [true, false]:
			for i in 8:
				var r := rv.list[i]; r.waiting = not moving_; r.vis.show_me = true
				if moving_: r.velocity = RiderBody.yaw_dir(r.heading) * 13.0; r.tuck = 1.0 if r.info.get("fast", false) else 0.4
				var c := cam(on(64.4, 0.0, 1.05), on(60.0, 0.0, 0.9), 32.0)
				for q in 60: main.comic.crew([r] as Array[Rival]); await get_tree().process_frame
				await shot("ark_%s%d" % ["fart" if moving_ else "still", i]); r.vis.show_me = false; c.queue_free()
		return
	if part == "gester":
		var c := cam(on(66.2, 0.0, 1.35), on(60.0, 0.0, 0.95), 36.0)
		for g: Array in [["wave", "fist", "point", "clap"], ["facepalm", "shrug", "knuckles", "belly"]]:
			for i in 8:
				rv.list[i].vis.show_me = i < 4
				rv.list[i].vis.manner.act(g[i % 4], 9.0)
			for q in 70:
				main.comic.crew(rv.list.slice(0, 4)); await get_tree().process_frame
			await shot("v_rival_gest_%s" % g[0])
		c.queue_free()
		return
	for k in 2:
		for i in 8: rv.list[i].vis.show_me = i / 4 == k
		var c := cam(on(66.2, 0.0, 1.35), on(60.0, 0.0, 0.95), 36.0)
		for q in 70:
			main.comic.crew(rv.list.slice(k * 4, k * 4 + 4)); await get_tree().process_frame
		await shot("v_rival_%s%d" % [part, k + 1]); c.queue_free()
