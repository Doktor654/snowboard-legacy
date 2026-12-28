extends TestHarness
## Bandet, filmaren och spöket. replay:tape, replay:film, replay:ghost, replay:cam (backen), replay:s_cam (gatan), replay:b_cam (berget).
## Spökfiler skrivs i en egen mapp, aldrig bland spelarens.

var DIR := "user://test_ghost/"

func before() -> void:
	main.course_id = "street" if part.begins_with("s_") else ("berget" if part.begins_with("b_") else "hill")
	if part == "robe": Game.data.look = Looks.DEFAULT.merged({"jacket": _robe()}, true) # på redan när spelet startar
	if part == "rygg": Game.data.look = Looks.DEFAULT.merged({"jacket": _robe(), "back": 1}, true)
	DIR = "user://test_ghost_%s/" % part.validate_filename() # sviterna körs samtidigt
	DirAccess.make_dir_recursive_absolute(DIR)
	Ghost.folder = DIR
	for f in DirAccess.get_files_at(DIR): DirAccess.remove_absolute(DIR + f)


func run() -> void:
	if runs("tape"): await _tape()
	if runs("film"): await _film()
	if runs("ghost"): await _ghost()
	if runs("robe"): await _bathrobe()
	if runs("rygg"): await _back()
	match part:
		"cam": await _cams([[376, -9, 21.0, -416.0], [566, 0, 13.0, -9999.0], [120, -9, 14.0, -9999.0]])
		"s_cam": await _cams([[358, -2.5, 17.0, -385.5], [400, 6, 13.0, -9999.0], [165, 6, 11.0, -9999.0]])
		"b_cam": await _cams([[1180, -4, 24.0, -1214.0], [735, -1, 15.0, -9999.0], [1000, -20, 16.0, -9999.0], [240, -6, 18.0, -9999.0], [1080, 14, 15.0, -9999.0]])
	Ghost.folder = ""


func _hop(s: float, x: float, v: float, lip: float, spin := 1.0) -> void:
	await at(s, x, v)
	await until(func() -> bool: return rider.global_position.z < lip + 9.0, 6); button(JOY_BUTTON_A, true)
	await until(func() -> bool: return rider.global_position.z < lip or rider.state == RiderBody.State.AIR, 6); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2); left(spin); right(1)
	await secs(1.2); left(0); await secs(0.35); right(0)
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4)


# ---------------------------------------------------------------- bandet

func _tape() -> void:
	var rec: RideRecorder = main.recorder; var ring := rec.ring; var size := ring.bytes()
	print("  ringen: %d bilder, %d ben, %.2f MB" % [ring.limit, ring.bones, size / 1048576.0])
	check(size < 3 * 1048576, "ringen tar under 3 MB")
	await _hop(stora.s0 - 28.0, stora.x, 21.0, 5.0 - stora.lip); await secs(16.0)
	check(ring.bytes() == size and ring.count == ring.limit, "minnet växer inte, ringen är full (%d)" % ring.count)
	check(ring.last() - ring.first() > 15.0, "ringen räcker %.1f s" % (ring.last() - ring.first()))
	var ok := true
	for i in range(1, ring.count): ok = ok and ring.t(i) > ring.t(i - 1)
	check(ok, "tiderna går framåt över ringens skarv")
	# det som läses är det som ritades
	await get_tree().process_frame
	var f := RideTape.Frame.new(); ring.read(ring.last(), f); ring.read_bones(f)
	var vis: RiderVisual = main.vis; var off := 0.0
	for i in ring.bones: off = maxf(off, f.rot[i].angle_to(vis._rot[i].normalized()))
	check(f.pos.distance_to(vis.global_position) < 0.35 and off < 0.2, "sista bilden är åkaren (%.3f m, %.3f rad)" % [f.pos.distance_to(vis.global_position), off])
	# klipp är likadant varje gång och ändras inte
	var c := ring.clip(ring.last() - 5.0, ring.last() - 1.0); var a := RideTape.Frame.new(); var b := RideTape.Frame.new()
	c.read(c.first() + 2.013, a); c.read_bones(a)
	await secs(1.0)
	c.read(c.last(), b); c.read(c.first() + 2.013, b); c.read_bones(b)
	check(a.pos == b.pos and a.q == b.q and a.rot == b.rot, "samma band ger exakt samma bild")
	# en bild för sig, som byte
	var o := RideTape.new(); var bad := 0.0; var far := 0.0; var bytes := 0
	for i in c.count:
		var p := c.pack(i); bytes = p.size()
		if not o.push(p): bad = 99.0
	for i in c.count:
		far = maxf(far, o.pos(i).distance_to(c.pos(i)))
		for n in c.bones: bad = maxf(bad, _q(c.rot[i * c.bones + n]).angle_to(_q(o.rot[i * c.bones + n])))
	check(o.count == c.count and far < 0.0001 and bad < 0.006, "bild till byte och tillbaka: %d byte, %.4f rad fel" % [bytes, bad])
	var one := c.pack(0)
	check(not o.push(one), "en äldre bild läggs inte till"); one[0] = 99
	check(not RideTape.new().push(one) and not RideTape.new().push(one.slice(0, 40)) and not RideTape.new().push(PackedByteArray()), "fel version och avhuggen bild tas inte emot")
	# kostnad
	var t0 := Time.get_ticks_usec()
	for i in 2000: rec._make(); c.add(c.last() + 0.01, rec._row, vis._rot)
	var us := (Time.get_ticks_usec() - t0) / 2000.0
	check(us < 120.0, "att spela in kostar %.1f mikrosekunder per bild" % us)


