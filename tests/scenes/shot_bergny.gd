extends TestHarness
## Genomgång av Berget: --shot bergny:syn_<från>_<till> = vänster, mitten och höger var fyrtionde meter från spelets kamera, i ark.
## bergny:platser = fasta kameror till före och efter. Filerna får namnet ur --tag=.

var tag := "ny"


func before() -> void:
	main.course_id = "berget"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	await secs(0.3)
	var p := part.split("_")
	match p[0]:
		"syn": await _walk(int(p[1]), int(p[2]))
		"platser": await _spots()
		"karta": _map()


func grab_() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _walk(a: int, b: int) -> void:
	var f: SnowField = main.field; var rows := []; var s := a
	while s < b:
		var row := []
		for k: float in [-0.66, 0.0, 0.66]:
			await at(s, f.center(s) + f.half(s) * k); await secs(0.12)
			var i := await grab_(); i.convert(Image.FORMAT_RGB8); i.resize(640, 360, Image.INTERPOLATE_LANCZOS); row.append(i)
		rows.append(row); s += 40
	var sheet := Image.create(1920, 360 * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size():
		for c in 3: sheet.blit_rect(rows[r][c], Rect2i(0, 0, 640, 360), Vector2i(c * 640, r * 360))
	sheet.save_png("res://shots/bergny_syn_%s_%04d.png" % [tag, a])
	print("  klart ", a)


## Fasta kameror: [namn, från (x, meter över snön, s), mot, fov]. x räknas från banans mitt.
const SPOTS := [
	["topp", Vector3(3, 2.2, 74), Vector3(-10, 3, 48), 62.0], ["skal", Vector3(16, 16, 60), Vector3(-8, 0, 170), 60.0], ["hyllan", Vector3(4, 2.4, 186), Vector3(-14, 3, 158), 60.0],
	["hang", Vector3(6, 4, 306), Vector3(-15, 5, 270), 62.0], ["stock_a", Vector3(-13, 1.8, 226), Vector3(-19, 1, 206), 60.0], ["falt", Vector3(24, 14, 330), Vector3(-8, 0, 450), 60.0],
	["kuddar", Vector3(-6, 2.5, 512), Vector3(-16, 1.5, 488), 60.0], ["ravin", Vector3(20, 14, 590), Vector3(-8, -2, 690), 60.0], ["stock_b", Vector3(-15, 3, 690), Vector3(-21, 0, 660), 60.0],
	["klippan", Vector3(-4, 4, 902), Vector3(-10, 9, 862), 66.0], ["klippan2", Vector3(24, 6, 925), Vector3(-10, 8, 864), 55.0], ["skog", Vector3(-11, 2.6, 1064), Vector3(-17, 3, 1034), 62.0],
	["glantan", Vector3(-3, 3, 1162), Vector3(-17, 3, 1134), 60.0], ["stugan", Vector3(12, 5, 1250), Vector3(-8, 4, 1218), 62.0], ["sista", Vector3(8, 4, 1322), Vector3(-13, 4, 1290), 60.0],
	["sjon", Vector3(4, 7, 1340), Vector3(-4, 0, 1450), 62.0], ["is", Vector3(12, 2, 1400), Vector3(-10, 1, 1440), 62.0], ["start", Vector3(10, 4, -14), Vector3(-6, 0, 20), 62.0]]

func _spots() -> void:
	var f: SnowField = main.field; var names := part.split("_"); var row: Array[Image] = []
	main.vis.visible = false
	for a: Array in SPOTS:
		if names.size() > 1 and not str(a[0]) in part.trim_prefix("platser_").split(","): continue
		var p: Vector3 = a[1]; var q: Vector3 = a[2]; var c := Camera3D.new(); main.add_child(c); c.far = 1600; c.fov = a[3]
		p.x += f.center(p.z); q.x += f.center(q.z)
		c.look_at_from_position(Vector3(p.x, f.height(p.x, -p.z) + p.y, -p.z), Vector3(q.x, f.height(q.x, -q.z) + q.y, -q.z)); c.make_current()
		await secs(0.12); var i := await grab_(); i.convert(Image.FORMAT_RGB8); i.save_png("res://shots/bergny_%s_%s.png" % [tag, a[0]]); c.queue_free()
		i.resize(960, 540, Image.INTERPOLATE_LANCZOS); row.append(i)
	var sheet := Image.create(1920, 540 * ((row.size() + 1) / 2), false, Image.FORMAT_RGB8)
	for r in row.size(): sheet.blit_rect(row[r], Rect2i(0, 0, 960, 540), Vector2i(r % 2 * 960, r / 2 * 540))
	sheet.save_png("res://shots/bergny_ark_%s_%s.png" % [tag, names[1] if names.size() > 1 else "alla"])


## Höjder var meter, s -20..1500 och u -60..60, till en rå fil: underlag för kartan och profilen
func _map() -> void:
	var f: SnowField = main.field; var out := PackedFloat32Array(); var xs := PackedFloat32Array(); xs.resize(121)
	for s in range(-20, 1500):
		for i in 121: xs[i] = f.center(s) + i - 60
		out.append_array(f.heights(xs, s))
	for s in range(-20, 1500): out.append(f.center(s)); out.append(f.half(s))
	FileAccess.open("res://shots/karta_%s.bin" % tag, FileAccess.WRITE).store_buffer(out.to_byte_array())
