extends TestHarness
## Sakerna på ryggen: hänger rätt, går fria från kroppen i alla poser, remmarna ligger på alla plagg och åkningen är oförändrad.

func run() -> void:
	if runs("plagg"): await clothes()
	if runs("poser"): await poses()
	if runs("fart"): await ride()
	if runs("tyg"): await cover()


func _wear(v: RiderVisual, o: Dictionary) -> BackItem:
	v.apply_look(Looks.DEFAULT.merged(o, true)); return v.skel.get_node_or_null("BackItem") as BackItem


static func _robe() -> int:
	return Looks.ITEMS.jacket.find_custom(func(d: Dictionary) -> bool: return d.get("mesh", "") == "robe")


## Av och på, gamla sparningar, och remmar på alla sorters plagg
func clothes() -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var v := RiderVisual.new(); v.force_pose = "grab_indy"; add_child(v)
	check(Looks.DEFAULT.back == 0 and _wear(v, {}) == null, "ingenting på ryggen från början")
	var old := Looks.DEFAULT.duplicate(); old.erase("back"); v.apply_look(old)
	check(v.skel.get_node_or_null("BackItem") == null, "en gammal sparning utan ryggsak fungerar")
	var good := true
	for i in range(1, Looks.ITEMS.back.size()):
		var b := _wear(v, {"back": i}); await ticks(1)
		good = good and b != null and b.kind == Looks.ITEMS.back[i].mesh and b.item.mesh != null and b.strap.mesh != null
	check(good, "alla %d saker går att ta på" % (Looks.ITEMS.back.size() - 1))
	_wear(v, {}); await ticks(2)
	check(v.skel.get_node_or_null("BackItem") == null and v.skel.get_node_or_null("BackStrap") == null, "saken och remmarna försvinner helt")
	var seen := {}; var slow := 0; var worst := 0.0; var under := 0; var out := 0; var covered := 0
	for u in Looks.ITEMS.under.size():
		for j in Looks.ITEMS.jacket.size():
			for i in [1, 4, 7, 11]:
				var before := BackItem._straps.size(); var t0 := Time.get_ticks_usec()
				var b := _wear(v, {"back": i, "under": u, "jacket": j}); var us := Time.get_ticks_usec() - t0
				if BackItem._straps.size() == before: continue
				slow = maxi(slow, us); seen[BackItem._straps.keys()[-1]] = true
				var a := b.strap.mesh.surface_get_arrays(0); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var on := b._outer()
				var tone: PackedColorArray = a[Mesh.ARRAY_COLOR]
				for k in range(4 * 4, 40 * 4):
					if tone[k].a < 0.5: continue # under huvan: får tryckas in, men aldrig sticka ut
					var from := p[k] + Vector3(-0.4, 0, 0); var top := b._hit(on, from, Vector3.RIGHT, 1)
					if Looks.ITEMS.jacket[j].get("mesh", "") == "robe" and top and String((top[2] as Node).name) == "jacket_robe": # kragen är smal och når runt till bröstet: mät rakt in mot kroppen i stället för rakt framåt
						var nn: Vector3 = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[k]; var c := b._hit(on, p[k] + nn * 0.001, -nn, 1)
						if c and absf((c[0] as Vector3).distance_to(p[k]) - 0.0135) < 0.0115: out += 1 # kragen 2 till 25 mm under remmen
						covered += 1; continue
					if top and p[k].x < 0.0 and (top[0] as Vector3).x > p[k].x + 0.002: out += 1
					covered += 1
				for k in range(6 * 4, 40 * 4, 4):
					if tone[k].a > 0.5: continue # biten på kroppen: avståndet till tyget rakt innanför
					var mid := (p[k] + p[k + 3]) * 0.5; var o := Vector3(0, mid.y, mid.z * 0.8); var d := (mid - o).normalized()
					var h := b._hit(on, o + d * 0.3, -d)
					if h:
						var gap := mid.distance_to(o) - (h[0] as Vector3).distance_to(o); worst = maxf(worst, gap)
						if gap < -0.012: under += 1
	check(seen.size() >= 12 and under == 0 and worst < 0.075, "remmarna ligger utanpå tyget på %d olika klädslar (som mest %.0f mm luft, %d punkter innanför)" % [seen.size(), worst * 1000.0, under])
	check(covered > 200 and out == 0, "remmarna går under huvan (%d punkter täckta, %d sticker ut)" % [covered, out])
	for i in [1, 4, 7, 11, 12, 13, 14]: # ligger an mot ryggen: närmaste punkt nuddar, och bara mjuk fåll och huva trycks in
		var air := 0.0; var sunk := 0.0; var what := ""
		for l: Dictionary in [{"under": 13, "jacket": 6}, {"under": 25, "jacket": 6}, {"under": 25, "jacket": 9}, {"under": 13, "jacket": 9}, {"under": 13, "jacket": _robe()}, {"under": 25, "jacket": _robe()}]:
			for n: String in ["idle", "ride", "crouch", "grab_method", "grab_indy", "eurocarve", "layback", "flip", "land"]:
				v.force_pose = n; var b := _wear(v, l.merged({"back": i})); await get_tree().process_frame; await get_tree().process_frame
				b._seat = b._rest_on(); b._dodge = b._room(); b._out = 0.0; b._side = 0.0; b._hop = 0.0; b._pose()
				var gap := _gap(b); sunk = minf(sunk, gap)
				if gap > air: air = gap; what = n
		check(air < 0.05 and sunk > -0.05, "%s ligger an mot ryggen på tröja, luva och jacka (mest luft %.0f mm i %s, mest intryckt %.0f mm)" % [Looks.ITEMS.back[i].mesh, air * 1000.0, what, -sunk * 1000.0])
	print("  längsta första påklädning %.0f ms" % (slow / 1000.0))
	v.queue_free()


