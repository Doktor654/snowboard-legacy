extends TestHarness
## Stilprov från samma frusna ögonblick: --shot stil:carve (nära), stil:spel (spelkameran), stil:luft (trick), stil:fps

const STYLES := {"nu": {}, "tusch": {"ink": 1.0, "rim": 1.0, "cel": 0.8}, "tryck": {"ink": 1.0, "rim": 1.0, "cel": 0.8, "dots": 0.75}, "full": {"ink": 1.0, "ink_world": 0.9, "rim": 1.0, "cel": 1.0, "dots": 1.0, "ink_width": 3.4}}
var comic: Comic
signal done

## Före och efter på hela banan från spelkameran: --shot stil:bana1, stil:bana2
func tour(list: Array) -> void:
	for p: Array in list:
		get_tree().paused = false; await at(p[1], p[2], p[3]); await secs(0.35)
		get_tree().paused = true
		for on: bool in [false, true]:
			comic.enable(on); comic.set_style(Comic.STYLE); await frames(4); await shot("bana_%s_%s" % [p[0], "pa" if on else "av"])
	done.emit()

func bana1() -> void: await tour([["topp", 8.0, 0.0, 2.0], ["skog", 95.0, 26.0, 13.0], ["rail", 246.0, 7.0, 14.0]])
func bana2() -> void: await tour([["stora", 372.0, -8.0, 15.0], ["plaza", 478.0, 6.0, 12.0], ["mal", 680.0, 0.0, 14.0]])


