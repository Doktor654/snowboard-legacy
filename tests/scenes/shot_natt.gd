extends TestHarness
## Slaskköping om natten: --shot natt (åkning), --shot natt:spots (fasta kameror)

func before() -> void:
	main.course_id = "street"

func look(n: String, s: float, x: float, y: float, to_s: float, to_x: float, to_y: float, fov := 60.0) -> void:
	var c := Camera3D.new(); add_child(c); c.far = 2000; c.fov = fov
	c.position = Vector3(main.field.center(s) + x, main.field.ground(main.field.center(s), s) + y, -s)
	c.look_at(Vector3(main.field.center(to_s) + to_x, main.field.ground(main.field.center(to_s), to_s) + to_y, -to_s))
	c.make_current(); await secs(0.15); await shot("natt_" + n); c.queue_free()

func run() -> void:
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1600, 900)); main.hud.visible = false
	if part == "spots":
		main.vis.visible = false
		await look("gata", 150, -4, 2.2, 185, 3, 3.5); await look("torg", 300, 7, 2.0, 326, -7, 7.0, 70); await look("font", 312, 1, 1.8, 322, 0, 1.2, 60)
		await look("skola", 128, 5, 1.6, 112, -9, 5.0, 65); await look("hamn", 520, -8, 3.5, 556, 20, 4.0, 65); await look("grand", 134, 0, 2.0, 141, -13, 3.0, 55)
		await look("bak", 262, 5, 2.4, 220, -3, 5.0, 65); await look("tak", 4, 0, 3.0, 60, -6, 9.0, 60); await look("slut", 566, -4, 2.0, 596, 4, 5.0, 65)
		main.scenery.town.train_t = 3.9; await look("tag", 372, 3, 2.2, 401, -2, 7.0, 65)
		return
	var i := 0
	for a: Array in [[26, -4, 11, 0.8], [168, -3, 11, 0.4], [298, 2, 14, 1.1], [378, -4, 13, 1.35], [470, 3, 14, 0.95], [515, 0, 12, 0.5]]:
		i += 1
		if i == 4: main.scenery.town.train_t = 2.7
		await at(a[0], a[1], a[2]); await secs(a[3]); await shot("natt_ride%d" % i)
