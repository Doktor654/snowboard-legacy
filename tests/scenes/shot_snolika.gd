extends TestHarness
## Nära gran mot avståndsbild: samma skog ritad först med riktiga granar, sedan med bilder. --shot snolika:hill eller snolika:berget.
## Mäter ljusstyrkan och andelen vitt där det står träd, för alla looker, med och utan Cartoon. FEL om de skiljer för mycket.

func before() -> void: main.course_id = part


func run() -> void:
	main.panel.visible = false; main.hud.visible = false; main.menu.visible = false; main.vis.visible = false
	var lv := {}; var diff := 0 # det som verkligen ligger i grafikkortet
	for g: MultiMeshInstance3D in get_tree().get_nodes_in_group("tree_near"):
		for i in g.multimesh.instance_count:
			var o := g.multimesh.get_instance_transform(i).origin
			if lv.has(o): print("  två granar på samma plats ", o)
			lv[o] = roundi(g.multimesh.get_instance_custom_data(i).r)
	for g: MultiMeshInstance3D in get_tree().get_nodes_in_group("tree_far"):
		for i in g.multimesh.instance_count: diff += int(lv.get(g.multimesh.get_instance_transform(i).origin, -1) != roundi(g.multimesh.get_instance_custom_data(i).r) / 3)
	print("  %s %d granar, %d med olika snö nära och långt bort" % ["ok " if diff == 0 else "FEL", lv.size(), diff])
	var f: SnowField = main.field; var s: float = 190.0 if part == "hill" else 1010.0; var bad := 0
	var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = 50.0
	var views := [[Vector3(-3, 6, 0), Vector3(22, 6, 50)], [Vector3(3, 6, 0), Vector3(-22, 6, 50)]]
	for look: String in Atmosphere.LOOKS:
		main.atmo.set_look(look)
		for toon: bool in [true, false]:
			main.comic.enable(toon)
			for v in 2:
				var a: Vector3 = views[v][0]; var b: Vector3 = views[v][1]
				c.look_at_from_position(Vector3(f.center(s) + a.x, f.height(f.center(s) + a.x, -s) + a.y, -s), Vector3(f.center(s + b.z) + b.x, f.height(f.center(s + b.z) + b.x, -s - b.z) + b.y, -s - b.z)); c.make_current()
				var none := await _img(-1.0); var near := await _img(3000.0); var far := await _img(0.01)
				var n := _stat(near, none); var q := _stat(far, none); var ok := absf(n.x - q.x) < 0.04 and absf(n.y - q.y) < 0.06 and absf(n.z - q.z) / n.z < 0.06
				bad += int(not ok)
				print("  %s %s %s vy %d: ljus %.3f / %.3f   snö %.0f %% / %.0f %%   yta %.0f / %.0f" % ["ok " if ok else "FEL", look, "tecknad" if toon else "vanlig", v, n.x, q.x, n.y * 100.0, q.y * 100.0, n.z, q.z])
				if look == "punchy": near.save_png("res://shots/snolika_%s_%s_%d_nara.png" % [part, "t" if toon else "v", v]); far.save_png("res://shots/snolika_%s_%s_%d_bild.png" % [part, "t" if toon else "v", v])
	print("  snolika %s: %d fel" % [part, bad])


func _img(r: float) -> Image:
	for n: Node3D in get_tree().get_nodes_in_group("tree_near") + get_tree().get_nodes_in_group("tree_far"): n.visible = r >= 0.0
	if r >= 0.0: Scenery.set_tree_range(get_tree(), r)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image(); i.convert(Image.FORMAT_RGB8); return i


## Medelljus, andel vitt/ljusblått och yta (rutor) där bilden skiljer sig från samma vy utan granar
func _stat(i: Image, none: Image) -> Vector3:
	var l := 0.0; var w := 0.0; var n := 0.0
	for y in range(0, i.get_height(), 3): for x in range(0, i.get_width(), 3):
		var a := i.get_pixel(x, y); var b := none.get_pixel(x, y)
		if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.10: continue
		n += 1.0; l += a.get_luminance(); w += float(a.b > 0.55)
	return Vector3(l / n, w / n, n)
