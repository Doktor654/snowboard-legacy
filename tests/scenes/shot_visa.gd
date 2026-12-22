extends TestHarness
## Visningsbild: poser och grabs i olika kläder, --shot visa
const L := [["ride", {"buff": 2}], ["grab_method_b", {"under": 7, "jacket": 6, "hat": 4, "goggles": 2, "gloves": 5, "hair": 5, "haircol": 3, "pants": 4}],
	["grab_indy_b", {"jacket": 3, "under": 3, "hat": 2, "buff": 2, "face": 2, "pants": 3, "gloves": 4, "lens": 1}], ["grab_tail", {"jacket": 2, "under": 6, "hat": 0, "goggles": 1, "hair": 8, "haircol": 0, "skin": 5, "face": 4, "pants": 2, "gloves": 2, "lens": 4}],
	["deep_toe", {"jacket": 6, "under": 0, "hat": 0, "goggles": 0, "gloves": 0, "face": 4, "skin": 4, "hair": 13, "haircol": 0, "pants": 1, "beard": 2}], ["stoked", {"jacket": 4, "under": 5, "hat": 1, "hatcol": 3, "goggles": 2, "lens": 5, "face": 1, "beard": 4, "haircol": 4, "gloves": 3}]]
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_8X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.75
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 58, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 12.0; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 24; cam.make_current()
	for i in L.size():
		var v := RiderVisual.new(); v.force_pose = L[i][0]; root.add_child(v); v.apply_look(Looks.DEFAULT.merged(L[i][1], true)); await secs(0.1)
		cam.look_at_from_position(Vector3(4.6, 1.5, 0.9), Vector3(0, 0.82, 0)); await secs(0.05); await shot("visa_%d" % i)
		v.queue_free(); await secs(0.03)
