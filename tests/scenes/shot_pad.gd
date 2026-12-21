extends TestHarness
## Spakarnas utslag i vila under 5 s
func run() -> void:
	var m := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in 600:
		await ticks(1)
		for a in 6:
			for d in Input.get_connected_joypads():
				m[a] = maxf(m[a], absf(Input.get_joy_axis(d, a as JoyAxis)))
	print("  viloläge max per axel (Lx Ly Rx Ry LT RT): ", m.map(func(v: float) -> float: return snappedf(v, 0.001)), "  dödzon ", Game.tuning.stick_deadzone)