func _q(v: Vector4) -> Quaternion:
	return Quaternion(v.x, v.y, v.z, v.w).normalized()


# ---------------------------------------------------------------- filmen

func _tap(b: JoyButton) -> void:
	button(b, true); await get_tree().process_frame; await get_tree().process_frame
	button(b, false); await get_tree().process_frame


func _state() -> Array:
	return [rider.global_position, rider.velocity, rider.cur_q, rider.state, rider.heading, main.session.time, main.session.tracker.total, main.session.tracker.combo_points, main.recorder.now]


func _row() -> PaintRow:
	for c in main.menu._list.get_children():
		if c is PaintRow and c.id == "film": return c
	return null


func _film() -> void:
	var film: Film = main.film
	await at(80, 0, 8.0); main.menu.open_pause()
	check(_row() == null, "utan trick finns ingen rad i pausen"); main.menu.close()
	await _hop(stora.s0 - 28.0, stora.x, 21.0, 5.0 - stora.lip); await until(func() -> bool: return not film.clip.is_empty(), 2.5)
	check(film.clip.get("points", 0) >= Film.BIG_AIR, "stort trick hamnar på band (%s %d)" % [film.clip.get("name", "-"), film.clip.get("points", 0)])
	await _tap(JOY_BUTTON_DPAD_LEFT)
	check(not film.on and not get_tree().paused, "filmen startar aldrig av sig själv")
	var bones: Array = main.vis._rot.duplicate(); var cam := get_viewport().get_camera_3d()
	# spelet fryses på en känd fysikbild
	var was := _state(); film.start()
	check(film.on and get_tree().paused, "filmen startar")
	for i in 40: await get_tree().process_frame
	check(film.on and film.cam.current and not main.hud.visible, "filmen rullar")
	check(_state() == was, "åkaren står kvar på pricken under filmen")
	await _tap(JOY_BUTTON_B)
	check(not film.on and not get_tree().paused, "B hoppar över direkt")
	check(get_viewport().get_camera_3d() == cam and main.hud.visible and main.rivals.visible, "kameran, HUD och de andra är tillbaka")
	check(rider.state != RiderBody.State.BAIL, "B i filmen blir inget i åket")
	check(main.fx.rider == rider if "fx" in main else true, "snön hör till åkaren igen"); check(main.comic.rider == rider, "tuschen hör till åkaren igen")
	check(bones.size() == main.vis._rot.size() and main.vis.visible, "kroppen är tillbaka")
	# samma åk med och utan film ska sluta på samma plats
	var ends: Array = []
	for ride in 3: # första åket är inkörning: det börjar i det som blev kvar av förra provet och jämförs inte
		var watch := ride == 2
		if ride == 1: ends.clear()
		await _hop(stora.s0 - 28.0, stora.x, 21.0, 5.0 - stora.lip); await secs(1.5)
		if watch:
			film.start()
			for i in 90: await get_tree().process_frame
			film.stop()
		await ticks(118)
		for i in 5: ends.append(rider.global_position); await ticks(1)
	var off := INF # pausen kan kosta eller ge en enda fysikbild i räkningen
	for i in 5: off = minf(off, (ends[2] as Vector3).distance_to(ends[5 + i]))
	check(off < 0.01, "åket slutar likadant med och utan film (%.4f m)" % off)
	# hela vägen till slutet av sig själv
	film.start(); var n := 0; var long := film.plan.length()
	while film.on and n < 3000: n += 1; await get_tree().process_frame
	check(not film.on and long > 3.0 and long < 16.0, "filmen tar slut själv efter %.1f s" % long)
	# lås
	main.session.contest = main.contest if main.contest else Contest.new(); film.start()
	check(not film.on, "ingen film i en tävling"); main.session.contest = null
	main.session.done = true; film.start(); check(not film.on, "ingen film i mål"); main.session.done = false
	get_tree().paused = true; film.start(); check(not film.on, "ingen film i pausmenyn"); get_tree().paused = false
	await _tap(JOY_BUTTON_START); await secs(0.3)
	check(main.menu._open and _row() != null, "pausen har raden Roll the tape")
	check(main.menu._list.get_children().map(func(r: PaintRow) -> String: return r.id) == ["ride", "top", "film", "marker", "locker", "settings", "main", "quit"], "direkt under Back to the top")
	_row().grab_focus(); var spot := rider.global_position; await _tap(JOY_BUTTON_A)
	check(film.on and not main.menu._open, "raden spelar upp filmen")
	for i in 30: await get_tree().process_frame
	await _tap(JOY_BUTTON_START)
	check(not film.on and not get_tree().paused and not main.menu._open, "Start hoppar över utan att öppna menyn")
	check(rider.global_position.distance_to(spot) < 3.0, "åket fortsätter där det var")
	# små trick räknas inte, och en krasch ger ingen film
	film.clip = {}; await at(80, 0, 12.0); button(JOY_BUTTON_A, true); await secs(0.4); button(JOY_BUTTON_A, false); await secs(3.0)
	check(film.clip.is_empty(), "ett litet hopp filmas inte")


