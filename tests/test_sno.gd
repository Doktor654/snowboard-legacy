extends TestHarness
## Snön på granarna och stenarna: sno:hill, sno:berget. Andelarna lite/lagom/mycket stämmer, nära gran och avståndsbild får samma
## snömängd, bilderna är bakade för alla nivåer och skogen blir likadan varje gång. Ljuset jämförs i bild med --shot snolika.

func before() -> void: main.course_id = part if part else "hill"


func run() -> void:
	var near := {}; var far := {}; var count := [0, 0, 0]; var n := 0; var same := 0; var pairs := 0; var check_ := true
	for g: MultiMeshInstance3D in get_tree().get_nodes_in_group("tree_near"):
		var t: Array = g.get_meta("trees"); check_ = check_ and t.size() == g.multimesh.instance_count
		for i in t.size(): near[_key(t[i].origin)] = g.get_meta("snow")[i]
	for g: MultiMeshInstance3D in get_tree().get_nodes_in_group("tree_far"):
		for t: Array in g.get_meta("trees"): far[_key(t[1].origin)] = t[2]
	var ok := check_ and near.size() == far.size() and near.size() > 300
	for k: Vector2i in near: ok = ok and far.get(k, -1) == near[k]; count[int(near[k]) / 2] += 1; n += 1
	check(ok, "samma snönivå på gran och avståndsbild (%d granar)" % n)
	var share: Array = SnowLoad.SHARE[main.course.id]; var got := []; var off := 0.0
	for i in 3: got.append(100.0 * count[i] / n); off = maxf(off, absf(got[i] - share[i]))
	check(off < 1.5, "lite/lagom/mycket är %.1f/%.1f/%.1f %%, ska vara %s" % (got + [share]))
	var pts := near.keys(); pts.sort()
	for i in pts.size(): # granar med lite snö ska inte stå i klungor
		if near[pts[i]] > 1: continue
		for j in range(i + 1, pts.size()):
			if pts[j].x - pts[i].x > 40: break
			if near[pts[j]] < 2 and Vector2(pts[i] - pts[j]).length() < 40.0: same += 1
		pairs += 1
	check(same <= pairs * 0.25, "granar med lite snö står utspridda (%d av %d har en likadan inom 4 m)" % [same, pairs])
	var trees := []; for k: Vector2i in near: trees.append(["tree_a", Transform3D(Basis(), Vector3(k.x, 0, k.y) * 0.1)])
	var again := trees.map(func(t: Array) -> Array: return t.duplicate()); SnowLoad.deal(trees, main.course.id); SnowLoad.deal(again, main.course.id)
	check(trees.map(func(t: Array) -> int: return t[2]) == again.map(func(t: Array) -> int: return t[2]), "samma skog ger samma snö varje gång")
	var img := Image.new(); img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/textures/tree_impostor.png")); var cell := Scenery.IMPOSTOR_CELL; var rows: Array[float] = []
	check(img.get_size() == Vector2i(cell.x * Scenery.TREE_KINDS.size(), cell.y * SnowLoad.LEVELS), "avståndsbilden har en rad per snönivå %s" % img.get_size())
	for l in SnowLoad.LEVELS:
		var white := 0; var all := 0
		for y in range(l * cell.y, (l + 1) * cell.y, 3): for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			if c.a > 0.5: all += 1; white += int(c.b > 0.55)
		rows.append(100.0 * white / all)
	check(maxf(rows[0], rows[1]) < 28.0 and minf(rows[2], rows[3]) > 28.0 and maxf(rows[2], rows[3]) < 58.0 and minf(rows[4], rows[5]) > 58.0, "snön i bilderna ökar med nivån: %s %% vitt" % [rows.map(func(f: float) -> int: return int(f))])
	var snow := get_tree().get_nodes_in_group("rock_snow"); var tri := 0; var sane := true
	for m: MeshInstance3D in snow:
		var a := m.mesh.surface_get_arrays(0); tri += a[Mesh.ARRAY_INDEX].size() / 3
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]: sane = sane and v.is_finite()
		for v: Vector3 in a[Mesh.ARRAY_NORMAL]: sane = sane and absf(v.length() - 1.0) < 0.01
	check(snow.size() > 0 and snow.size() < 60 and tri > 1000 and tri < 90000 and sane, "snö på stenarna: %d nät, %d trianglar" % [snow.size(), tri])


func _key(o: Vector3) -> Vector2i: return Vector2i(roundi(o.x * 10.0), roundi(o.z * 10.0))
