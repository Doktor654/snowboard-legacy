extends TestHarness
## Kontaktkarta över poser

func run() -> void:
	main.queue_free()
	await get_tree().process_frame; await get_tree().process_frame # main städar poserna när den försvinner
	var root := Node3D.new(); add_child(root)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("9aa7b3")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("9fb0c8"); env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-35, 60, 0); sun.light_color = Color("ffe2b8"); sun.light_energy = 1.4; sun.shadow_enabled = true
	root.add_child(sun)
	var sets := {"a": ["idle", "ride", "tuck", "crouch", "pop", "air", "carve_heel", "carve_toe", "deep_heel", "deep_toe", "spin_l", "spin_r", "flip", "grind", "slide", "land", "wobble", "stoked"],
		"b": ["grab_nose", "grab_tail", "grab_melon", "grab_indy", "grab_method", "grab_mute", "grab_stalefish", "grab_seatbelt", "grab_method_a", "grab_method_b", "grab_indy_a", "grab_indy_b", "grab_nose_a", "grab_nose_b", "grab_tail_a", "grab_melon_a", "grab_method_sw", "getup"]}
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 6.6
	cam.position = Vector3(12, 5.2, 4.2); cam.look_at(Vector3(0, 0.0, 0)); cam.make_current()
	for k: String in sets:
		var made: Array[Node] = []
		for i in sets[k].size():
			var v := RiderVisual.new(); v.force_pose = sets[k][i]
			root.add_child(v); made.append(v)
			var right := cam.global_basis.x; var up := cam.global_basis.y
			v.position = right * ((i % 6) * 1.9 - 4.75) + up * (1.45 - (i / 6) * 2.1)
		await secs(0.2)
		await shot("poses_" + k)
		for v in made: v.queue_free()
		await secs(0.05)
