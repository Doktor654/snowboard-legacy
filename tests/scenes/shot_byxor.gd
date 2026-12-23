extends TestHarness
## Byxorna nära, båda passformerna, fyra håll. --shot byxor:fore eller byxor:efter (delen blir filnamnet), byxor:spel_fore i backen
const ITEMS := [9, 7, 10] # sten, jeans, cargo
var comic: MeshInstance3D

## Studio med samma sol som i spelet. toon = tecknat läge
static func studio(host: Node, size: Vector2i) -> Array:
	var root := Node3D.new(); host.add_child(root); host.get_viewport().msaa_3d = Viewport.MSAA_4X; DisplayServer.window_set_size(size)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 36, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.5; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 14.0
	root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.near = 0.08; cam.make_current()
	var q := MeshInstance3D.new(); q.mesh = QuadMesh.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/comic.gdshader"); m.render_priority = -128; q.material_override = m; q.extra_cull_margin = 16000.0; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(q); q.visible = false
	for k: String in Comic.KEYS: m.set_shader_parameter(k, Comic.STYLE.get(k, 0.0))
	m.set_shader_parameter("sun_dir", sun.global_basis.z); m.set_shader_parameter("ground_p", Vector3(0, -50, 0)); m.set_shader_parameter("near_plane", cam.near)
	return [root, cam, q, m]


func run() -> void:
	if part.begins_with("spel"):
		main.panel.visible = false; main.hud.visible = false
		for f in 2:
			main.vis.apply_look(Looks.DEFAULT.merged({"jacket": 6, "under": 13, "pants": 9, "pantsfit": f}, true))
			await at(60, -6, 17.0); left(0.8); await secs(0.7); await shot("byx_%s_%d" % [part, f]); left(0)
		return
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var st := studio(self, Vector2i(1500, 1000)); var cam: Camera3D = st[1]; cam.fov = 16.0
	for it: int in ITEMS:
		for f in 2:
			var v := RiderVisual.new(); v.force_pose = "ride" if part.ends_with("ride") else "idle"; st[0].add_child(v); v.apply_look(Looks.DEFAULT.merged({"jacket": 6, "under": 13, "pants": it, "pantsfit": f, "boxers": 0}, true))
			for n: String in v.parts: if n in ["Board", "Bindings"]: v.parts[n].visible = false
			st[3].set_shader_parameter("rider", Vector3(0, 0.75, 0))
			for h in 4:
				cam.look_at_from_position(Vector3(0, 0.75, 0) + Vector3(4.6, 0, 0).rotated(Vector3.UP, [0.0, 0.75, PI / 2, PI][h]), Vector3(0, 0.53, 0)); await secs(0.05)
				for t in 2: st[2].visible = t == 1; await get_tree().process_frame; await shot("byx/%s_%d%d%d%s" % [part, it, f, h, "t" if t else ""])
			v.queue_free()
