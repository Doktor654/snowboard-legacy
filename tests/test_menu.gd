extends TestHarness
## Hela menyn med bara handkontroll

func tap(b: JoyButton) -> void:
	button(b, true); await wait(0.06); button(b, false); await wait(0.06)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func focus() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return (f as Button).text if f is Button else "inget"

func run() -> void:
	var m: Menu = main.menu
	await at(120, 0, 10.0); await secs(0.5)
	await tap(JOY_BUTTON_START)
	check(get_tree().paused and focus() == "Keep riding", "Start pausar (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus() == "Locker", "styrkors flyttar (%s)" % focus())
	await tap(JOY_BUTTON_A); await wait(0.1)
	check(focus().begins_with("Face"), "garderoben öppnas (%s)" % focus())
	await tap(JOY_BUTTON_RIGHT_SHOULDER); await wait(0.1); await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus().begins_with("Jacket"), "RB byter flik (%s)" % focus())
	var before: int = Game.data.look.jacket
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(int(Game.data.look.jacket) != before, "byter jacka (%s)" % focus().replace("\n", " "))
	await tap(JOY_BUTTON_B)
	check(get_tree().paused and focus() == "Keep riding", "B backar (%s)" % focus())
	for i in 4: await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A); await wait(0.1)
	var g: bool = Game.data.goofy
	await tap(JOY_BUTTON_A)
	check(Game.data.goofy != g, "stance byts (%s)" % focus())
	await tap(JOY_BUTTON_START); await wait(0.1)
	check(not get_tree().paused, "Start stänger")
	await tap(JOY_BUTTON_START); await tap(JOY_BUTTON_A); await secs(0.1)
	check(not get_tree().paused and rider.state == RiderBody.State.GROUND, "A i menyn blir ingen ollie")
	await tap(JOY_BUTTON_START); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await secs(0.1)
	check(rider.waiting and -rider.global_position.z < 20.0, "omstart från toppen")
	m.open_pause(); axis(JOY_AXIS_LEFT_Y, 1.0); await wait(0.1); axis(JOY_AXIS_LEFT_Y, 0.0); await wait(0.1)
	check(focus() == "Back to the top", "spaken flyttar (%s)" % focus())
	m.close()
