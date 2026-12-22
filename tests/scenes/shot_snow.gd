extends TestHarness
## Snö, spår och sprut från fasta vinklar. --shot snow, eller en del: snow:carve, snow:brake, snow:land, snow:powder, snow:ground, snow:props

func from(name_: String, off: Vector3, look := Vector3(0, 0.5, 0), fov := 45.0) -> void:
	var c := Camera3D.new(); c.fov = fov; c.near = 0.05; main.add_child(c)
	var p: Vector3 = main.vis.global_position
	c.look_at_from_position(p + off, p + look); c.make_current()
	await get_tree().process_frame
	p = main.vis.global_position
	var q := p + off
	q.y = maxf(q.y, main.field.height(q.x, q.z) + 0.3)
	c.look_at_from_position(q, p + look)
	await shot(name_)
	main.cam.make_current(); c.queue_free()


func run() -> void:
	main.panel.visible = false
	main.hud.visible = false
	if runs("carve"):
		await at(60, -6, 19.0); left(0.9); await secs(0.7); left(-1.0); await secs(0.95)
		await shot("n_carve")
		await from("n_carve_side", Vector3(-3.2, 0.7, -1.2)); await from("n_carve_front", Vector3(1.6, 0.8, -4.4))
		await from("n_carve_back", Vector3(0.6, 0.55, 3.4), Vector3(0, 0.3, 0))
		left(1.0); await secs(0.9); await shot("n_carve2")
		await from("n_tracks", Vector3(1.0, 3.2, -3.0), Vector3(-0.6, 0.0, 7.0), 60.0)
		await from("n_rider", Vector3(0.7, 1.5, -1.9), Vector3(0, 1.1, 0), 40.0)
	if runs("brake"):
		await at(70, 0, 18.0); await secs(0.3); left(0, 1.0); await secs(0.4); await shot("n_brake")
		await from("n_brake_side", Vector3(-3.4, 0.8, -1.6))
		await secs(0.6); await from("n_brake_track", Vector3(1.4, 2.0, -1.0), Vector3(0, 0, 5.0), 55.0); left(0)
	if runs("land"):
		var k: SnowField.Kicker = main.course.kicker_by_id["big"]
		await at(k.s0 - 26, k.x, 17.0); await until(func() -> bool: return -rider.global_position.z > k.lip - 9.0, 6)
		button(JOY_BUTTON_A, true); await until(func() -> bool: return -rider.global_position.z > k.lip - 0.5, 6)
		button(JOY_BUTTON_A, false); await secs(0.3)
		await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 5)
		await secs(0.05); await shot("n_land1"); await secs(0.08); await from("n_land_side", Vector3(-4.4, 1.0, -1.5)); await secs(0.1); await shot("n_land2")
		await secs(0.25); await shot("n_land3")
	if runs("powder"):
		await at(150, main.field.center(150) + 28.0, 17.0); left(-0.5); await secs(0.35); left(0.8); await secs(0.45)
		await shot("n_powder"); await from("n_powder_side", Vector3(-3.4, 0.9, -1.4))
	if runs("ground"):
		await at(100, 0, 0.0); await secs(0.4)
		terrain_marks(); await secs(0.3)
		await from("n_ground", Vector3(2.0, 0.8, -1.2), Vector3(2.6, 0.0, -4.5), 60.0)
		await from("n_ground_low", Vector3(1.2, 0.35, -2.6), Vector3(2.4, 0.02, -4.0), 50.0)
		await from("n_ground_far", Vector3(0, 9.0, 6.0), Vector3(4.0, 0.0, -16.0), 60.0)
	if runs("props"):
		await props()


## Två spår bredvid varandra: rakt och hård carve
func terrain_marks() -> void:
	var o: Vector3 = rider.global_position
	for k: Array in [[1.7, 0.0, 0.125, 0.2, 0.0, 0.0], [2.7, 0.8, 0.055, 0.7, 1.0, 0.1]]:
		var prev := {}
		for i in 61:
			var z := -2.0 - i * 0.15
			var dx: float = cos(i * 0.08) * 0.08 * k[1] / 0.15
			var c := {"pos": o + Vector3(k[0] + sin(i * 0.08) * k[1], 0, z), "side": Vector3(1, 0, dx).normalized(), "half": k[2], "depth": k[3], "edge": k[4] * signf(-sin(i * 0.08)), "churn": k[5], "along": i * 0.15}
			if prev.size(): main.terrain.paint(prev, c)
			prev = c


## Rekvisitan på nära håll: container, sten, gran, pallar, lada
func props() -> void:
	for a: Array in [["n_prop_box", 236.0, -18.5, Vector3(5.2, 1.9, 2.6)], ["n_prop_pallet", 288.0, 14.6, Vector3(-3.4, 1.5, 3.0)], ["n_prop_hut", 3.0, -15.0, Vector3(5.5, 2.0, -4.5)]]:
		var x: float = a[2]; var p := Vector3(x, main.field.height(x, -a[1]) + 1.0, -a[1])
		await look(a[0], p + a[3], p)
	var best := Vector3.ZERO
	for c in main.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (c as MultiMeshInstance3D).multimesh
		if mm.mesh.get_surface_count() > 2:
			best = mm.get_instance_transform(3).origin; break
	await look("n_prop_tree", best + Vector3(-4.0 * signf(best.x), 1.8, 5.0), best + Vector3(0, 2.2, 0))


func look(name_: String, at_: Vector3, to: Vector3) -> void:
	var c := Camera3D.new(); c.fov = 50; c.near = 0.05; main.add_child(c)
	at_.y = maxf(at_.y, main.field.height(at_.x, at_.z) + 0.8)
	c.look_at_from_position(at_, to); c.make_current()
	await get_tree().process_frame; await get_tree().process_frame
	await shot(name_)
	main.cam.make_current(); c.queue_free()
