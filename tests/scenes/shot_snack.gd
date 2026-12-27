extends TestHarness
## Snacket mellan åkarna i bild. --shot snack:start, :start_hamnd, :om (omkörning), :fall, :krock, :tavla, :meny, :film (för --write-movie)

func before() -> void:
	main.course_id = "street" if part.begins_with("s_") else "hill"


func _input(e: InputEvent) -> void:
	if e.device != pad and (e is InputEventJoypadButton or e is InputEventJoypadMotion): get_viewport().set_input_as_handled()


func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	DisplayServer.window_set_size(Vector2i(1920, 1080)); main.panel.visible = false
	var c: Contest = main.contest; var rv: Rivals = main.rivals; var t: RivalTalk = main.talk
	var m: Menu = main.menu
	m.set_process_input(false); m.set_process_unhandled_input(false)
	Game.data.goofy = true
	var p := part.trim_prefix("s_")
	if p in ["start_hamnd", "tavla", "meny", "film"]: Game.data.grudges = {"Slasken": {"heat": 1, "times": 1, "pts": 41250, "where": "street"}}
	match p:
		"start", "start_hamnd":
			c.start(); await secs(0.75); await shot("v_rival_%s1" % part); await secs(1.5); await shot("v_rival_%s2" % part)
			await secs(1.9); await shot("v_rival_%s3" % part)
		"om": await _pass(rv, t)
		"fall", "krock": await _fall(rv, t, p == "krock")
		"tavla", "meny":
			var f := m.front
			if p == "meny":
				f.open("contest"); await _wait(1.5); f.choose("contest"); await _wait(2.0); await shot("v_rival_meny"); return
			c.start(); await until(func() -> bool: return c.phase == Contest.Phase.RUN, 6.0); await secs(1.0)
			main.session.tracker.total = 152400
			var k := 0
			for r in rv.list: r.tracker.total = [88400, 171300, 143900, 61200, 214500, 120700, 97400, 130800][k]; r.edge = 1.0; k += 1
			c.left = 95.0; m.open_pause(); await _wait(0.6); await shot("v_rival_tavla_paus"); m.close()
			c.left = 0.1
			for i in 1200:
				await get_tree().process_frame
				if i == 100: await shot("v_rival_slut")
				if f.page == "result" and not f.busy: break
			await _wait(3.2); await shot("v_rival_tavla_slut")
		"film":
			c.start()
			var bot := RideBot.new(self)
			for q: Array in [[0, 0], [42, 0], [88, 6], [142, -6], [186, 0], [360, 0], [800, 0]]: bot.way.append(Vector2(q[0], q[1]))
			await until(func() -> bool: return c.phase == Contest.Phase.RUN, 5.0)
			for i in 120 * 13: await bot.drive()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _pass(rv: Rivals, t: RivalTalk) -> void:
	var n := 0
	for s: float in [60.0, 200.0]:
		rv.start(4); t._quiet = 0.0
		await at(s, main.field.center(s), 12.0)
		var i := 0
		for r in rv.list:
			r.fresh_run(); r.brain.hold = false
			rv._put(r, s + [-5.0, 7.0, 30.0, 42.0][i], [18.0, 9.0, 12.0, 12.0][i]); i += 1
		await until(func() -> bool: return t._live.size() > 0, 4.0); n += 1
		await secs(0.35); await shot("v_rival_%s%d" % [part, n]); await secs(0.8); await shot("v_rival_%s%db" % [part, n])
		await secs(1.0); t.hush(); t._spoke.clear(); rv.stop()


func _fall(rv: Rivals, t: RivalTalk, crash: bool) -> void:
	for k in 2:
		rv.start(3); t._quiet = 0.0
		var s := 80.0 + 150.0 * k; var x: float = main.field.center(s)
		await at(s, x, 14.0)
		var i := 0
		for r in rv.list:
			r.fresh_run(); r.brain.hold = false; r.launch(Vector3(x + [3.0, -3.2, 5.0][i], 0, -s - [7.0, 10.0, 16.0][i]), 9.0); i += 1
		if crash:
			var v := rv.list[k]; v.brain.peers.clear(); v.launch(Vector3(x, 0, -s - 4.0), 3.0); v.calm = 0.0
			await until(func() -> bool: return rider.state == RiderBody.State.BAIL, 3.0)
		else:
			await secs(0.25)
			if k == 0: rider.do_bail("Caught an edge")
			else: rv.list[2].do_bail("Caught an edge")
		await secs(0.75); await shot("v_rival_%s%d" % [part, k + 1]); await secs(0.9); await shot("v_rival_%s%db" % [part, k + 1])
		await secs(1.0); t.hush(); t._spoke.clear()
