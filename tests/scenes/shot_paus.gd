extends TestHarness
## Pausen och dess sidor: --shot paus:street eller paus:hill. Efter banan: _mal = resultatet, _tavla = pausen i en tävling,
## _front = samma sidor från huvudmenyn, _band = pausen med ett trick på band. Sist: _10, _21 och _720 = 16:10, 21:9 och 1280x720.

func before() -> void:
	main.course_id = part.get_slice("_", 0)
	main.riders = 5

func _input(e: InputEvent) -> void: # en riktig handkontroll får inte störa bilderna
	if e.device != pad and (e is InputEventJoypadButton or e is InputEventJoypadMotion): get_viewport().set_input_as_handled()

func pic(file: String, s: float) -> void:
	await get_tree().create_timer(s).timeout
	await shot("paus_%s_%s" % [part, file])

func calm(f: FrontMenu) -> void:
	await get_tree().process_frame
	while f.busy: await get_tree().process_frame

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var how := part.get_slice("_", 1) if "_" in part else ""
	DisplayServer.window_set_size({"10": Vector2i(1680, 1050), "21": Vector2i(1920, 823), "720": Vector2i(1280, 720)}.get(part.get_slice("_", part.get_slice_count("_") - 1), Vector2i(1920, 1080))); main.panel.visible = false
	var m: Menu = main.menu; var f := m.front; var hill: bool = main.course.id == "hill"
	m.set_process_input(false); m.set_process_unhandled_input(false)
	Game.data.best_score = 24850; Game.data.best_score_street = 18200; Game.data.best_combo = 6400; Game.data.best_combo_street = 3150
	Game.data.challenges = {"tracks": true, "rusty": true, "method": true}
	if OS.get_environment("FPS") != "": Game.data.show_fps = true; main.fps.enable(true)
	match how:
		"mal":
			await at(main.course.finish_s - 14.0, main.field.center(main.course.finish_s - 14.0), 12.0)
			main.session.from_top = hill; main.session.time = 52.3; main.session.bails = 2; main.session.best_combo = 6240; main.session.best_trick = {"name": "Switch Frontside 540 Stalefish", "points": 3480}
			main.session.tracker.total = 31480 if hill else 12650
			await until(func() -> bool: return main.session.done, 4.0)
			await get_tree().create_timer(1.6).timeout; await pic("slag", 0.35); await pic("resultat", 1.6)
			return
		"tavla":
			var c: Contest = main.contest; c.start(); await until(func() -> bool: return c.phase == Contest.Phase.RUN, 6.0)
			main.session.tracker.total = 18400
			for r: Rival in main.rivals.list: r.tracker.total = int(90000.0 * randf_range(0.7, 1.3))
			c.left = 98.0; await secs(2.0); m.open_pause(); await pic("paus", 1.0)
			return
		"front":
			f.open(); await get_tree().create_timer(0.6).timeout
			f.choose("settings"); await pic("settings", 1.0); m._songs(); await pic("songs", 0.2)
			m.back(); f.choose("challenges"); await pic("challenges", 1.3)
			return
	await at(300, main.field.center(300.0) + 2.0, 12.0); await secs(0.8)
	if how == "band": main.film.clip = {"name": "Method", "points": 900}
	m.open_pause(); await pic("paus", 1.0)
	if how == "band": return
	(m._list.get_child(5) as Control).grab_focus(); await pic("rad", 1.0)
	m.row = 3; f.visit("locker"); await calm(f); await pic("locker", 1.3)
	if how == "":
		m._locker_tab(1); await pic("jacka", 1.0)
		m.back(); await pic("svep", 0.25); await calm(f); await pic("tillbaka", 1.0)
	else: m.back(); await calm(f)
	f.visit("settings"); await pic("settings", 0.6)
	if how == "": m._songs(); await pic("songs", 0.2)
