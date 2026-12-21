extends TestHarness
func close(n: String, off: Vector3, look: Vector3, fov := 30.0) -> void:
	var c := Camera3D.new(); c.fov = fov; main.add_child(c)
	var b := Basis(Vector3.UP, main.vis.global_rotation.y); var p := rider.global_position
	c.look_at_from_position(p + b * off, p + b * look); c.make_current()
	await secs(0.1); await shot(n); main.cam.make_current(); c.queue_free()
func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	await secs(0.5)
	await close("f_head", Vector3(1.0, 1.55, -0.35), Vector3(0.0, 1.42, 0))
	await close("f_body", Vector3(3.2, 1.1, -1.3), Vector3(0, 0.8, 0))
	await close("f_hand", Vector3(1.0, 0.95, -0.7), Vector3(0.1, 0.8, -0.25))