# ---------------------------------------------------------------- kameran

## Kamerans hela väg, bild för bild: aldrig i snö, träd, väggar, räcken eller åkaren
func _cams(places: Array) -> void:
	var film: Film = main.film; var trees := FilmPlan.read_trees(get_tree())
	if part != "s_cam": check(trees.size() > 10, "träden är lästa (%d rutor)" % trees.size())
	for sw: bool in [false, true]:
		Game.data.goofy = sw
		for p: Array in places:
			await at(p[0], main.field.center(p[0]) + p[1] if part.begins_with("b_cam") and p[0] < 1100 else p[1], p[2], sw)
			var up: float = main.recorder.now + 1.5
			if p[3] > -9000.0:
				await until(func() -> bool: return rider.global_position.z < p[3] + 9.0, 6); button(JOY_BUTTON_A, true)
				await until(func() -> bool: return rider.global_position.z < p[3] or rider.state == RiderBody.State.AIR, 6); button(JOY_BUTTON_A, false)
				up = main.recorder.now
				await until(func() -> bool: return rider.state == RiderBody.State.AIR, 1); await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4)
			else: await secs(3.5)
			var down: float = main.recorder.now; await secs(1.1)
			var tape: RideTape = main.recorder.ring.clip(maxf(up - 1.6, main.recorder.ring.last_cut(up)), main.recorder.now)
			var t0 := Time.get_ticks_usec()
			var plan := FilmPlan.new(tape, main.course, rider.get_world_3d().direct_space_state, trees); plan.cut(up, down)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			var low := INF; var hit := 0; var near := INF; var hid := 0; var n := 0; var jump := 0.0
			for s in plan.shots:
				var t := s.a; var last := Vector3.INF
				while t < s.b:
					var e: Vector3 = plan.view(s, t).xf.origin; n += 1
					low = minf(low, e.y - main.field.height(e.x, e.z))
					if not plan.room(e, 0.12): hit += 1
					near = minf(near, e.distance_to(plan.body(t)))
					if not plan.sees(e, plan.body(t)): hid += 1
					if last != Vector3.INF: jump = maxf(jump, (e - last).length() - 0.0)
					last = e; t += 1.0 / 60.0
			var full := 1.0
			for q in plan.shots: full = minf(full, q.full)
			if p[3] > -9000.0: check(full > 0.5, "s=%d: inte bara himmel bakom hoppet (%.2f)" % [p[0], full])
			print("  s=%d goofy %s: %s, planerat på %.0f ms, snö %.2f m, kropp %.2f m, skymd %d/%d, steg %.2f m" % [p[0], sw, plan.shots.map(func(s: FilmPlan.Shot) -> String: return "%s %.2f" % [s.kind, s.full]), ms, low, near, hid, n, jump])
			check(low > 0.1 and hit == 0, "s=%d: kameran är aldrig inne i något (%d)" % [p[0], hit])
			check(near > 0.55, "s=%d: kameran är aldrig i åkaren (%.2f m)" % [p[0], near])
			check(hid < n * 0.15, "s=%d: åkaren syns" % p[0]); check(jump < 1.2, "s=%d: kameran hoppar inte" % p[0])
	Game.data.goofy = false


