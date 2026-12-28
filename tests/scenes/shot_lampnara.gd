extends TestHarness
## Pannlampan nära, släckt och tänd, i åket: --shot lampnara:hill_night eller street

func before() -> void:
	main.course_id = part.get_slice("_", 0)
	if part.contains("_"): Game.data.hours = {main.course_id: part.get_slice("_", 1)}


func run() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	Game.data.quality = 2; main.atmo.set_quality(2)
	main.panel.visible = false; main.hud.visible = false; main.menu.visible = false
	var s: float = {"hill": 560.0, "berget": 1080.0, "street": 150.0}[main.course_id]
	await at(s, main.field.center(s), 15.0); left(0.2); await secs(1.0); neutral()
	get_tree().paused = true; process_mode = PROCESS_MODE_ALWAYS
	for on: bool in [false, true]:
		Game.data.lamp = on; main.lamp.fit(); await secs(0.5); await shot("lampnara_%s_%s" % [part, "pa" if on else "av"])
	var c := Camera3D.new(); add_child(c); c.near = 0.05; c.far = 2000; c.fov = 42
	var h: Vector3 = main.vis.skel.global_transform * main.vis.skel.get_bone_global_pose(main.vis._b["head"]).origin
	var f: Vector3 = -main.lamp._box.global_basis.z
	c.look_at_from_position(h + (f * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.45) * 2.1 + Vector3.UP * 0.1, h - Vector3.UP * 0.32); c.make_current()
	await secs(0.3); await shot("lampnara_%s_nara" % part)
