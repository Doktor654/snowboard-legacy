extends TestHarness
## Fartstrecken i olika farter: --shot streck

func run() -> void:
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1920, 1080))
	for v: float in [15.0, 18.0, 24.0]:
		await at(60, 0, v); await secs(0.7); print("  %.0f m/s: rush %.2f" % [rider.velocity.length(), main.atmo.rush]); await shot("streck_%d" % v)
	await secs(0.05); await shot("streck_25")
	await at(20, 0, 5.0); var top := 0.0
	for i in 4: await secs(0.25); top = maxf(top, rider.velocity.length())
	print("  högsta farten rakt ner utan att göra något: %.1f m/s" % top)