func fake(n: int) -> void:
	var t: TrickTracker = main.session.tracker
	t.reset_run()
	for i in n: t._add({"kind": "air", "name": "T%d" % i, "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})
	t.combo_left = 60.0


func before() -> void:
	Game.data.look = Looks.DEFAULT.merged({"jacket": 4, "under": 7, "hat": 1, "goggles": 1, "lens": 1, "gloves": 4, "pants": 5, "board": 4}, true)


func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	main.panel.visible = false; main.hud.visible = false
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	comic = main.comic
	call(part); await done


func frames(n: int) -> void:
	for i in n: await RenderingServer.frame_post_draw


func all(name_: String) -> void:
	get_tree().paused = true
	for s: String in STYLES:
		comic.enable(s != "nu"); comic.set_style(STYLES[s]); await frames(4); await shot("st_%s_%s" % [name_, s])


func aim(off: Vector3, look: Vector3, fov: float) -> void:
	var c := Camera3D.new(); main.add_child(c); var p: Vector3 = main.vis.global_position
	var q := p + off; q.y = maxf(q.y, main.field.height(q.x, q.z) + 0.3)
	c.fov = fov; c.look_at_from_position(q, p + look); c.make_current()


func carve() -> void:
	await at(60, -6, 17.0); await secs(0.2); left(0.9); await secs(0.7); left(-1.0); await secs(0.95)
	aim(Vector3(-2.6, 0.9, -1.6), Vector3(0, 0.6, 0), 45.0); await all("carve"); done.emit()


func spel() -> void:
	await at(60, -6, 17.0); fake(5); left(0.9); await secs(0.7); left(-0.9); await secs(0.8); await all("spel"); done.emit()


## Mitt i ett hopp med grab, sett från spelkameran
func jump() -> void:
	var k: SnowField.Kicker = main.field.kickers[0]
	for q: SnowField.Kicker in main.field.kickers: if q.lip > 120.0 and q.width > k.width: k = q
	await at(k.lip - 26.0, k.x, 17.0); button(JOY_BUTTON_A, true)
	await until(func() -> bool: return -rider.global_position.z > k.lip - 1.0, 4.0); button(JOY_BUTTON_A, false); left(0.8)
	await secs(0.15); axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); right(-1.0, 0.0); await secs(0.55)


func film(mode: String) -> ShaderMaterial:
	var cl := CanvasLayer.new(); cl.layer = 6; main.add_child(cl)
	var bb := BackBufferCopy.new(); bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; cl.add_child(bb)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(r)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/film.gdshader"); r.material = m
	m.set_shader_parameter(mode, 1.0); return m


func luft() -> void:
	await jump(); get_tree().paused = true
	comic.enable(false); await frames(4); await shot("st_luft_nu")
	comic.enable(true)
	comic.set_style({"burst": 0.6, "ink": 1.0}); await frames(3); await shot("st_luft_small1")
	comic.set_style({"burst": 1.0, "ink": 1.0, "rim": 1.0, "cel": 0.8, "ink_width": 3.0}); await frames(3); await shot("st_luft_small2")
	done.emit()


func farg() -> void:
	await at(60, -6, 17.0); fake(6); left(0.9); await secs(0.7); left(-0.9); await secs(0.8); get_tree().paused = true
	comic.enable(false); var pm := main.atmo.post.material as ShaderMaterial
	await frames(4); await shot("st_farg_nu")
	pm.set_shader_parameter("saturation", 1.75); pm.set_shader_parameter("contrast", 0.85); pm.set_shader_parameter("light", Vector3(1.0, 0.97, 0.90)); pm.set_shader_parameter("dark", Vector3(0.05, 0.0, 0.20))
	await frames(4); await shot("st_farg_combo")
	pm.set_shader_parameter("saturation", 0.10); pm.set_shader_parameter("contrast", 0.75); await frames(4); await shot("st_farg_krasch")
	done.emit()


func kamera() -> void:
	comic.enable(false); await jump()
	get_tree().paused = true; await frames(2); await shot("st_kam_nu")
	var m := film("fish"); aim(Vector3(0.75, -0.25, 1.75), Vector3(0, 0.62, 0), 88.0); await frames(4); await shot("st_kam_fish")
	m.set_shader_parameter("fish", 0.0); m.set_shader_parameter("vhs", 1.0); main.cam.make_current(); main.atmo.set_look("tape")
	var l := Label.new(); l.text = "PLAY  \u25B6\n\n\n\n\n\n\n\n\n\n\n\nPM  3:14\nDEC 22 2001"; l.position = Vector2(300, 70)
	var f := SystemFont.new(); f.font_names = PackedStringArray(["OCR A Extended", "Consolas"]); f.font_weight = 700
	l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", 46); l.add_theme_constant_override("outline_size", 6); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	var cl := CanvasLayer.new(); cl.layer = 7; main.add_child(cl); cl.add_child(l)
	await frames(4); await shot("st_kam_vhs"); done.emit()


## Kraschen: färgen försvinner och kommer tillbaka
func krasch() -> void:
	await at(120, 0, 15.0); fake(4); await secs(0.8); rider.do_bail("Test")
	for i in 3: await secs([0.25, 0.9, 1.6][i]); await shot("krasch_%d" % i)
	done.emit()


## Vad varje del av bilden kostar när Cartoon är på
func kost() -> void:
	await at(372, -8.0, 15.0); await secs(0.35)
	get_tree().paused = true; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var e: Environment = main.atmo.env; var m := comic.mat
	var cases := {"allt": [func() -> void: pass, func() -> void: pass], "utan cartoon": [func() -> void: comic.enable(false), func() -> void: comic.enable(true)],
		"utan tuschlagret": [func() -> void: comic.visible = false, func() -> void: comic.visible = true],
		"med ssao": [func() -> void: e.ssao_enabled = true, func() -> void: e.ssao_enabled = false],
		"utan glow": [func() -> void: e.glow_enabled = false, func() -> void: e.glow_enabled = true],
		"utan vaerldstusch": [func() -> void: m.set_shader_parameter("ink_world", 0.0), func() -> void: m.set_shader_parameter("ink_world", 0.9)],
		"utan raster": [func() -> void: m.set_shader_parameter("dots", 0.0), func() -> void: m.set_shader_parameter("dots", 0.7)]}
	for lap in 2:
		for n: String in cases:
			cases[n][0].call(); await frames(30)
			var g: Array[float] = []
			for i in 150: await frames(1); g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			g.sort(); print("  %d %-18s gpu %.2f ms" % [lap, n, g[75]]); cases[n][1].call()
	for on: bool in [true, false]:
		e.ssao_enabled = on; await frames(4); await shot("ssao_%s" % on)
	done.emit()


func fps() -> void:
	await at(60, -6, 17.0); fake(5); left(0.9); await secs(0.7); left(-0.9); await secs(0.8)
	get_tree().paused = true; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	for lap in 2:
		for s: String in STYLES:
			comic.enable(s != "nu"); comic.set_style(STYLES[s]); await frames(40)
			var g: Array[float] = []
			for i in 200: await frames(1); g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			g.sort(); print("  %d %-6s gpu %.2f ms" % [lap, s, g[100]])
	done.emit()
