extends TestHarness
## Åkaren i huvudmenyn mot grå vägg, ur flera vinklar: --shot staende
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_8X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.75
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 58, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.5; sun.shadow_enabled = true; root.add_child(sun)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); (fl.mesh as PlaneMesh).size = Vector2(6, 6); root.add_child(fl)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 28; cam.make_current()
	var v := MenuRider.new(); root.add_child(v)
	v.apply_look(Looks.DEFAULT.merged({"pantsfit": 1}, true))
	await secs(0.4)
	var i := 0
	for p: Vector3 in [Vector3(4.6, 1.3, 0), Vector3(3.6, 1.3, 2.8), Vector3(3.6, 1.3, -2.8), Vector3(-4.2, 1.5, -1.0)]:
		cam.look_at_from_position(p, Vector3(0, 0.95, -0.2)); await secs(0.05); await shot("st_%d" % i); i += 1
