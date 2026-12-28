extends TestHarness
## Badrocken och björnfittan: rätt delar syns, allt återställs vid byte, benen håller sig under skörtet, andra åkare rörs inte.

const JACKETS := 15 ## så många jackor och mössor fanns före badrocken. Sparade val är index, så nya måste ligga sist
const HATS := 21


func run() -> void:
	Game.data.goofy = true
	var robe := range(Looks.ITEMS.jacket.size()).filter(func(i: int) -> bool: return Looks.ITEMS.jacket[i].get("mesh", "") == "robe")
	var hat := range(Looks.ITEMS.hat.size()).filter(func(i: int) -> bool: return Looks.ITEMS.hat[i].mesh == "ushanka")
	check(robe.size() == 4 and robe[0] >= JACKETS and hat.size() == 3 and hat[0] >= HATS, "4 badrockar och 3 björnfittor, sist i listorna %s %s" % [robe, hat])
	for i: int in robe:
		var gone := Looks.files(Looks.DEFAULT.merged({"jacket": i}, true)).filter(func(f: String) -> bool: return not ResourceLoader.exists(f)); check(gone.is_empty(), "trycken finns %s" % [gone])
	# före: ingen har läst in modellen
	check(not main.vis.parts.has("jacket_robe") and not ResourceLoader.has_cached(WearExtra.MODEL), "robe.glb läses inte in i onödan")
	# åtta andra åkare i backen: deras delar och material ska vara exakt desamma när spelaren byter till rock och mössa
	await at(-10.0, 0.0); main.rivals.start(8, true); await secs(0.3)
	var before := []
	for r: Rival in main.rivals.list: before.append(state(r.vis))
	main.vis.apply_look(Looks.DEFAULT.merged({"jacket": robe[1], "under": 19, "hat": hat[0], "hatfit": 1}, true)); await secs(0.3)
	var same := before.size() == 8
	for i in before.size(): var v: RiderVisual = main.rivals.list[i].vis; same = same and v.robe == null and not v._b.has("kjol_0_0") and not v.parts.has("jacket_robe") and str(state(v)) == str(before[i])
	check(same, "de %d andra åkarna är orörda" % before.size())
	main.rivals.stop(); await secs(0.1)
	# byte fram och tillbaka ska ge exakt samma material och delar som från början
	for u: int in [14, 19]:
		var base := Looks.DEFAULT.merged({"jacket": 8, "under": u, "hat": 1, "hair": 10, "goggles": 2, "gloves": 1}, true)
		main.vis.apply_look(base); var a := state()
		for f in 2: main.vis.apply_look(base.merged({"jacket": robe[0], "hat": hat[f], "hatfit": f}, true)); await secs(0.05)
		var p: Dictionary = main.vis.parts
		check(p.jacket_robe.visible and p.ushanka_down.visible and p.gog_up_n.visible and not p.ushanka.visible and not p.jacket_m.visible, "rock, nedfällda lappar och glasögon uppe syns")
		check(p.tee_robe.visible == (u == 14) and p.hoodie_robe.visible == (u == 19), "rätt tröja i halsöppningen")
		check(p.keys().filter(func(n: String) -> bool: return n.begins_with("hair_") and p[n].visible).is_empty(), "inget hår sticker fram när lapparna är nere")
		main.vis.apply_look(base); var b := state(); var bad := []
		for k: String in a: if str(a[k]) != str(b.get(k)): bad.append("%s: %s -> %s" % [k, a[k], b.get(k)])
		check(bad.is_empty(), "allt återställt efter byte %s" % [bad.slice(0, 8)])
	# åkning: skörtet når aldrig in i benen, far aldrig iväg och är aldrig ryckigt
	for g: bool in [true, false]:
		Game.data.goofy = g
		main.vis.apply_look(Looks.DEFAULT.merged({"jacket": robe[3], "under": 19, "hat": hat[0]}, true))
		var c: RobeCloth = main.vis.robe
		await at(60, -6, 17.0); await secs(0.4); await ride("carve", c, 1.6, func(t: float) -> void: left(1.0 if fmod(t, 1.0) < 0.5 else -1.0))
		left(0); await at(60, -6, 17.0); await secs(0.2); button(JOY_BUTTON_RIGHT_SHOULDER, true); await ride("eurocarve", c, 1.0, func(_t: float) -> void: left(1.0)); button(JOY_BUTTON_RIGHT_SHOULDER, false); left(0)
		await at(stora.s0 - 14.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR, 6.0); right(1, 0); await ride("grab", c, 0.9, func(_t: float) -> void: pass); right(0, 0)
		await at(330, 3, 17.0); rider.do_bail("Test"); await ride("bail", c, 1.6, func(_t: float) -> void: pass, false)
	# vad kostar det?
	var c: RobeCloth = main.vis.robe; var t0 := Time.get_ticks_usec()
	for i in 500: c._solve(0.016, Quaternion.IDENTITY, false); c._put()
	var us := (Time.get_ticks_usec() - t0) / 500.0
	print("  skörtet kostar %.0f mikrosekunder per bild" % us)
	check(us < 900.0, "skörtet är billigt")


func state(v: RiderVisual = null) -> Dictionary:
	var d := {}
	if v == null: v = main.vis
	for n: String in v.mats:
		if n in ["robe", "skort", "skarp", "krage", "huva_in", "pals", "hatt", "marke", "under_in"]: continue
		var m: ShaderMaterial = v.mats[n]
		for u: Dictionary in m.shader.get_shader_uniform_list(): if u.name != "wind": d[n + "." + u.name] = m.get_shader_parameter(u.name)
	for n: String in v.parts:
		if n in ["jacket_robe", "tee_robe", "hoodie_robe", "ushanka", "ushanka_down", "gog_up_b", "gog_up_n"]:
			if v.parts[n].visible: d["syns." + n] = true
			continue
		var p: MeshInstance3D = v.parts[n]; d["syns." + n] = p.visible
		if p.visible and not n.begins_with("tee") and not n.begins_with("hoodie") and not n.begins_with("jacket"):
			for i in p.get_blend_shape_count(): if String((p.mesh as ArrayMesh).get_blend_shape_name(i)) in ["huva", "hat"]: d["form.%s.%d" % [n, i]] = p.get_blend_shape_value(i)
	return d


func ride(n: String, c: RobeCloth, time: float, f: Callable, still := true) -> void:
	var worst := 0.0; var far := 0.0; var jump := 0.0; var last: Array[PackedVector3Array] = []; var t := 0.0; var v: RiderVisual = main.vis
	while t < time:
		f.call(t); await get_tree().process_frame; t += get_process_delta_time()
		var hip := v._global(v._b["hips"]).origin
		for j in 2:
			for i in RobeCloth.ENDS:
				var p := c._p[j][i]; var s: String = RiderVisual.SIDES[RobeCloth._side(i)]
				worst = maxf(worst, RobeCloth._out(p, v._global(v._b["thigh_" + s]).origin, v._global(v._b["shin_" + s]).origin, Vector2(0.10, 0.10), 0.0).length())
				far = maxf(far, p.distance_to(hip))
				if not last.is_empty(): jump = maxf(jump, (last[j][i] - p).length())
		last = [c._p[0].duplicate(), c._p[1].duplicate()]
	print("  %-10s i benet %.0f mm, längst bort %.2f m, största steg %.0f mm" % [n, worst * 1000.0, far, jump * 1000.0])
	check(worst < 0.03 and far < 0.85 and (jump < 0.09 or not still), "%s: skörtet sitter där det ska" % n)
