extends TestHarness
## Spliffen: sitter i mungipan på alla ansikten, röken hänger ihop i fart, börjar om efter en flytt och kostar lite.

func run() -> void:
	var vis: RiderVisual = main.vis; var look: Dictionary = Game.data.look
	var on := Looks.ITEMS.buff.find_custom(func(d: Dictionary) -> bool: return d.mesh == "spliff")
	var good := true
	for f in Looks.ITEMS.face.size():
		vis.apply_look(look.merged({"buff": on, "face": f}, true))
		await ticks(2)
		var head := vis.skel.get_bone_global_rest(vis.skel.find_bone("head"))
		var st := vis._spliff.get_child(0) as Node3D
		var a: Vector3 = head * st.position; var d: Vector3 = head.basis * st.basis.y # inre änden och riktningen
		var lip := vis.skel.get_bone_global_rest(vis.skel.find_bone("head")) * (Spliff._at[f] as Vector3)
		var off := (lip - a - d * (lip - a).dot(d)).length()
		good = good and vis._spliff.visible and lip.x > 0.106 and lip.x < 0.118 and absf(lip.y - 1.582) < 0.001 and off < 0.001 and (lip - a).dot(d) > 0.02
	check(good, "går in mitt mellan läpparna på alla %d ansikten" % Looks.ITEMS.face.size())
	await at(60, 0, 25.0)
	var s := vis._spliff; s._beat = -1.0; s._wait = 0.2
	var blow := 0; var clear := 0; var leak := 0; var t := 0.0; var n := s._count; var gaps: Array[float] = []; var last := -1.0
	while t < 20.0: # bara rök när hen andas ut, och helt rökfritt däremellan
		await get_tree().physics_frame; t += 1.0 / 120.0
		var out := s._beat > Spliff.DRAG + Spliff.HOLD
		if out:
			if last >= 0.0 and t - last > 0.5: gaps.append(t - last)
			blow += 1; last = t
		elif s._count > n + 3: leak += 1 # några bollar kan höra till bilden innan
		n = s._count
		var live := false
		for i in Spliff.N: live = live or s._t - s._born[i] < s._life[i]
		if not live: clear += 1
		if t > 6.0 and rider.velocity.length() < 1.0: await at(60, 0, 25.0)
	check(leak == 0 and blow > 200 and clear > 900, "ryker bara vid utandning (%.1f s ute, %.1f s helt rökfritt av 20)" % [blow / 120.0, clear / 120.0])
	check(gaps.size() >= 2 and gaps.min() > 3.0 and gaps.max() - gaps.min() > 0.05, "olika långt mellan andetagen %s" % str(gaps.map(func(g: float) -> String: return "%.1f s" % g)))
	await at(60, 0, 25.0); await secs(0.3); s._deep = 1.0; s._blow = 1.2; s._beat = Spliff.DRAG + Spliff.HOLD; await secs(0.8)
	var worst := 0.0; var live := 0; var own := 0.0
	for k in range(1, 60): # bakåt från den senaste
		var i := posmod(s._next - k, Spliff.N); var j := posmod(i - 1, Spliff.N)
		if s._t - s._born[j] < s._life[j]:
			live += 1; worst = maxf(worst, s._p[i].distance_to(s._p[j]))
	own = s._p[posmod(s._next - 1, Spliff.N)].distance_to(s._lips.global_position)
	check(live > 40 and worst < 0.25 and own < 0.6, "molnet hänger ihop i 25 m/s (%d bollar, största glapp %.2f m, %.2f m från munnen)" % [live, worst, own])
	await at(300, 0, 5.0); await secs(0.15)
	var far := 0
	for i in Spliff.N:
		if s._t - s._born[i] < s._life[i] and s._p[i].distance_to(rider.global_position) > 20.0: far += 1
	check(far == 0, "ingen rök kvar på gamla stället efter en flytt (%d)" % far)
	var t0 := Time.get_ticks_usec()
	for i in 200: s._process(1.0 / 144.0)
	var us := (Time.get_ticks_usec() - t0) / 200.0
	check(us < 700.0, "kostar %.0f µs per bild" % us)
	vis.apply_look(look.merged({"buff": 0}, true)); await ticks(2)
	check(not s.visible, "av igen")
	for k in MouthBit.KINDS: # tandpetare, klubba och snus sitter i samma mun och byts rent
		vis.apply_look(look.merged({"buff": Looks.ITEMS.buff.find_custom(func(d: Dictionary) -> bool: return d.mesh == k)}, true)); await ticks(4)
		var b := vis._bit
		check(b.visible and not s.visible and b.kind == k and b._in.position.distance_to(Spliff._at[Looks.index("face", look)]) < 0.0001 and (b._in.get_child_count() > 0 or k == "snus"), "%s sitter i munnen" % k)
		var lip := vis.parts.face.find_blend_shape_by_name("mun_snus") as int
		if k == "snus": check(lip >= 0 and vis.parts.face.get_blend_shape_value(lip) == 1.0, "överläppen putar ut över snusen")
		else: check(lip < 0 or vis.parts.face.get_blend_shape_value(lip) == 0.0, "ingen prilla under läppen")
	vis.apply_look(look.merged({"buff": 0}, true)); await ticks(2)
	check(not vis._bit.visible, "allt av igen")
