extends TestHarness
## Knappnamnen med PS4-kontroll: --shot pad

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1920, 1080)); Pad.use(get_tree(), "ps4")
	await secs(0.5); await shot("pad_start")
	main.menu.open_pause(); await get_tree().create_timer(0.6).timeout; await shot("pad_paus")