## Avståndet mellan sakens baksida och den punkt på ryggen som är närmast
func _gap(b: BackItem) -> float:
	var sk := b.vis.skel; var inv := (sk.get_bone_global_pose(b.bone_idx) * b.item.transform).affine_inverse(); var e: Vector3 = b._k.box[1]; var c: Vector3 = b._k.box[0]; var least := 9.0
	for t: Array in b._touch:
		var p := Vector3.ZERO
		for k in [2, 4]: p += (sk.get_bone_global_pose(t[k]) * sk.get_bone_global_rest(t[k]).affine_inverse() * (t[1] as Vector3)) * (t[k + 1] as float)
		p = inv * p
		if absf(p.y - c.y) < e.y and absf(p.z) < e.z: least = minf(least, p.x)
	return least


## Ingen pose får ha kvar kroppen inne i saken när den vikit undan
func poses() -> void:
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/poses.json")).poses.keys()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var v := RiderVisual.new(); add_child(v)
	for i in [1, 4, 7, 11, 12, 13, 14]:
		var b := _wear(v, {"back": i, "under": 13, "jacket": 6}); var bad := []; var moved := 0; var deepest := 0.0; var tilt := 0.0
		for n: String in names:
			v.force_pose = n; await get_tree().process_frame; await get_tree().process_frame
			b._seat = b._rest_on(); b._dodge = b._room(); b._out = 0.0; b._side = 0.0; b._hop = 0.0; b._pose(); tilt = maxf(tilt, b._dodge.y)
			if b._dodge != Vector3.ZERO: moved += 1
			var deep := _deep(b); deepest = maxf(deepest, deep)
			if deep > (0.09 if "dracula" in n else 0.045): # i dracula lyfter armarna saken nertill, och stoppningen är mjuk
				bad.append("%s %.0f mm" % [n, deep * 1000.0])
		check(bad.is_empty(), "%s: fri från armar, huvud och ben i %d poser (viker undan i %d, lutar högst %.2f, djupast %.0f mm) %s" % [b.kind, names.size(), moved, tilt, deepest * 1000.0, ", ".join(bad.slice(0, 12))])
	v.queue_free()


## Hur djupt kroppens klot sitter i sakens låda där den hänger nu
func _deep(b: BackItem) -> float:
	var inv := (b.vis.skel.get_bone_global_pose(b.bone_idx) * b.item.transform).affine_inverse(); var c: Vector3 = b._k.box[0]; var e: Vector3 = b._k.box[1]; var most := 0.0
	for n: Array in b._near:
		var q: Vector3 = inv * (b.vis.skel.get_bone_global_pose(n[0]) * (n[1] as Vector3)) - c; var near := q.clamp(-e, e); var r: float = n[2]
		var inside := e - q.abs()
		most = maxf(most, r + minf(inside.x, minf(inside.y, inside.z)) if near == q else r - q.distance_to(near))
	return most


