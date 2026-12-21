extends TestHarness
func close(n: String, off: Vector3) -> void:
	var c := Camera3D.new(); c.fov = 40; main.add_child(c)
	var p: Vector3 = main.vis.global_position
	c.look_at_from_position(p + off, p + Vector3(0, 0.75, 0)); c.make_current()
	await get_tree().process_frame; await get_tree().process_frame
	await shot(n); main.cam.make_current(); c.queue_free()

func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	var k: SnowField.Kicker = main.course.kicker_by_id["big"]
	await at(k.lip - 13, k.x, 16.0)
	button(JOY_BUTTON_A, true); left(1); await secs(0.55)
	await close("m_wind", Vector3(1.0, 1.2, -3.2))
	await until(func() -> bool: return -rider.global_position.z > k.lip - 0.5, 4)
	button(JOY_BUTTON_A, false); await secs(0.12); await close("m_pop", Vector3(1.0, 0.8, -3.4))
	await secs(0.35); await close("m_spin", Vector3(1.0, 0.4, -3.4)); left(0)
	await at(60, 4, 15.0); left(1); await secs(0.7); await shot("m_carve")
	button(JOY_BUTTON_A, true); await secs(0.25); left(0); button(JOY_BUTTON_A, false); await secs(0.25); await shot("m_carve_air")
	await secs(0.35); await shot("m_carve_land")
