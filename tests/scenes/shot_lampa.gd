extends TestHarness
## Pannlampan på olika mössor och frisyrer, framifrån och från sidan: --shot lampa

func run() -> void:
	const PX := 300
	var vp := SubViewport.new(); vp.size = Vector2i(PX, PX); vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.own_world_3d = true; add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("8f9aa5"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("a8b8d8"); env.ambient_light_energy = 0.8
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 52, 0); sun.light_energy = 1.4; vp.add_child(sun)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 22; cam.environment = env; cam.make_current()
	Game.data.lamp = true
	var sets: Array[Dictionary] = []
	for h in [0, 1, 4, 6, 7, 9, 11, 13]: if h < Looks.ITEMS.hat.size(): sets.append({"hat": h, "goggles": sets.size() % 3})
	for k: Array in [[0, 2, 3], [0, 0, 7], [0, 1, 11], [7, 2, 3]]: sets.append({"hat": k[0], "goggles": k[1], "hair": k[2]})
	var sheet := Image.create(PX * 6, PX * 4, false, Image.FORMAT_RGB8)
	for i in sets.size():
		var v := RiderVisual.new(); v.force_pose = "idle"; vp.add_child(v)
		Game.data.look = Looks.DEFAULT.merged(sets[i], true); v.apply_look(Game.data.look)
		var l := Headlamp.new(); l.setup(v); l.lamp.light_energy = 0.0
		for j in 3: await get_tree().process_frame
		var h := v.skel.global_transform * v.skel.get_bone_global_pose(v._b["head"])
		var fwd := -l._box.global_basis.z * Vector3(1, 0, 1); fwd = fwd.normalized()
		for k in 2:
			var d := fwd.rotated(Vector3.UP, [0.5, 1.75][k])
			cam.look_at_from_position(h.origin + d * 1.05 + Vector3.UP * 0.22, h.origin + Vector3.UP * 0.09); await get_tree().process_frame; await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, PX, PX), Vector2i((i % 3 * 2 + k) * PX, i / 3 * PX))
		v.queue_free(); await get_tree().process_frame
	sheet.save_png("res://shots/lampa.png")
