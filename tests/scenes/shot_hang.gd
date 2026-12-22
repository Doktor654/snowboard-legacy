extends TestHarness
## Byxor med häng i poser och grabs, bakifrån och framifrån. --shot hang
const P := ["ride", "tuck", "crouch", "pop", "air", "carve_heel", "deep_heel", "deep_toe", "grind", "flip", "grab_nose", "grab_tail", "grab_melon", "grab_indy_b", "grab_method_b", "grab_stalefish", "grab_seatbelt", "stoked"]
func run() -> void:
	if part == "min": # spelarens sparade kläder: åka, svänga, hoppa, spinna, landa
		main.panel.visible = false
		var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://save.json")).look
		main.vis.apply_look(Looks.DEFAULT.merged(look, true))
		var c := Camera3D.new(); c.fov = 34; main.add_child(c); var i := 0
		await at(60, -6, 15.0)
		for m: Array in [[0.0, 0.0, false, 0.5], [0.9, 0.0, false, 0.6], [-0.9, 0.0, false, 0.7], [0.0, 1.0, false, 0.4], [0.0, 0.0, true, 0.35], [0.9, 0.0, false, 0.25], [0.9, 0.0, false, 0.25], [0.0, 0.0, false, 0.6]]:
			left(m[0], m[1]); button(JOY_BUTTON_A, m[2]); await secs(m[3])
			var p: Vector3 = main.vis.global_position; var sd := Vector3([2.6, -2.2][i % 2], 0.9, 2.0 if i % 3 else -2.4)
			c.look_at_from_position(p + sd, p + Vector3(0, 0.85, 0)); c.make_current(); await shot("hang_min_%d" % i); i += 1
		left(0); return
	if part == "spel": # i backen, bakifrån som när man åker
		main.panel.visible = false
		var i := 0
		for l: Dictionary in [{"jacket": 6, "under": 1, "pants": 2, "boxers": 0}, {"jacket": 1, "pants": 3, "boxers": 3}, {"jacket": 6, "under": 8, "pants": 5, "boxers": 4}]:
			main.vis.apply_look(Looks.DEFAULT.merged(l.merged({"pantsfit": 1}), true))
			await at(60, -6, 17.0); left(0.8 if i != 1 else -0.8); await secs(0.7); await shot("hang_spel_%d" % i)
			var c := Camera3D.new(); c.fov = 38; main.add_child(c); var p: Vector3 = main.vis.global_position
			c.look_at_from_position(p + Vector3(0.5, 1.5, 2.6), p + Vector3(0, 0.75, 0)); c.make_current(); await shot("hang_spel_%dn" % i); main.cam.make_current(); c.queue_free(); left(0); i += 1
		return
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("b8c4dc"); env.environment.ambient_light_energy = 0.9
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.4; root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 5.6; cam.make_current()
	for side: String in ["b", "f"]:
		var s := -1.0 if side == "b" else 1.0
		sun.rotation_degrees = Vector3(-38, 58 if s > 0 else -122, 0)
		cam.position = Vector3(12 * s, 3.4, 3.0); cam.look_at(Vector3.ZERO)
		var made: Array[Node] = []
		for i in P.size():
			var v := RiderVisual.new(); v.force_pose = P[i]; root.add_child(v); made.append(v)
			v.apply_look(Looks.DEFAULT.merged({"pantsfit": 1, "pants": i % 6, "boxers": (i + 4) % 6, "under": i % 13, "jacket": 6 if i % 3 else (i / 3) % 6, "gloves": 1 + i % 5}, true))
			v.position = cam.global_basis.x * ((i % 6) * 1.65 - 4.1) + cam.global_basis.y * (1.05 - (i / 6) * 1.8)
		await secs(0.2); await shot("hang_" + side)
		for i: int in [0, 1, 5, 7, 12, 14, 15, 16] if part == "nara" else []:
			var o := cam.global_transform; var sz := cam.size; cam.size = 1.15
			cam.global_position += (made[i] as Node3D).position + Vector3(0, 0.72, 0); await secs(0.04); await shot("hang_%d%s" % [i, side]); cam.global_transform = o; cam.size = sz
		for v in made: v.queue_free()
		await secs(0.05)
