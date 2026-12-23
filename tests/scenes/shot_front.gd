extends TestHarness
## Huvudmenyn på en bana: --shot front:street eller front:hill. Varje del: menyn, banväljaren, garderoben, inställningar.
## front:street_10 och front:hill_21 ger samma sidor i 16:10 och 21:9, bara de viktigaste.

func before() -> void:
	main.course_id = part.get_slice("_", 0)

func _input(e: InputEvent) -> void: # en riktig handkontroll får inte störa bilderna
	if e is InputEventJoypadButton or e is InputEventJoypadMotion: get_viewport().set_input_as_handled()

func pic(file: String, s: float) -> void:
	await get_tree().create_timer(s).timeout
	await shot("front_%s_%s" % [part, file])

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	DisplayServer.window_set_size({"10": Vector2i(1680, 1050), "21": Vector2i(1920, 823), "4": Vector2i(1280, 960)}.get(part.get_slice("_", 1), Vector2i(1920, 1080))); main.panel.visible = false
	var m: Menu = main.menu; var f := m.front
	m.set_process_input(false); m.set_process_unhandled_input(false)
	Game.data.best_score = 24850; Game.data.best_score_street = 18200; Game.data.best_score_berget = 31400
	f.open(); await pic("main", 2.6)
	if part.contains("_"):
		f.show_pick(); await pic("pick", 1.8)
		f.back(); await get_tree().create_timer(0.6).timeout
		f.choose("locker"); m._locker_tab(2); await pic("hatt", 1.3); m._locker_tab(1); await pic("jacka", 1.3)
		m.back(); f.choose("settings"); await pic("settings", 0.7)
		m.back(); f.choose("challenges"); await pic("challenges", 0.7)
		f.leave(); m.open_pause(); await pic("paus", 0.5)
		return
	f.rows[2].grab_focus(); await pic("rad", 0.7)
	f.show_pick(); await pic("vagg", 0.2); await pic("pick", 1.6)
	f.side(-1 if main.course.id == "street" else 1); await pic("pick2", 1.2)
	f.back(); await get_tree().create_timer(0.6).timeout
	f.choose("locker"); await pic("locker", 1.0)
	m._locker_tab(2); await pic("hatt", 1.0)
	m._locker_tab(1); (m._list.get_child(2) as Control).grab_focus(); await pic("jacka", 1.2)
	m._locker_tab(3); (m._list.get_child(1) as Chooser).step(3); await pic("brada", 1.6)
	m.back(); f.choose("settings"); await pic("settings", 0.7)
	m.back(); f.choose("challenges"); await pic("challenges", 0.7)
	m.back(); f.busy = true; f.wipe.cover(); await pic("svep", 0.22)
	f.wipe.reveal(); await pic("svep2", 0.22)
	f.busy = false; f.reload = func() -> void: pass
	f.show_pick(); await get_tree().create_timer(1.0).timeout
	f.drop_in("street" if main.course.id == "hill" else "hill"); await pic("ivag", 0.45); await pic("nasta", 0.8)
