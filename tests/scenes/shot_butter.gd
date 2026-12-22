extends TestHarness
## Butters. --shot butter:pose (stillbilder av poserna), butter:ride, butter:spin, butter:land, butter:still (i spelet)

func run() -> void:
	if part == "pose":
		await _poses(); return
	main.panel.visible = false
	if runs("ride"): await _ride()
	if runs("spin"): await _spin()
	if runs("land"): await _landing()
	if runs("still"): await _still()


func _poses() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_8X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.75
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 58, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 25.0; root.add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; root.add_child(fl)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 20; cam.make_current()
	for p: Array in [["nose_press", -1.0], ["tail_press", 1.0]]:
		var made: Array[Node3D] = []
		for i in 3:
			var v := RiderVisual.new(); v.force_pose = p[0]; v.force_flex = Vector2(p[1], [0.3, 0.6, 1.0][i]); root.add_child(v)
			made.append(v)
		for view: Array in [["toe", Vector3(1, 0.10, 0)], ["heel", Vector3(-1, 0.15, 0.15)], ["bak", Vector3(-0.35, 0.25, 1)]]:
			var d := (view[1] as Vector3).normalized()
			var r := d.cross(Vector3.UP).normalized() * -1.0
			for i in 3: made[i].position = r * ((i - 1) * 2.0 - 0.4 * p[1] * signf(r.z))
			cam.look_at_from_position(d * 10.0 + Vector3(0, 0.72, 0), Vector3(0, 0.72, 0)); await secs(0.05)
			await shot("but_%s_%s" % [p[0], view[0]])
		for v in made: v.queue_free()
		await secs(0.03)


func side(file: String, off: Vector3) -> void:
	var c := Camera3D.new(); c.fov = 42; main.add_child(c)
	var p: Vector3 = main.vis.global_position + rider.focus
	var q := Basis(Vector3.UP, rider.heading)
	c.look_at_from_position(p + q * off, p + Vector3(0, 0.7, 0)); c.make_current()
	await get_tree().process_frame; await get_tree().process_frame
	await shot(file); main.cam.make_current(); c.queue_free()


func _ride() -> void:
	for k: Array in [["nos", JOY_AXIS_TRIGGER_RIGHT], ["svans", JOY_AXIS_TRIGGER_LEFT]]:
		for d: float in [0.35, 0.6, 1.0]:
			await at(62, 0, 11.0); await secs(0.3)
			trig(k[1], d); await secs(0.7)
			await shot("bs_%s_%d" % [k[0], int(d * 100)])
			await side("bs_%s_%d_sida" % [k[0], int(d * 100)], Vector3(3.6, 1.0, -0.6))


func _spin() -> void:
	await at(62, 0, 10.0); trig(JOY_AXIS_TRIGGER_RIGHT, 1.0); await secs(0.4); left(1)
	for i in 6:
		await secs(0.13); await shot("bs_snurr_%d" % i)
	left(0); trig(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	for i in 3:
		await secs(0.1); await shot("bs_ner_%d" % i)


func _landing() -> void:
	await at(300, -15, 9.0); button(JOY_BUTTON_A, true); await secs(0.6); button(JOY_BUTTON_A, false); await secs(0.2)
	trig(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await until(func() -> bool: return rider.land_eta < 0.1, 3)
	for i in 6:
		await side("bs_land_%d" % i, Vector3(3.6, 1.0, -0.6)); await secs(0.05)
	button(JOY_BUTTON_A, true); await secs(0.35); await side("bs_pop_0", Vector3(3.6, 1.0, -0.6)); button(JOY_BUTTON_A, false)
	for i in 3:
		await secs(0.05); await side("bs_pop_%d" % (i + 1), Vector3(3.6, 1.0, -0.6))


func _still() -> void:
	await at(14, 0); await secs(0.6); trig(JOY_AXIS_TRIGGER_LEFT, 1.0); await secs(0.8)
	await shot("bs_still"); await side("bs_still_sida", Vector3(3.6, 1.0, -0.6))
