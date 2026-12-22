extends TestHarness
## Kontaktark för det som sitter på huvudet: ett utseende per rad, fem vinklar per rad. --shot huvud:<ark>
## Ark: mossa (sitter hatt och rem?), hal (alla tyg för ansiktet mot alla mössor och bågar), frisyr:N, eller fil i shots/<ark>.json med [{val}, ...] och ev. {"_pose", "_turn", "_px", "_vink"} först
const PX := 300
const V := [0.0, 0.7, 1.57, 2.45, 3.14]
const BASE := {"jacket": 6, "under": 7, "hat": 0, "goggles": 0, "buff": 0, "gloves": 0}
func _sets() -> Array:
	var o := []
	match part.get_slice("+", 0):
		"mossa":
			for h: Array in [[1, 0], [5, 0], [2, 1], [7, 0], [9, 1], [0, 0]]:
				for g in 3: o.append({"hat": h[0], "hatfit": h[1], "goggles": g, "hair": 1, "face": (o.size() * 2) % 5})
		"hal":
			for b in range(2, Looks.ITEMS.buff.size()):
				for h: Array in [[0, 0], [1, 0], [2, 1], [7, 0], [9, 1]]:
					for g in 3: o.append({"buff": b, "buffcol": (b * 3 + g) % Looks.ITEMS.buffcol.size(), "hat": h[0], "hatfit": h[1], "goggles": g, "hair": [1, 10, 6][g], "face": o.size() % 5, "beard": [0, 4, 0][g]})
		_:
			o = JSON.parse_string(FileAccess.get_file_as_string("res://shots/%s.json" % part))
	return o
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	var sets := _sets(); var opt := {}
	if sets[0].keys().any(func(k: String) -> bool: return k.begins_with("_")): opt = sets.pop_front()
	var vink: Array = opt.get("_vink", V); var px := int(opt.get("_px", PX)); var rad := int(opt.get("_rad", 1)) # utseenden per rad
	var vp := SubViewport.new(); vp.size = Vector2i(px, px); vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("8f9aa5"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("a8b8d8"); env.ambient_light_energy = 0.8
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 52, 0); sun.light_energy = 1.4; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 8.0; add_child(sun)
	var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-30, -110, 0); fill.light_energy = 0.7; add_child(fill)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = float(opt.get("_fov", 20)); cam.environment = env; cam.make_current()
	var sheet := Image.create(px * vink.size() * rad, px * ceili(sets.size() / float(rad)), false, Image.FORMAT_RGB8)
	var v := RiderVisual.new(); v.force_pose = opt.get("_pose", "idle"); add_child(v); await secs(0.1)
	for i in sets.size():
		if sets[i].has("_pose"): v.force_pose = sets[i]._pose
		v.apply_look(Looks.DEFAULT.merged(BASE, true).merged(sets[i], true)); await secs(0.35 if sets[i].has("_pose") else 0.04)
		var bone: String = sets[i].get("_ben", opt.get("_ben", "head"))
		var h := (v.skel.global_transform * v.skel.get_bone_global_pose(v._b[bone])).orthonormalized()
		var o: float = opt.get("_up", 0.075); var t: float = opt.get("_tilt", 0.14)
		for k in vink.size():
			var a := float(vink[k]); var d := 1.05
			cam.look_at_from_position(h * Vector3(sin(a) * d, t + o, cos(a) * d), h * Vector3(0, o, 0), h.basis.y); await get_tree().process_frame; await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, px, px), Vector2i((i % rad * vink.size() + k) * px, i / rad * px))
	sheet.save_png("res://shots/huvud_%s.png" % part)
