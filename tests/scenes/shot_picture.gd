extends TestHarness
## Alla bildlooker från samma kamera med samma frusna åkare: --shot picture:carve, view, shade, face, back.
## picture:soft släcker en orsak till oskärpa i taget, picture:menu visar inställningarna och garderoben,
## picture:fps mäter tiden per look.
## Arket: python tools/sheet.py l_carve.png 2 p_carve_current:Current p_carve_clean:Clean ...

## Filtret i det första bygget (f41d120), för jämförelse
const OLD_POST := "shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen, uv).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 1.0 - 0.18 * amount);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.35 * amount);
	c = mix(c, mix(vec3(0.10, 0.12, 0.17), vec3(1.0, 0.955, 0.86), c), 0.34 * amount);
	vec2 px = floor(FRAGCOORD.xy / 1.5);
	float g = h(px + fract(TIME * 7.13) * 91.0) - 0.5;
	c += g * 0.085 * amount * (1.0 - 0.55 * l);
	float v = length((uv - 0.5) * vec2(1.05, 0.9));
	c *= 1.0 - smoothstep(0.42, 0.86, v) * 0.42 * amount;
	COLOR = vec4(c, 1.0);
}"
const DARK := {"jacket": 1, "under": 8, "hat": 3, "goggles": 2, "gloves": 2, "pants": 2, "face": 0, "skin": 1, "hair": 6, "haircol": 2}
const LOUD := {"jacket": 4, "under": 7, "hat": 1, "goggles": 1, "lens": 1, "gloves": 4, "pants": 5, "board": 3}
var atmo: Atmosphere
var view: Camera3D


func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	main.panel.visible = false
	main.hud.visible = false
	atmo = main.atmo
	view = Camera3D.new(); view.near = 0.05; add_child(view)
	call(part if part != "view" else "view_")
	await done


signal done

func dress(l: Dictionary) -> void:
	main.vis.apply_look(Looks.DEFAULT.merged(l, true))


## Kameran sedd från åkaren
func aim(off: Vector3, look := Vector3(0, 0.5, 0), fov := 45.0) -> void:
	var p: Vector3 = main.vis.global_position
	var q := p + off
	q.y = maxf(q.y, main.field.height(q.x, q.z) + 0.3)
	view.fov = fov; view.look_at_from_position(q, p + look); view.make_current()


func frames(n: int) -> void:
	for i in n: await RenderingServer.frame_post_draw


func all(name_: String) -> void:
	get_tree().paused = true
	for id: String in Atmosphere.LOOKS:
		atmo.set_look(id); await frames(5); await shot("p_%s_%s" % [name_, id])
	round2(); await frames(5); await shot("p_%s_round2" % name_)
	old(); await frames(5); await shot("p_%s_old" % name_)
	new_()


## b172581 exakt: Current utan de gemensamma skärpefixarna
func round2() -> void:
	atmo.apply(Atmosphere.BASE.merged({"post_sharpen": 0.0, "env_glow_bloom": 0.04}, true))


func old() -> void:
	atmo.apply(Atmosphere.BASE.merged({"env_glow_bloom": 0.04, "sun_energy": 2.0, "env_tonemap_white": 1.9}, true))
	atmo.sun.light_angular_distance = 0.6; atmo.sun.shadow_blur = 1.2
	var s := Shader.new(); s.code = OLD_POST
	var m := ShaderMaterial.new(); m.shader = s; atmo.post.set_meta("m", atmo.post.material); atmo.post.material = m
	get_viewport().scaling_3d_scale = 0.78; get_viewport().msaa_3d = Viewport.MSAA_2X


func new_() -> void:
	atmo.post.material = atmo.post.get_meta("m")
	atmo.sun.light_angular_distance = 0.0; atmo.sun.shadow_blur = 2.2
	get_viewport().scaling_3d_scale = 1.0; get_viewport().msaa_3d = Viewport.MSAA_4X


