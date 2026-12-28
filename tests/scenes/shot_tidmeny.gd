extends TestHarness
## Tid på dygnet på affischerna: --shot tidmeny

func pic(file: String, s: float) -> void:
	await get_tree().create_timer(s).timeout
	await shot("tidmeny_" + file)


func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	DisplayServer.window_set_size(Vector2i(1920, 1080)); main.panel.visible = false
	var m: Menu = main.menu; var f := m.front
	m.set_process_input(false); m.set_process_unhandled_input(false)
	Game.data.best_score = 24850; Game.data.best_score_street = 18200; Game.data.best_score_berget = 31400
	f.open(); await get_tree().create_timer(2.0).timeout
	f.choose("ride"); await pic("day", 2.0)
	for h: String in ["sunset", "night", "morning"]:
		m._step(Vector2i.DOWN, false); await pic(h, 0.8)
	for i in 2: f.side(1)
	m._step(Vector2i.DOWN, false); m._step(Vector2i.DOWN, false); await pic("berget", 1.0)
	f.back(); await get_tree().create_timer(0.8).timeout
	main.lamp.toggle(); f.choose("settings"); (m._list.get_child(5) as Control).grab_focus(); await pic("lampa", 1.0)
