extends TestHarness
## Frisyrer i spelets riktiga stil: tusch, kantljus och raster. --shot frilla:<ark>
## Ark: fil i shots/<ark>.json med [{"_px", "_vink", "_tilt", "_size", "_up"}, {val, "_pose", "_turn"}, ...]. En rad per utseende, en kolumn per vinkel (grader, 0 = framifrån).
## frilla:spel+<fil> kör åkaren i backen och tar bilden bakifrån med spelets kamera.
const BASE := {"jacket": 6, "under": 18, "hat": 0, "goggles": 0, "buff": 0, "gloves": 0, "haircol": 1}
var vp: SubViewport
var cam: Camera3D
var sun: DirectionalLight3D
var ink: ShaderMaterial
var v: RiderVisual


static func hair(mesh: String) -> int:
	return Looks.ITEMS.hair.find_custom(func(d: Dictionary) -> bool: return d.mesh == mesh)


func studio(size: Vector2i) -> void:
	var env: Environment = main.atmo.env.duplicate(); ink = main.comic.mat.duplicate()
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	vp = SubViewport.new(); vp.size = size; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.own_world_3d = true; add_child(vp)
	env.background_mode = Environment.BG_COLOR; env.background_color = Color("9fb0c4"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("a9bbe0"); env.ambient_light_energy = 0.85
	env.fog_enabled = false; env.volumetric_fog_enabled = false; env.glow_enabled = false; env.ssao_enabled = false
	sun = DirectionalLight3D.new(); sun.light_color = Color("ffdcb0"); sun.light_energy = 1.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 10.0; vp.add_child(sun)
	cam = Camera3D.new(); vp.add_child(cam); cam.environment = env; cam.make_current(); cam.fov = 14.0; cam.near = 0.08
	var q := MeshInstance3D.new(); q.mesh = QuadMesh.new(); q.material_override = ink; q.extra_cull_margin = 16000.0; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; vp.add_child(q)
	for k: Array in [["near_plane", 0.08], ["ground_p", Vector3(0, -5, 0)], ["ground_n", Vector3.UP], ["crew_n", 0], ["deep", 0.0], ["rider", Vector3(0, 0.75, 0)]]: ink.set_shader_parameter(k[0], k[1])
	v = RiderVisual.new(); v.force_pose = "idle"; vp.add_child(v); await get_tree().process_frame


func snap_() -> Image:
	await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); return im


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	if part.begins_with("spel"): await ingame(part.get_slice("+", 1)); return
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://shots/%s.json" % part)); var opt: Dictionary = rows.pop_front()
	var px := int(opt.get("_px", 360)); var ang: Array = opt.get("_vink", [0, 40, 90, 140, 180]); await studio(Vector2i(px, px))
	var out := Image.create(px * ang.size(), px * rows.size(), false, Image.FORMAT_RGB8)
	for i in rows.size():
		var r: Dictionary = rows[i]; var look := Looks.DEFAULT.merged(BASE, true).merged(r, true)
		if r.has("hair") and r.hair is String: look.hair = hair(r.hair)
		v.force_pose = r.get("_pose", opt.get("_pose", "idle")); v._w.clear(); v._base.clear(); v.apply_look(look); await secs(0.6 if r.has("_pose") or i == 0 else 0.05)
		for k in ang.size():
			var h := (v.skel.global_transform * v.skel.get_bone_global_pose(v._b["head"])).orthonormalized()
			var a := deg_to_rad(float(ang[k])); var up := float(r.get("_up", opt.get("_up", 0.05))); var d := Vector3(sin(a), float(opt.get("_tilt", 0.10)), cos(a)) # huvudets rum: z är framåt
			var aim := h * Vector3(0, up, 0); cam.fov = float(opt.get("_size", 13.0)); cam.look_at_from_position(aim + h.basis * d * 1.9, aim, h.basis.y if opt.get("_rakt", true) else Vector3.UP)
			sun.global_basis = cam.global_basis * Basis.from_euler(Vector3(-0.70, 0.75, 0)); var to := sun.global_basis.z
			ink.set_shader_parameter("sun_dir", to); ink.set_shader_parameter("rim_dir", (cam.global_basis * Vector3(-0.8, 0.35, -0.45)).normalized())
			out.blit_rect(await snap_(), Rect2i(0, 0, px, px), Vector2i(k * px, i * px))
	out.save_png("res://shots/frilla_%s.png" % part)


## Bakifrån i backen med spelets egen kamera. Filen: [{val, "_goofy", "_s", "_x", "_steer"}, ...]
func ingame(file: String) -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080)); main.panel.visible = false; main.rivals.visible = false
	var i := 0
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://shots/%s.json" % file)):
		var look := Looks.DEFAULT.merged(r, true)
		if r.hair is String: look.hair = hair(r.hair)
		Game.data.goofy = r.get("_goofy", true); main.vis.apply_look(look)
		await at(float(r.get("_s", 60)), float(r.get("_x", 0)), 15.0); left(float(r.get("_steer", 0.0)), float(r.get("_fram", 0.0))); await secs(1.1)
		main.hud.visible = false; await shot("frilla_spel_%s_%d" % [file, i]); left(0); i += 1
