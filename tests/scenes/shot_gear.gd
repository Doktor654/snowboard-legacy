extends TestHarness
## Närbilder av glasögon och bandana: fram, snett, sida, bak
const L := [{"goggles": 1, "hat": 1, "buff": 0}, {"goggles": 1, "hat": 0, "buff": 2, "hair": 1}, {"goggles": 2, "hat": 1, "buff": 2, "lens": 1, "face": 2}, {"goggles": 0, "hat": 3, "buff": 2, "face": 1, "jacket": 6, "buffcol": 1}]
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 52, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 12.0
	root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 22; cam.make_current()
	for i in L.size():
		var v := RiderVisual.new(); v.force_pose = "idle"; root.add_child(v); v.apply_look(Looks.DEFAULT.merged(L[i], true)); await secs(0.1)
		var h := v.skel.global_transform * v.skel.get_bone_global_pose(v._b["head"])
		for k in 4:
			var a: float = [0.0, 0.7, 1.55, 2.7][k]
			cam.look_at_from_position(h * Vector3(sin(a) * 1.05, 0.12, cos(a) * 1.05), h * Vector3(0, 0.055, 0.02)); await secs(0.05); await shot("gear_%d_%d" % [i, k])
		v.queue_free(); await secs(0.03)
