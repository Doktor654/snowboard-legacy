extends TestHarness
## Spliffen: närbild på varje ansikte, och röken i fart. --shot spliff:hill, spliff:street, spliff:nara, spliff:locker

func before() -> void:
	main.course_id = "street" if part == "street" else "hill"

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900)); main.panel.visible = false
	var look: Dictionary = Game.data.look; look.merge({"buff": 7, "goggles": 1, "hat": 1}, true); main.vis.apply_look(look)
	if part == "locker":
		process_mode = PROCESS_MODE_ALWAYS
		var m: Menu = main.menu; m.set_process_input(false); m.set_process_unhandled_input(false)
		await at(300, 0, 12.0); await secs(0.5); m.open_pause(); await get_tree().create_timer(0.6).timeout
		m.row = 3; m.front.visit("locker"); await get_tree().process_frame
		while m.front.busy: await get_tree().process_frame
		m._locker_tab(Looks.TABS.find_custom(func(t: Array) -> bool: return t[0] == "Head")); await get_tree().process_frame
		(m._list.get_child(6) as Control).grab_focus()
		for i in 3: await get_tree().create_timer(1.6).timeout; await shot("spliff_locker_%d" % i)
		return
	if part == "nara":
		var cam := Camera3D.new(); main.add_child(cam); cam.fov = 22.0
		await at(60, 0, 0.0); await secs(0.6); main.hud.visible = false; cam.current = true
		for i in 5:
			main.vis.apply_look(look.merged({"face": i, "skin": i % 5, "goggles": 2, "hair": i, "hat": 0}, true))
			await secs(0.8)
			var sp: Spliff = main.vis._spliff; var m: Vector3 = sp._lips.global_position; var f := sp._lips.global_basis.y.normalized(); var r := f.cross(Vector3.UP).normalized()
			sp._beat = -1.0; sp._wait = 9.0; await secs(1.0)
			cam.fov = 14.0
			cam.look_at_from_position(m + f * 0.8 + r * 0.12, m); await ticks(2); await shot("spliff_nara_%d" % i)
			cam.look_at_from_position(m + f * 0.35 + r * 0.75, m); await ticks(2); await shot("spliff_sida_%d" % i)
			if i == 0:
				cam.fov = 40.0; sp._beat = Spliff.DRAG; await secs(1.1)
				cam.look_at_from_position(m + f * 1.9 + r * 0.9, m + Vector3.UP * 0.05); await ticks(2); await shot("spliff_blas")
		return
	await at(60, 0, 20.0); await secs(0.4); main.vis._spliff._beat = -1.0; main.vis._spliff._wait = 9.0; await secs(0.8); await shot("spliff_%s_ak0" % part)
	main.vis._spliff._beat = Spliff.DRAG; await secs(1.25); await shot("spliff_%s_ak1" % part)
	left(0.7); await secs(0.5); await shot("spliff_%s_ak2" % part); left(0.0)
	var c2 := Camera3D.new(); main.add_child(c2); c2.fov = 40.0; c2.current = true
	for i in 40:
		var p: Vector3 = rider.global_position; c2.look_at_from_position(p + Vector3(3.6, 1.5, -1.6), p + Vector3(0, 1.2, 1.0)); await get_tree().physics_frame
	await shot("spliff_%s_sida" % part)
