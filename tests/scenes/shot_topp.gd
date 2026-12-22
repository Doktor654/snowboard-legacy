extends TestHarness
## Åkaren uppifrån och bakifrån i djupa grabs, nära
const L := [{"under": 7, "jacket": 6, "buff": 1}, {"under": 0, "jacket": 6, "buff": 1}, {"under": 5, "jacket": 0, "buff": 1}]
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.8
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, 52, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.4; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 12.0; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 30; cam.make_current()
	for i in L.size():
		var k := 0
		for p: String in ["grab_stalefish", "grab_method_b", "tuck", "stoked"]:
			var v := RiderVisual.new(); v.force_pose = p; root.add_child(v); v.apply_look(Looks.DEFAULT.merged(L[i], true)); await secs(0.1)
			var c: Vector3 = v.skel.global_transform * v.skel.get_bone_global_pose(v._b["chest"]).origin
			cam.look_at_from_position(c + Vector3(-1.7, 1.5, 0.5), c + Vector3(0, -0.05, 0)); await secs(0.05); await shot("topp_%d_%d" % [i, k]); k += 1
			v.queue_free(); await secs(0.03)
