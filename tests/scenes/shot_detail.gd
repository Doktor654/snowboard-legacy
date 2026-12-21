extends TestHarness

func close(name_: String, off: Vector3, look := Vector3(0, 0.9, 0)) -> void:
	var c := Camera3D.new(); c.fov = 42; main.add_child(c)
	var p := rider.global_position
	c.look_at_from_position(p + off, p + look); c.make_current()
	await get_tree().process_frame; await get_tree().process_frame
	await shot(name_)
	main.cam.make_current(); c.queue_free()
	await ticks(4)

func run() -> void:
	main.panel.visible = false
	await at(60, -4, 17.0); left(0.9); await secs(0.75); left(-1.0); await secs(0.95)
	await shot("d_carve")
	await close("d_carve_close", Vector3(1.2, 1.0, -4.2), Vector3(0, 0.6, 0))
	left(0, 1.0); await secs(0.5); await shot("d_brake"); left(0)
	var k: SnowField.Kicker = main.course.kicker_by_id["big"]
	await at(k.s0 - 26, k.x, 17.0); await secs(0.55); await shot("d_lip")
	button(JOY_BUTTON_A, true)
	await until(func() -> bool: return -rider.global_position.z > k.lip - 0.5, 6)
	button(JOY_BUTTON_A, false); await secs(0.2); right(1, 0); await secs(0.8)
	await close("d_grab", Vector3(2.6, 0.3, -2.4), Vector3(0, 0.6, 0))
	print("  grepp %.3f m, fot %.3f m" % [main.vis.grab_error(), main.vis.foot_error()])
	right(0, 0); await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 4)
	await secs(0.12); await shot("d_land")
	await at(330, 3, 17.0); await secs(0.2); rider.do_bail("Came in crooked"); await secs(0.35)
	await shot("d_bail1"); await secs(0.5); await close("d_bail2", Vector3(2.8, 1.4, 2.2), Vector3(0, 0.4, 0))
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 4); await secs(0.05); await shot("d_getup")
