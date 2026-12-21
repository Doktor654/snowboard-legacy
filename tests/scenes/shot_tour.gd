extends TestHarness
const C := preload("res://tests/test_course.gd")

func run() -> void:
	main.panel.visible = false
	await secs(0.3)
	await shot("t_start")
	var bot := RideBot.new(self); bot.way.assign(C.LEFT)
	for a: Array in [[95.0, "t_warm"], [212.0, "t_small"], [404.5, "t_big"]]:
		while -rider.global_position.z < a[0]: await bot.drive()
		await shot(a[1])
	right(-0.7, -0.7)
	for i in 70: await ticks(1)
	await shot("t_method")
	right(0, 0)
	while -rider.global_position.z < 529.0: await bot.drive()
	await shot("t_box")
	while -rider.global_position.z < 575.0: await bot.drive()
	await shot("t_long")
	left(1.0); await secs(0.2)
