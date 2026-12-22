extends TestHarness
## Alla frisyrer mot alla mössor. --shot hatt:N  (N = 1 goggles på, 2 uppskjutna)
const PX := 170
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var vp := SubViewport.new(); vp.size = Vector2i(PX, PX); vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("8f9aa5"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("a8b8d8"); env.ambient_light_energy = 0.8
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 52, 0); sun.light_energy = 1.4; add_child(sun)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 22; cam.environment = env; cam.make_current()
	var nh: int = Looks.ITEMS.hair.size(); var sheet := Image.create(PX * nh, PX * 10, false, Image.FORMAT_RGB8)
	var v := RiderVisual.new(); v.force_pose = "idle"; add_child(v); await secs(0.1)
	for hat in 5:
		for hair in nh:
			v.apply_look(Looks.DEFAULT.merged({"hat": hat, "hair": hair, "goggles": int(part), "haircol": 3, "hatcol": 3, "face": hair % 5, "jacket": 6, "under": 1}, true))
			var h := v.skel.global_transform * v.skel.get_bone_global_pose(v._b["head"])
			for k in 2:
				var a: float = [0.6, 2.2][k]
				cam.look_at_from_position(h * Vector3(sin(a) * 1.05, 0.2, cos(a) * 1.05), h * Vector3(0, 0.09, 0)); await get_tree().process_frame; await RenderingServer.frame_post_draw
				var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, PX, PX), Vector2i(hair * PX, (hat * 2 + k) * PX))
	sheet.save_png("res://shots/hatt%s.png" % part)
