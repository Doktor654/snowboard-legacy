extends TestHarness
## Natten med Cartoon av

func before() -> void:
	main.course_id = "street"

func run() -> void:
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1600, 900)); main.hud.visible = false; main.comic.enable(false)
	await at(168, -3, 11); await secs(0.4); await shot("natt_off")
	main.comic.enable(true); main.menu.open_pause(); await secs(0.6); await shot("natt_meny")
