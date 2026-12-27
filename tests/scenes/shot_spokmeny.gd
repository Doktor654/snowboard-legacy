extends TestHarness
## Inställningarna med Ghost run, och kontrollsidan med filmknappen: --shot spokmeny

func run() -> void:
	main.panel.visible = false
	await at(80, 0, 8.0); await secs(0.4)
	main.menu.open_pause()
	await get_tree().process_frame
	main.menu.front.visit("settings"); for i in 90: await get_tree().process_frame
	await shot("spokmeny_1")
	main.menu.open_pause(); for i in 30: await get_tree().process_frame
	await shot("spokmeny_2")
