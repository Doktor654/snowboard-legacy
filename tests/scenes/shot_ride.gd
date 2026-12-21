extends TestHarness

func run() -> void:
	await at(60, 0, 14.0)
	left(0.8)
	await secs(0.7)
	await shot("s1_carve")
	neutral()
	main.panel.visible = true
	left(-0.6, -0.3); right(0.7, -0.7)
	await secs(0.5)
	await shot("s1_debug")
