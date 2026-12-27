extends TestHarness
## Sakerna på ryggen: hänger rätt, går fria från kroppen i alla poser, remmarna ligger på alla plagg och åkningen är oförändrad.

func run() -> void:
	if runs("plagg"): await clothes()
	if runs("poser"): await poses()
	if runs("fart"): await ride()


func _wear(v: RiderVisual, o: Dictionary) -> BackItem:
	v.apply_look(Looks.DEFAULT.merged(o, true)); return v.skel.get_node_or_null("BackItem") as BackItem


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
					if tone[k].b < 0.5: continue # under huvan: får tryckas in, men aldrig sticka ut
					var from := p[k] + Vector3(-0.4, 0, 0); var top := b._hit(on, from, Vector3.RIGHT, 1)
					if top and p[k].x < 0.0 and (top[0] as Vector3).x > p[k].x + 0.002: out += 1
					covered += 1
				for k in range(6 * 4, 40 * 4, 4):
					if tone[k].b > 0.5: continue # biten på kroppen: avståndet till tyget rakt innanför
					var mid := (p[k] + p[k + 3]) * 0.5; var o := Vector3(0, mid.y, mid.z * 0.8); var d := (mid - o).normalized()
					var h := b._hit(on, o + d * 0.3, -d)
					if h:
						var gap := mid.distance_to(o) - (h[0] as Vector3).distance_to(o); worst = maxf(worst, gap)
						if gap < -0.012: under += 1
	check(seen.size() >= 12 and under == 0 and worst < 0.075, "remmarna ligger utanpå tyget på %d olika klädslar (som mest %.0f mm luft, %d punkter innanför)" % [seen.size(), worst * 1000.0, under])
	check(covered > 200 and out == 0, "remmarna går under huvan (%d punkter täckta, %d sticker ut)" % [covered, out])
	for i in [1, 4, 7, 11, 12, 13, 14]: # ligger an mot ryggen: närmaste punkt nuddar, och bara mjuk fåll och huva trycks in
		var air := 0.0; var sunk := 0.0; var what := ""
		for l: Dictionary in [{"under": 13, "jacket": 6}, {"under": 25, "jacket": 6}, {"under": 25, "jacket": 9}, {"under": 13, "jacket": 9}]:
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
		await at(385, -8, 22.0); var most := 0.0; var least := 9.0; var sane := true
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
