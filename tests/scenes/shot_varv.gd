extends TestHarness
## En klädsel runt om i flera poser. --shot varv:min är spelarens sparade kläder, varv:<n> en rad ur L
const L := [{"jacket": 6, "under": 0, "pants": 1, "pantsfit": 1, "boxers": 0}, {"jacket": 1, "under": 7, "pants": 3, "pantsfit": 1, "boxers": 3}, {"jacket": 6, "under": 8, "pants": 2, "pantsfit": 1, "boxers": 5}]
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var look: Dictionary = L[int(part)] if part.is_valid_int() else JSON.parse_string(FileAccess.get_file_as_string("user://save.json")).look
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X; DisplayServer.window_set_size(Vector2i(1600, 1000))
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("b8c4dc"); env.environment.ambient_light_energy = 0.9
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.3; root.add_child(sun); sun.rotation_degrees = Vector3(-38, 50, 0)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.9; cam.make_current(); cam.position = Vector3(0, 1.4, 9); cam.look_at(Vector3(0, 0, 0))
	var k := 0
	for p: String in ["idle", "ride", "air", "tuck", "grab_indy_b"].slice(0, 2) + ["air", "stoked"]:
		pass
	for r in 2:
		for c in 5:
			var v := RiderVisual.new(); v.force_pose = ["idle", "ride"][r]; root.add_child(v); v.apply_look(Looks.DEFAULT.merged(look, true))
			v.rotation.y = -PI / 2 + c * TAU / 5.0; v.position = Vector3(-2.44 + c * 1.22, 0.0 if r == 0 else -1.85, 0); k += 1
	await secs(0.2); await shot("varv")
