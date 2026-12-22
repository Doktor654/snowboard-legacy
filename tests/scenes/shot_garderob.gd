extends TestHarness
## Kontaktkarta: alla val i en kategori på en bild. --shot garderob:under | under+sag | jacket | pants | pants+sag | under+bak
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var cat := part.get_slice("+", 0); var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X; DisplayServer.window_set_size(Vector2i(1700, 1000))
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("b8c4dc"); env.environment.ambient_light_energy = 0.9
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.3; root.add_child(sun); sun.rotation_degrees = Vector3(-38, 30, 0)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.make_current(); cam.position = Vector3(0, 0, 9)
	var n: int = Looks.ITEMS[cat].size(); var cols := 9; var rows := ceili(n / float(cols)); var w := 0.98; var h := 1.18 if cat != "pants" else 1.15
	cam.size = maxf(rows * h, cols * w / 1.7); var y0 := {"pants": 0.55}.get(cat, 1.22) as float
	for i in n:
		var v := RiderVisual.new(); v.force_pose = "idle"; root.add_child(v)
		var d := {"jacket": 6, "hat": 0, "goggles": 0, "gloves": 0, "buff": 0, "board": 0, "under": [0, 13, 19][i % 3], "pants": [6, 7, 8, 9, 10][i % 5], "boxers": i % 6, "hair": i % 14, "skin": i % 6, "face": i % 5, "haircol": i % 7}
		if "sag" in part: d.pantsfit = 1
		d[cat] = i
		v.apply_look(Looks.DEFAULT.merged(d, true)); v.rotation.y = (PI / 2 if "bak" in part else -PI / 2) + 0.25
		v.position = Vector3((i % cols - (cols - 1) * 0.5) * w, ((rows - 1) * 0.5 - i / cols) * h - y0, 0)
		if cat == "pants": v.parts["Board"].visible = false
	await secs(0.2); await shot("garderob_" + part)