# ---------------------------------------------------------------- spöket

func _go(secs_: float, v: float) -> void:
	main.session.restart_top(); await secs(0.3)
	rider.waiting = false; rider.velocity = Vector3.FORWARD * v
	await secs(secs_)


static func _robe() -> int:
	return Looks.ITEMS.jacket.find_custom(func(d: Dictionary) -> bool: return d.get("mesh", "") == "robe")


## Badrocken lägger till egna ben: band från före och efter ombytet ska passa ihop, och rocken svänga i film och på spöket
func _bathrobe() -> void:
	var g: Ghost = main.ghost; var file := Ghost.path("hill"); var v: RiderVisual = main.vis
	check(v.robe != null and v.skel.get_bone_count() > v._rot.size(), "rocken är på från start")
	check(g.run.bones == v._rot.size() and main.recorder.ring.bones == v._rot.size(), "bandet har bara åkarens egna ben (%d)" % g.run.bones)
	await _go(5.0, 5.0); g._finished(_res(3000, true)); g._wait()
	check(not RideTape.open(file, g.run.bones, g._names).is_empty(), "spöket i rock sparas")
	for plagg: int in [_robe(), 3]: # spöket i rock mot sig själv, sedan utan
		g.look = Looks.DEFAULT.merged({"jacket": plagg}, true); g._dress(); await _go(5.0, 1.5)
		check(g.vis.visible and g.vis.parts.has("jacket_robe") == (plagg != 3), "spöket åker %s" % ("i rock" if plagg != 3 else "i jacka"))
	Game.data.look = Looks.DEFAULT.duplicate(); v.apply_look(Game.data.look)
	check(not RideTape.open(file, g.run.bones, g._names).is_empty(), "samma spöke går att läsa efter ombyte")
	Game.data.look = Looks.DEFAULT.merged({"jacket": _robe()}, true); v.apply_look(Game.data.look)
	await _hop(stora.s0 - 28.0, stora.x, 21.0, 5.0 - stora.lip); await secs(1.5); var f: Film = main.film; check(f.has_tape(), "det finns film"); f.start(); await secs(1.0)
	var a := v.skel.get_bone_pose_rotation(v._b["kjol_0_0"]); await secs(1.0)
	check(f.on and not a.is_equal_approx(v.skel.get_bone_pose_rotation(v._b["kjol_0_0"])), "skörten rör sig i filmen"); f.stop(); await secs(0.3)
	Game.data.look = Looks.DEFAULT.duplicate()