func ride() -> void:
	await at(60, -6, 19.0); left(0.9); await secs(0.7); left(-1.0); await secs(0.95)


func carve() -> void:
	dress(LOUD); await ride(); aim(Vector3(-3.2, 0.7, -1.2)); await all("carve"); done.emit()


func view_() -> void:
	dress(LOUD); await ride(); aim(Vector3(1.2, 2.3, 5.0), Vector3(0.6, 0.6, -12.0), 65.0); await all("view"); done.emit()


func shade() -> void:
	dress(DARK); await at(101, main.field.center(101) + 20.0, 12.0); await secs(0.5); aim(Vector3(-1.4, 1.3, -3.2), Vector3(0, 0.8, 0)); await all("shade"); done.emit()


func face() -> void:
	dress(DARK); await ride(); aim(Vector3(0.7, 1.4, -1.9), Vector3(-0.35, 0.92, 0), 30.0); await all("face"); done.emit()


func back() -> void:
	dress(DARK); await ride(); aim(Vector3(-0.7, 1.5, 1.9), Vector3(0, 1.1, 0), 30.0); await all("back"); done.emit()


## Vad som gör bilden mjuk, en sak i taget från samma kamera
func soft() -> void:
	dress(LOUD); await ride(); aim(Vector3(1.2, 2.3, 5.0), Vector3(0.6, 0.6, -12.0), 65.0)
	get_tree().paused = true
	round2(); await frames(5); await shot("s_base")
	for k: String in ["zenith", "mid", "horizon", "haze"]: atmo.sky.set_shader_parameter(k, null)
	await frames(5); await shot("s_skydefault"); round2()
	atmo.env.glow_enabled = false; await frames(5); await shot("s_noglow"); atmo.env.glow_enabled = true
	atmo.env.fog_enabled = false; await frames(5); await shot("s_nofog"); atmo.env.fog_enabled = true
	atmo.env.ssao_enabled = false; await frames(5); await shot("s_nossao"); atmo.env.ssao_enabled = true
	get_viewport().texture_mipmap_bias = -0.5; await frames(5); await shot("s_mip"); get_viewport().texture_mipmap_bias = 0.0
	get_viewport().msaa_3d = Viewport.MSAA_8X; await frames(5); await shot("s_msaa8"); get_viewport().msaa_3d = Viewport.MSAA_4X
	atmo.sun.shadow_blur = 1.0; await frames(5); await shot("s_shadow"); atmo.sun.shadow_blur = 2.2
	atmo.set_look("classic"); await frames(5); await shot("s_sharp")
	done.emit()


## Tid per bild för varje look i samma frusna vy, två varv. Körs utan --fixed-fps.
func fps() -> void:
	dress(LOUD); await ride(); aim(Vector3(1.2, 2.3, 5.0), Vector3(0.6, 0.6, -12.0), 65.0)
	get_tree().paused = true; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	for lap in 2:
		for id: String in Atmosphere.LOOKS.keys() + ["round2", "old"]:
			if id == "round2": round2()
			elif id == "old": old()
			else: atmo.set_look(id)
			await frames(60)
			var gpu: Array[float] = []; var t := Time.get_ticks_usec()
			for i in 300: await frames(1); gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			gpu.sort(); print("  %d %-9s %4.0f fps, gpu %.2f ms" % [lap, id, 3e8 / (Time.get_ticks_usec() - t), gpu[150]])
			if id == "old": new_()
	done.emit()


## Inställningarna och garderoben i två looker: bara världen bakom får ändras
func menu() -> void:
	for id: String in ["classic", "punchy"]:
		Game.data.picture = id; atmo.set_look(id)
		main.menu.open_pause(); main.menu._settings(); main.menu._list.get_child(4).grab_focus()
		await frames(5); await shot("p_menu_" + id)
		main.menu._locker(); main.menu._model.rotation.y = 0.0; main.menu.set_process(false)
		await frames(5); await shot("p_locker_" + id); main.menu.set_process(true)
	done.emit()