## Åkningen är densamma, rörelsen håller sig inom gränserna, flytt nollar och det kostar lite
func ride() -> void:
	var vis: RiderVisual = main.vis; var ends: Array[Vector3] = []
	for i in [0, 1, 7, 11, 12]:
		vis.apply_look(Looks.DEFAULT.merged({"back": i}, true)); await at(40, -4, 15.0)
		left(1); await secs(0.8); left(-1); await secs(0.8); left(0); await secs(1.0); ends.append(rider.global_position)
	var off := 0.0
	for e in ends: off = maxf(off, e.distance_to(ends[0]))
	check(off < 0.001, "samma åkning med och utan sak (%.4f m)" % off)
	for i in [1, 7, 11, 12]:
		vis.apply_look(Looks.DEFAULT.merged({"back": i}, true)); var b := vis.skel.get_node("BackItem") as BackItem
		await at(stora.s0 - 17.0, stora.x, 22.0); var most := 0.0; var least := 9.0; var sane := true
		for k in 500:
			if k == 150: left(0, 1)
			await get_tree().physics_frame; most = maxf(most, b._out); least = minf(least, b._out); sane = sane and b.item.transform.is_finite()
		neutral()
		check(sane and most - least > 0.004 and most <= (0.76 if i == 11 else 0.076), "%s gungar lagom genom hopp och volt (%.3f till %.3f)" % [b.kind, least, most])
		await at(60, 0, 0.0); await ticks(3); check(b._vel.length() < 4.0 and b._out < 0.35, "%s är lugn direkt efter en flytt" % b.kind)
		rider.do_bail("test"); await secs(1.5); check(b.item.transform.is_finite() and b._out <= 0.76, "%s följer med i vurpan" % b.kind)
		var t0 := Time.get_ticks_usec()
		for k in 300: b._process(1.0 / 144.0)
		var us := (Time.get_ticks_usec() - t0) / 300.0; check(us < 400.0, "%s kostar %.0f µs per bild" % [b.kind, us])
	vis.apply_look(Looks.DEFAULT.merged({"back": 7}, true)); var s := vis.skel.get_node("BackItem") as BackItem
	s.set_process(false)
	for k in 120: s._beat(1.0 / 60.0, 0.0)
	var still := s._level; var up := 0.0; var down := 1.0
	for k in 240: # en baskagge två gånger i sekunden
		s._beat(1.0 / 60.0, 0.16 if k % 30 < 4 else 0.03)
		if k > 120: up = maxf(up, s._level); down = minf(down, s._level)
	check(still < 0.01 and up > 0.5 and down < 0.15, "konerna står still i tystnad och slår med basen (%.2f till %.2f)" % [down, up])
	s.drive = 0.7; s._beat(1.0 / 60.0, 0.0)
	check(BackItem.on(vis) == s and s.kind == "speaker" and is_equal_approx(s._level, 0.7), "boomboxen kan styra konerna utifrån")
	vis.apply_look(Looks.DEFAULT)


## Tyget får aldrig synas igenom saken: strålar bakifrån, rakt och snett, måste träffa saken före plagget. Varje yta räknas på det djup
## där den ritas (lager i cloth.gdshader), så provet ser samma sak som kameran.
func cover() -> void:
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var v := RiderVisual.new(); v.force_pose = "ride"; add_child(v)
	var bad := {}; var rays := {}; var over := {}; var tight := {}; var why := {}
	for l: Dictionary in [{"under": 14, "jacket": 6}, {"under": 26, "jacket": 6}, {"under": 26, "jacket": 9}, {"under": 26, "jacket": 11}, {"under": 14, "jacket": 9}, {"under": 10, "jacket": 6}, {"under": 13, "jacket": _robe()}, {"under": 25, "jacket": _robe()}]:
		for n: String in ["ride", "crouch", "grab_method", "grab_indy", "flip", "eurocarve", "layback", "land"]:
			v.force_pose = n; _wear(v, l); await get_tree().process_frame; await get_tree().process_frame
			var cloth := _cloth(v)
			for i in [1, 4, 7, 11, 12, 13, 14]:
				var b := _wear(v, l.merged({"back": i})); b._seat = b._rest_on(); b._dodge = b._room(); b._out = 0.0; b._side = 0.0; b._hop = 0.0; b._pose()
				var r := _through(b, cloth)
				bad[b.kind] = bad.get(b.kind, 0) + r[0]; rays[b.kind] = rays.get(b.kind, 0) + r[1]; over[b.kind] = maxf(over.get(b.kind, 0.0), r[2]); tight[b.kind] = minf(tight.get(b.kind, 9.0), r[3])
				if r[0] > 0: why[b.kind] = why.get(b.kind, []) + ["%s/%d/%d %d %s" % [n, l.under, l.jacket, r[0], r[4]]]
	for k: String in bad:
		check(rays[k] > 5000 and bad[k] == 0, "%s täcker tyget (%d av %d strålar såg tyg, minst marginal %.0f mm, huvan ligger över %.0f %% av höjden) %s" % [k, bad[k], rays[k], tight[k] * 1000.0, over[k] * 100.0, ", ".join(why.get(k, []).slice(0, 14))])
	v.queue_free()