## Saken på ryggen, ovanpå badrocken och på redan när spelet startar: i bandet, på spöket och i filmen
func _back() -> void:
	var g: Ghost = main.ghost; var v: RiderVisual = main.vis; var b := BackItem.on(v)
	check(b != null and b.item.mesh != null and b.strap.mesh != null and v.robe != null, "väskan är på från start, ovanpå rocken")
	check(g.run.bones == v._rot.size() and main.recorder.ring.bones == v._rot.size(), "bandet har bara åkarens egna ben (%d)" % g.run.bones)
	await _go(5.0, 5.0); g._finished(_res(3000, true)); g._wait()
	check(not RideTape.open(Ghost.path("hill"), g.run.bones, g._names).is_empty(), "spöket sparas")
	for i: int in [1, 7, 11, 12, 13, 14, 0]: # varje sak på spöket, och sist ingen alls
		g.look = Looks.DEFAULT.merged({"jacket": _robe() if i % 2 else 9, "under": 25, "back": i}, true); g._dress(); await _go(3.0, 1.5)
		var p := BackItem.on(g.vis)
		if i == 0: check(g.vis.visible and p == null, "spöket utan sak"); continue
		var ink := (p.item.material_override as ShaderMaterial).next_pass as ShaderMaterial if p else null
		check(g.vis.visible and p != null and ink != null and absf((ink.get_shader_parameter("fade") as float) - g.vis.fade) < 0.01, "spöket bär %s i spökets färg" % Looks.ITEMS.back[i].mesh)
		check(p.global_position.distance_to(g.vis.skel.global_transform * g.vis.skel.get_bone_global_pose(g.vis._b["chest"]).origin) < 0.6, "och den sitter på ryggen")
	await _hop(stora.s0 - 28.0, stora.x, 21.0, 5.0 - stora.lip); await secs(1.5); var f: Film = main.film; check(f.has_tape(), "det finns film"); f.start(); await secs(0.7)
	var seen := {}; var far := 0.0
	for k in 30:
		await secs(0.05); seen[b.item.transform.origin.snapped(Vector3.ONE * 0.0002)] = true
		far = maxf(far, b.global_position.distance_to(v.skel.global_transform * v.skel.get_bone_global_pose(v._b["chest"]).origin))
	check(f.on and b.item.visible and far < 0.6, "väskan är med i filmen (%.2f m från bröstet)" % far)
	check(seen.size() > 3, "och gungar med (%d lägen)" % seen.size()); f.stop(); await secs(0.3)
	Game.data.look = Looks.DEFAULT.duplicate()


