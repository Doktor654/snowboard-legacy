extends TestHarness
## Tävlingen i bild: --shot contest:street eller contest:hill. Nedräkning, åkning, pausen, resultatet och banvalet.

func before() -> void:
	main.course_id = part.get_slice("_", 0)

func _input(e: InputEvent) -> void:
	if e.device != pad and (e is InputEventJoypadButton or e is InputEventJoypadMotion): get_viewport().set_input_as_handled()

func pic(file: String, s: float) -> void:
	await get_tree().create_timer(s).timeout
	await shot("contest_%s_%s" % [part, file])

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	DisplayServer.window_set_size(Vector2i(1920, 1080)); main.panel.visible = false
	var m: Menu = main.menu; var f := m.front; var c: Contest = main.contest
	m.set_process_input(false); m.set_process_unhandled_input(false)
	Game.data.best_score = 24850; Game.data.best_score_street = 18200
	Game.data.contest = {"hill": {"place": 4, "score": 21300, "level": 30000.0}, "street": {"place": 2, "score": 28950, "level": 30000.0}}
	f.open("contest"); await pic("meny", 2.0)
	f.choose("contest"); await pic("val", 2.0)
	f.pick_level(3); await pic("val2", 0.6)
	f.leave(); m.close(); c.start(); await secs(1.0); await shot("contest_%s_tva" % part)
	await until(func() -> bool: return c.phase == Contest.Phase.RUN, 6.0); await secs(0.3); await shot("contest_%s_drop" % part)
	main.session.tracker.total = 18400
	for r: Rival in main.rivals.list: r.tracker.total = 90000.0 * randf_range(0.7, 1.3)
	c.left = 100.0; await secs(2.6); await shot("contest_%s_ak" % part)
	m.open_pause(); await pic("paus", 0.5); m.close()
	c.left = 0.2
	for i in 900:
		await get_tree().process_frame
		if f.page == "result" and not f.busy: break
	await pic("svep", 0.6); await pic("resultat", 3.0)
