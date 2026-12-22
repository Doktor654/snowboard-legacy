extends TestHarness
## Garderobens alla flikar, vriden förhandsvisning och pausmenyn

var foreign := 0

## Menyn är döv här: en riktig handkontroll får inte störa bilderna
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		foreign += 1

func pic(file: String, s := 0.8, turn := 0.1) -> void:
	await get_tree().create_timer(s).timeout
	if is_instance_valid(main.menu._model):
		main.menu._model.rotation.y = turn
	await get_tree().process_frame
	await shot(file)

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var m: Menu = main.menu
	await secs(0.4)
	process_mode = PROCESS_MODE_ALWAYS
	m.set_process_input(false); m.set_process_unhandled_input(false); get_viewport().gui_disable_input = true
	main.hud.show_song(main.hud.sound.music.now); await pic("m_song", 0.5)
	m.open_pause(3); m._locker()
	await pic("m_rider")
	m._locker_tab(1); await pic("m_clothes")
	await pic("m_turned", 0.1, 3.3)
	Game.data.look.pantsfit = 1; Game.data.look.jacket = 6; Game.data.look.boxers = 1; (m._list.get_child(5) as Chooser).grab_focus(); (m._list.get_child(5) as Chooser).step(1); await pic("m_boxers", 0.8)
	m._locker_tab(2); (m._list.get_child(5) as Chooser).grab_focus(); (m._list.get_child(5) as Chooser).step(2); await pic("m_head", 0.8, 0.5)
	m._locker_tab(3); (m._list.get_child(1) as Chooser).step(3); await pic("m_board")
	m._name.slap(-3); await pic("m_slap", 0.03)
	(m._list.get_child(2) as Control).grab_focus(); await pic("m_done", 0.3)
	m._back(); await pic("m_pause", 0.2)
	m._settings(); await pic("m_settings", 0.2)
	m._songs(); await pic("m_songs", 0.2)
	m.close()
	main.session.from_top = true; main.session.time = 52.3; main.session.tracker.total = 18450
	main.session._finish(); await pic("m_result", 2.4)
	m.close()
	print("  händelser från riktig handkontroll: %d" % foreign)
