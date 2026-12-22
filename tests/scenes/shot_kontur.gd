extends TestHarness
## Konturerna på hopp, byggnader, rails och skyltar på nära håll: --shot kontur

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	main.panel.visible = false; main.hud.visible = false
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var c := Camera3D.new(); c.near = 0.08; c.far = 1600.0; main.add_child(c); c.fov = 62
	await at(300, 0, 0.0); await secs(0.2); get_tree().paused = true; c.make_current()
	# [namn, s, x, höjd över snön, tittar mot s, x, höjd]
	for p: Array in [["ramp", 380.0, -9.0, 1.7, 394.0, -9.0, 1.8], ["landning", 408.0, -20.0, 2.5, 400.0, -9.0, 1.0], ["container", 274.0, 10.0, 1.7, 282.0, 17.5, 1.2], ["lada_nara", 490.0, -3.0, 1.4, 495.0, -7.0, 0.3], ["hopp", 372.0, -1.0, 2.2, 394.0, -9.0, 1.5], ["hopp_sida", 392.0, 6.0, 2.0, 394.0, -8.0, 1.5], ["hopp2", 385.0, 12.0, 1.6, 398.0, 9.0, 1.0], ["rail", 250.0, 3.0, 1.6, 262.0, 7.0, 0.4],
			["hus", 262.0, 8.0, 2.0, 280.0, 22.0, 1.0], ["plaza", 482.0, 0.0, 2.0, 500.0, 14.0, 0.8], ["lada", 484.0, 2.0, 1.8, 494.0, -7.0, 0.3], ["start", 2.0, -4.0, 2.4, 20.0, 5.0, 2.0]]:
		var a := Vector3(p[2], main.field.height(p[2], -p[1]) + p[3], -p[1]); var b := Vector3(p[5], main.field.height(p[5], -p[4]) + p[6], -p[4])
		c.look_at_from_position(a, b)
		for i in 4: await RenderingServer.frame_post_draw
		await shot("kon_" + p[0])