## Plaggen runt ryggen i sin pose: [[TriangleMesh, lager, huva per yta, namn]], i skelettets rum. Ärmarna är inte med, de får gå förbi.
func _cloth(v: RiderVisual) -> Array:
	var out := []
	for n: String in v.parts:
		var m: MeshInstance3D = v.parts[n]
		if not m.visible or m.skin == null or m.mesh.get_aabb().end.y < 0.9 or m.mesh.get_aabb().position.y > 1.5: continue
		var pose: Array[Transform3D] = []; var arm: Array[bool] = []
		for i in m.skin.get_bind_count():
			var b := m.skin.get_bind_bone(i) if m.skin.get_bind_name(i) == &"" else v.skel.find_bone(m.skin.get_bind_name(i))
			pose.append(v.skel.get_bone_global_pose(b) * m.skin.get_bind_pose(i)); var bn := v.skel.get_bone_name(b)
			arm.append(bn.begins_with("uarm") or bn.begins_with("farm") or bn.begins_with("hand") or bn.begins_with("twist"))
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s) as ShaderMaterial
			if mat == null or mat.shader.resource_path.get_file() != "cloth.gdshader": continue
			var a := m.mesh.surface_get_arrays(s); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]; var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var per := bo.size() / p.size(); var hood := BackItem._hood(p, idx) if n.begins_with("hoodie") else PackedByteArray(); var collar := m.mesh.surface_get_material(s).resource_name == "krage"; var gone: bool = mat.get_shader_parameter("under") == true and a[Mesh.ARRAY_COLOR] != null
			var forms := []
			for i in m.get_blend_shape_count():
				if m.get_blend_shape_value(i) > 0.001: forms.append([m.get_blend_shape_value(i), (m.mesh as ArrayMesh).surface_get_blend_shape_arrays(s)[i][Mesh.ARRAY_VERTEX]])
			var rel := (m.mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
			var at := {}; var face := PackedVector3Array(); var top := PackedByteArray()
			for f in range(0, idx.size(), 3):
				var ok := true
				for j in 3:
					var k := idx[f + j]; var q := p[k]
					if q.x > 0.02 or absf(q.z) > 0.27 or q.y < 0.60: ok = false; break
				if not ok: continue
				for j in 3:
					var k := idx[f + j]
					if at.has(k): continue
					var q := p[k]
					for w: Array in forms: q += ((w[1] as PackedVector3Array)[k] - (Vector3.ZERO if rel else p[k])) * (w[0] as float)
					var sum := Vector3.ZERO; var sleeve := 0.0
					for w in per:
						var g := we[k * per + w]
						if g > 0.0: sum += pose[bo[k * per + w]] * q * g; sleeve += g if arm[bo[k * per + w]] else 0.0
					at[k] = [sum, sleeve > 0.5 or (gone and (a[Mesh.ARRAY_COLOR] as PackedColorArray)[k].g > 0.3)]
				if at[idx[f]][1] or at[idx[f + 1]][1] or at[idx[f + 2]][1]: continue
				for j in 3: face.append(at[idx[f + j]][0])
				top.append(1 if collar else (hood[idx[f]] if hood else 0))
			if face.is_empty(): continue
			var t := TriangleMesh.new(); t.create_from_faces(face); var lag: Variant = mat.get_shader_parameter("lager")
			out.append([t, lag if lag != null else 0.0, top, n])
	return out


## [strålar där tyget syns, strålar som träffar saken, hur långt ner på saken huvan ligger, minsta marginal, exempel]
func _through(b: BackItem, cloth: Array) -> Array:
	var here := b.vis.skel.get_bone_global_pose(b.bone_idx) * b.item.transform; var box := b.item.mesh.get_aabb(); var t := b.item.mesh.generate_triangle_mesh()
	var bad := 0; var all := 0; var over := 0.0; var tight := 9.0; var say := ""
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(1, -0.45, 0), Vector3(1, 0, 0.6), Vector3(1, 0, -0.6)]:
		var dir := d.normalized(); var far := here.basis * dir
		for y in 26:
			for z in 14:
				var aim := Vector3(-0.03, box.position.y + box.size.y * (y + 0.5) / 26.0, box.position.z + box.size.z * (z + 0.5) / 14.0); var from := aim - dir * 0.6
				var h := t.intersect_ray(from, dir)
				if h.is_empty(): continue
				all += 1; var mine := from.distance_to(h.position) - b.lager((h.position as Vector3).y); var start := here * from
				for c: Array in cloth:
					var g := (c[0] as TriangleMesh).intersect_ray(start, far)
					if g.is_empty(): continue
					var gap := start.distance_to(g.position) - (c[1] as float) - mine
					if (c[2] as PackedByteArray)[g.face_index] == 1 and b._part() == 0: # luvan ska ligga över väskans överkant
						if gap < 0.0: over = maxf(over, (box.end.y - aim.y) / box.size.y)
						continue
					tight = minf(tight, gap)
					if gap < 0.0: bad += 1; say = "%s y %.2f z %.2f %.0f mm" % [c[3], aim.y, aim.z, gap * 1000.0]; break
	return [bad, all, over, tight, say]
