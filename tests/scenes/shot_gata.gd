extends TestHarness
## Gatan från åkarens höjd vid varje spot, och uppifrån: --shot gata

func before() -> void:
	main.course_id = "street"

func run() -> void:
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1280, 720)); main.hud.visible = false
	var i := 0
	for a: Array in [[14, 0, 9], [96, 7, 10], [168, -5, 10], [296, 2, 8], [381, -7, 10], [468, 3, 10]]:
		i += 1
		await at(a[0], a[1], a[2]); await secs(0.35); await shot("gata_%d" % i)
	for a: Array in [[22, -4, 11, 1.25], [100, 7, 13, 1.35], [104, 1.5, 12, 0.6], [385, -11, 12, 1.2], [470, 3, 14, 0.95], [440, -11, 15, 0.1]]:
		i += 1
		await at(a[0], a[1], a[2]); await secs(a[3]); await shot("gata_%d" % i)
	var side := Camera3D.new(); add_child(side); side.far = 2000
	for a: Array in [[Vector3(18, 9, -128), Vector3(4, -14, -112)], [Vector3(17, 8, -508), Vector3(2, -4, -486)]]:
		i += 1
		var g: float = main.field.ground(5, -a[0].z)
		side.position = Vector3(a[0].x - 5, g + 4.0, a[0].z); side.look_at(Vector3(a[1].x, g + 1.0, a[1].z)); side.make_current(); await secs(0.2); await shot("gata_%d" % i)
	var c := Camera3D.new(); add_child(c); c.far = 2000; c.fov = 50
	c.position = Vector3(120, 90, 60); c.look_at(Vector3(0, -55, -260)); c.make_current()
	await secs(0.3); await shot("gata_15")
