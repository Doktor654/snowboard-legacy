extends TestHarness
## Tandpetare, klubba och snus i närbild. --shot mun, mun:locker

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1200, 900)); main.panel.visible = false; main.hud.visible = false
	var look: Dictionary = Game.data.look
	var cam := Camera3D.new(); main.add_child(cam); cam.fov = 14.0
	await at(60, 0, 0.0); await secs(0.5); cam.current = true
	for k in MouthBit.KINDS:
		var on := Looks.ITEMS.buff.find_custom(func(d: Dictionary) -> bool: return d.mesh == k)
		for i: int in [0, 3]:
			main.vis.apply_look(look.merged({"buff": on, "face": i, "skin": i % 5, "goggles": 2, "hair": i, "hat": 0}, true))
			var b: MouthBit = main.vis._bit; b._wait = 99.0; b._to = Vector2.ZERO
			await secs(0.7)
			var m: Vector3 = b._in.global_position; var up := Vector3.UP; var f: Vector3; var r: Vector3
			f = (main.vis.skel.global_transform * main.vis.skel.get_bone_global_pose(b.bone_idx)).basis * main.vis.skel.get_bone_global_rest(b.bone_idx).basis.inverse() * Vector3(1, 0, 0)
			r = f.cross(up).normalized()
			cam.look_at_from_position(m + f * 1.1 - r * 0.62 + up * 0.05, m + up * 0.03); await ticks(3); await shot("mun_%s_%d" % [k, i])
			cam.look_at_from_position(m + f * 1.2 + r * 0.05 + up * 0.03, m + up * 0.02); await ticks(3); await shot("mun_%s_%d_fram" % [k, i])
