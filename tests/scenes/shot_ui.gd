extends TestHarness
const C := preload("res://tests/test_course.gd")

func run() -> void:
	await secs(0.6)
	await shot("u_title")
	var k: SnowField.Kicker = main.course.kicker_by_id["big"]
	await at(k.s0 - 30, k.x, 16.0)
	await until(func() -> bool: return -rider.global_position.z > k.lip - 9.0, 6)
	button(JOY_BUTTON_A, true)
	await until(func() -> bool: return -rider.global_position.z > k.lip - 0.6, 6)
	left(1); button(JOY_BUTTON_A, false); await secs(0.15); right(1, 0); await secs(0.75)
	await shot("u_air")
	left(0); await until(func() -> bool: return rider.land_eta < 0.3, 4); right(0, 0)
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 4)
	await secs(0.35)
	await shot("u_land")
	await at(560, 0, 15.0); await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 3)
	left(0.4); await secs(0.55); await shot("u_grind"); left(0)
	main.menu.open_pause(); await get_tree().create_timer(0.4).timeout; await shot("u_pause")
	main.menu.front.visit("locker"); await get_tree().create_timer(2.0).timeout; await shot("u_locker")
	main.menu.back(); await get_tree().create_timer(1.2).timeout
	main.menu.front.visit("settings"); await get_tree().create_timer(0.3).timeout; await shot("u_settings")
	main.menu.close()
	session_end()
	await get_tree().create_timer(2.6).timeout
	await shot("u_result")

func session_end() -> void:
	main.session.from_top = true; main.session.time = 52.3
	main.session.tracker.total = 18450
	main.session._finish()