func _ghost() -> void:
	var g: Ghost = main.ghost; var s: Session = main.session; var file := Ghost.path("hill")
	check(file.begins_with(DIR), "testet har en egen mapp"); check(g.tape == null and g.vis == null, "inget spöke utan fil")
	await _go(6.0, 5.0)
	check(g.run.count > 70 and g.run.count < 110, "åket från toppen spelas in glest (%d bilder på %.1f s)" % [g.run.count, s.time])
	g._finished(_res(3000, true)); g._wait()
	check(FileAccess.file_exists(file) and not FileAccess.file_exists(file + ".tmp"), "bästa åket sparas")
	var size := FileAccess.get_file_as_bytes(file).size(); var per := size / g.tape.count
	print("  fil: %d byte, %d per bild, ett åk på 90 s blir %.0f kB" % [size, per, per * 1350 / 1024.0]); check(per * 1350 < 1_500_000, "filen är liten")
	# laddas igen, likadant
	var d := RideTape.open(file, g.run.bones, g._names); check(not d.is_empty() and d.extra.score == 3000, "filen går att läsa")
	var bad := 0.0; var t: RideTape = d.tape
	for i in t.count:
		bad = maxf(bad, t.pos(i).distance_to(g.tape.pos(i)))
		for n in t.bones: bad = maxf(bad, _q(t.rot[i * t.bones + n]).angle_to(_q(g.tape.rot[i * t.bones + n])))
	check(t.count == g.tape.count and bad < 0.01, "och är samma åk (fel %.4f)" % bad)
	# åka mot det
	await _go(4.0, 5.0)
	check(g.vis != null and g._tag.visible, "spöket är med"); check(absf(g.gap) < 0.4, "samma åk = jämsides (%.2f s)" % g.gap)
	check(g.vis.find_children("*", "CollisionObject3D", true, false).filter(func(n: CollisionObject3D) -> bool: return n.collision_layer != 0 and n.process_mode != PROCESS_MODE_DISABLED and not n is PhysicalBone3D).is_empty(), "spöket krockar inte")
	check(g.vis.fade < 0.3, "det syns inte när det ligger i åkaren (%.2f)" % g.vis.fade)
	rider.global_position.x += 0.0; await _go(4.0, 12.0)
	check(g.gap > 0.2, "snabbare = före (%.2f s)" % g.gap)
	await _go(4.0, 0.0); check(g.gap < -0.1, "långsammare = efter (%.2f s)" % g.gap)
	# sämre åk skriver inte över, bättre gör det
	g._finished(_res(2000, false)); g._wait(); check(g.score == 3000, "ett sämre åk rör inte spöket")
	await _go(3.0, 9.0); g._finished(_res(4000, true)); g._wait()
	check(g.score == 4000 and RideTape.open(file, g.run.bones, g._names).extra.score == 4000, "ett bättre åk blir nytt spöke")
	await _go(1.0, 9.0); rider.global_position.x += 3.0; await ticks(2)
	var t0 := Time.get_ticks_usec()
	for i in 500: g._process(0.0)
	var us := (Time.get_ticks_usec() - t0) / 500.0; check(us < 800.0 and g.vis.visible, "spöket kostar %.0f mikrosekunder per bild i kod" % us)
	# av och på i menyn
	await _go(1.0, 6.0); Game.data.ghost = false; g.enable(false); await secs(0.3)
	check(not g.vis.visible and not g._tag.visible, "avstängt i menyn = borta")
	Game.data.ghost = true; g.enable(true); await secs(0.3); check(g._tag.visible, "på igen")
	# från markören räknas inte
	s.from_top = false; var n0 := g.run.count; await secs(1.0)
	check(g.run.count == n0 and not g._tag.visible, "från en egen markör: inget spöke och ingen inspelning"); s.from_top = true
	# nya kläder, eller plagg som inte finns längre
	Game.data.look = Looks.DEFAULT.merged({"jacket": 3, "hat": 5}, true); g.look = {"jacket": 9999, "hat": -4, "finns_inte": 2}
	g._dress(); await secs(0.2); check(g.vis.parts.size() > 3, "okända plagg i filen går bra")
	# trasiga filer
	var good := FileAccess.get_file_as_bytes(file)
	var cases := {"tom": PackedByteArray(), "avhuggen": good.slice(0, good.size() / 2), "skräp": "hej hej inte en spökfil, bara text som någon skrev in här".to_utf8_buffer(), "huvud": good.slice(0, 44)}
	var flip := good.duplicate(); flip[good.size() - 60] ^= 0x55; cases["en trasig byte"] = flip
	var old := good.duplicate(); old.encode_u32(4, 0); cases["gammal version"] = old
	var huge := good.duplicate(); huge.encode_u32(12, 0x7fffffff); cases["orimligt antal"] = huge
	for k: String in cases:
		var f := FileAccess.open(file, FileAccess.WRITE); f.store_buffer(cases[k]); f.close()
		check(RideTape.open(file, g.run.bones, g._names).is_empty(), "fil som är %s: inget spöke, ingen krasch" % k)
	check(RideTape.open(DIR + "saknas.bin", 1, "").is_empty(), "fil som saknas")
	var f2 := FileAccess.open(file, FileAccess.WRITE); f2.store_buffer(good); f2.close()
	check(RideTape.open(file, g.run.bones, "andra ben").is_empty() and not RideTape.open(file, g.run.bones, g._names).is_empty(), "annat skelett nekas, rätt går bra")
	# banan har byggts om sedan åket kördes: filen får ligga, men spöket visas inte
	var was: Variant = main.course.data.get("layout"); g.tape = null; g._load(); var before := g.tape != null
	main.course.data["layout"] = 99; g.tape = null; g._load()
	check(before and g.tape == null and FileAccess.file_exists(file), "ett spöke från en äldre utgåva av banan visas inte")
	if was == null: main.course.data.erase("layout")
	else: main.course.data["layout"] = was
	# på riktigt: från toppen genom mållinjen
	DirAccess.remove_absolute(file); g.tape = null; g.score = 0; await _go(4.0, 6.0)
	rider.place(Vector3(0, 0, -(main.course.finish_s - 12.0)), 0.0); rider.waiting = false; rider.velocity = Vector3.FORWARD * 12.0
	await until(func() -> bool: return s.done, 6.0); g._wait()
	check(s.done and FileAccess.file_exists(file) and g.tape != null, "första åket i mål blir spöke"); await secs(0.2)
	check(not g._tag.visible and not g.vis.visible if g.vis else not g._tag.visible, "i mål är spöket borta")
	# minnet har ett tak
	g.run.count = RideTape.MOST; check(g._clock() < 0.0, "inspelningen stannar vid taket"); g.run.clear()
	Game.data.look = Looks.DEFAULT.duplicate()


func _res(points: int, rec: bool) -> Dictionary:
	return {"score": points, "time": main.session.time, "bails": 0, "best_trick": {}, "best_combo": 0, "record": rec, "from_top": true}
