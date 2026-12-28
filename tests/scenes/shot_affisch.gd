extends TestHarness
## Bilderna på affischerna i banväljaren, utan åkare: --shot affisch:hill och affisch:street
func before() -> void: main.course_id = part.get_slice("_", 0); if part.contains("_"): Game.data.hours = {main.course_id: part.get_slice("_", 1)}
func run() -> void:
	main.panel.visible = false; main.hud.visible = false; main.vis.visible = false; DisplayServer.window_set_size(Vector2i(1920, 1080))
	var c := Camera3D.new(); add_child(c); c.far = 2000; c.near = 0.08; c.fov = 58
	var a: Array = {"street": [150.0, -4.0, 2.2, 185.0, 3.0, 4.0], "hill": [6.0, -5.0, 2.2, 60.0, 4.0, 3.6], "berget": [1176.0, 7.0, 6.0, 1216.0, 0.0, 4.0]}[main.course_id]
	var f: SnowField = main.field
	c.position = Vector3(f.center(a[0]) + a[1], f.height(f.center(a[0]) + a[1], -a[0]) + a[2], -a[0])
	c.look_at(Vector3(f.center(a[3]) + a[4], f.height(f.center(a[3]) + a[4], -a[3]) + a[5], -a[3])); c.make_current(); c.fov = 46 if main.course_id == "berget" else 58
	if part.ends_with("_black"): # en lampa bakom kameran, annars syns inget
		var l := SpotLight3D.new(); c.add_child(l); l.light_color = Color("ffe9bc"); l.light_energy = 1.35; l.spot_range = 95.0; l.spot_attenuation = 0.10; l.spot_angle = 24.0; l.rotation.x = deg_to_rad(-6)
	await secs(0.6); await shot("affisch_" + part)
