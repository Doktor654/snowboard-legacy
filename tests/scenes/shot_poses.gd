extends TestHarness
## Kontaktkarta över poser. --shot poses (gamla), poses:nya (grepp och räcken stort från två håll, lagda svängar mot snön)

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
	if part == "nya":
		await _new(root); return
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


## Stora bilder: en kolumn per pose, en rad per håll
func _new(root: Node3D) -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.1
	cam.position = Vector3(12, 3.4, 0); cam.look_at(Vector3.ZERO); cam.make_current()
	var views := [-22.0, 150.0]
	for f: Array in [["grepp1", ["grab_rocket", "grab_dracula", "grab_truck", "grab_japan"]], ["grepp2", ["grab_nuclear", "grab_roast", "grab_crail", "grab_mute"]],
			["grepp3", ["grab_rocket_a", "grab_rocket_b", "grab_dracula_a", "grab_dracula_b"]], ["grepp4", ["grab_truck_a", "grab_truck_b", "grab_japan_a", "grab_japan_b"]],
			["grepp5", ["grab_nuclear_a", "grab_nuclear_b", "grab_roast_a", "grab_roast_b"]], ["grepp6", ["grab_crail_a", "grab_crail_b", "grab_rocket_sw", "grab_dracula_sw"]],
			["rail", ["noseslide", "tailslide", "slide"]]]:
		var made: Array[Node] = []
		var n: int = f[1].size()
		for i in n * 2:
			var v := RiderVisual.new(); v.force_pose = f[1][i % n]; root.add_child(v); made.append(v)
			v.rotation_degrees.y = views[i / n]
			v.position = _cell(cam, i % n, n, 0.35 if i < n else -1.65)
			if f[0] == "rail":
				var e: float = {"noseslide": -0.55, "tailslide": 0.55, "slide": 0.0}[v.force_pose]
				v.add_child(_box(Vector3(2.2, 0.07, 0.07), Vector3(0, -0.035, e), Color("c8452e")))
		await secs(0.2); await shot("poses_" + f[0])
		for v in made: v.queue_free()
		await secs(0.05)
	# brädan på kant och snön vågrät, som i spelet: framifrån, bakifrån och längs färden
	for f: Array in [["eurocarve", 55.0], ["layback", -50.0]]:
		var made: Array[Node] = []
		for i in 4:
			var piv := Node3D.new(); root.add_child(piv); made.append(piv)
			piv.position = _cell(cam, i % 2, 2, 0.25 if i < 2 else -1.75); piv.rotation_degrees.y = [-15.0, 165.0, 75.0, -120.0][i]
			var v := RiderVisual.new(); v.force_pose = f[0]
			var q := Basis(Vector3.FORWARD, deg_to_rad(f[1]))
			v.basis = q; v.position = -(q * Vector3(0.148 * signf(f[1]), 0.012, 0)); piv.add_child(v)
			var sn := _box(Vector3(2.6, 0.004, 2.2), Vector3(0.5 * signf(f[1]), -0.002, 0), Color(0.92, 0.96, 1.0, 0.45)); piv.add_child(sn)
		await secs(0.2); await shot("poses_" + f[0])
		for v in made: v.queue_free()
		await secs(0.05)


func _cell(cam: Camera3D, col: int, cols: int, y: float) -> Vector3:
	return cam.global_basis.x * ((col + 0.5) / cols - 0.5) * cam.size * 16.0 / 9.0 + cam.global_basis.y * y


func _box(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b; m.position = pos
	var mt := StandardMaterial3D.new(); mt.albedo_color = col; mt.roughness = 0.8; mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	if col.a < 1.0: mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mt; return m
