extends TestHarness
## The Hills layout: megahoppen, de långa räckena och tabellen över alla hopp.
##   hill:matt_<id> = tabell för ett hopp (skriver bara ut), hill:morfar / hill:gammelmorfar = kraven, hill:racken, hill:lagom, hill:spoke, hill:koll
const MEGA := {"morfar": 2.7, "gammelmorfar": 2.9} ## Så mycket luft lovas i tuck, utan att trycka på A
var land := {}


func before() -> void:
	main.course_id = "hill"


func run() -> void:
	rider.landed.connect(func(q: int, i: float) -> void: if rider.air_time > 0.3: land = {"q": q, "imp": i, "air": rider.air_time, "s": -rider.global_position.z})
	if part.begins_with("matt_"): await _table(part.trim_prefix("matt_")); return
	if part.begins_with("balans"): await _balance(part.trim_prefix("balans").to_float()); return
	match part:
		"racken": await _long_rails()
		"lagom": await _fair()
		"koll": _layout()
		"krasch": await _slams()
		"sikt": await _sight()
	if part in MEGA: await _mega(part)
	neutral()


## Åker mot ett hopp från så långt bort att farten hinner bli den naturliga. mode: slow, normal, tuck. spin = varv, flip = varv
func jump(id: String, mode: String, pop: bool, trick := Vector2.ZERO, grab := Vector2.ZERO, off := 0.0) -> Dictionary:
	var k: SnowField.Kicker = main.course.kicker_by_id[id]
	var from := maxf(k.s0 - 85.0, 20.0)
	if k.title != "": from = k.lip - 82.0 if k.lip < 900.0 else k.lip - 86.0
	var v: float = {"slow": 9.0, "normal": 22.0, "tuck": 27.5}[mode]
	if k.s0 < 220.0: v = minf(v, 22.0)
	await at(from, k.x + off, v)
	land = {}
	var out := {"v": 0.0, "bail": false, "q": -1, "stuck": false}
	var hit := func(_c: String) -> void: out.bail = true
	rider.bailed.connect(hit)
	var n := 0
	while rider.state != RiderBody.State.AIR or -rider.global_position.z < k.lip - 1.0:
		n += 1
		if n > 120 * 25: out.stuck = true; break
		var s := -rider.global_position.z
		var e := angle_difference(rider.heading, RiderBody.dir_yaw(Vector3(k.x + off - rider.global_position.x, 0, -9.0)))
		var y := 0.0
		if mode == "tuck": y = -0.8
		elif mode == "slow": y = 0.75 if rider.speed() > 9.5 else (-0.8 if rider.speed() < 7.0 else 0.0)
		if rider.state == RiderBody.State.GROUND: left(clampf(-e * 2.6, -1, 1), y)
		if pop: button(JOY_BUTTON_A, s > k.lip - maxf(7.0, 0.62 * rider.speed()) and s < k.lip - 0.05 * rider.speed())
		out.v = rider.speed()
		await ticks(1)
		if s > k.lip + 8.0: break
	button(JOY_BUTTON_A, false)
	n = 0
	var spun := false; var flipped := false; var top := 0.0
	if not out.stuck: land = {}
	while rider.state == RiderBody.State.AIR and n < 900: # vrider tills snurren räcker och släpper sedan, som en spelare
		n += 1
		var rest := (1.0 - exp(-rider.t.spin_drag * clampf(rider.land_eta, 0.0, 0.5))) / rider.t.spin_drag
		if absf(rider.spin + rider.spin_rate * rest) >= absf(trick.x) * TAU - 0.25: spun = true
		if absf(rider.flip + rider.flip_rate * rest) >= absf(trick.y) * TAU - 0.3: flipped = true
		left(0.0 if spun else signf(trick.x), 0.0 if flipped else signf(trick.y))
		if grab != Vector2.ZERO: right(grab.x if rider.land_eta > 0.4 and rider.air_time > 0.2 else 0.0, grab.y if rider.land_eta > 0.4 and rider.air_time > 0.2 else 0.0)
		top = maxf(top, rider.global_position.y - main.field.height(rider.global_position.x, rider.global_position.z))
		await ticks(1)
	left(0); right(0)
	await secs(0.4)
	rider.bailed.disconnect(hit)
	out.merge(land, true)
	out.top = top; out.spin = rad_to_deg(rider.spin); out.flip = rad_to_deg(rider.flip); out.dist = out.get("s", k.lip) - k.lip; out.air = out.get("air", 0.0)
	return out


func _table(id: String) -> void:
	for mode: String in ["slow", "normal", "tuck"]:
		for pop: bool in [false, true]:
			var r := await jump(id, mode, pop)
			print("  | %s | %s%s | %.0f | %.2f | %.0f | %.1f | %.1f | %s |" % [id, mode, " + A" if pop else "", r.v, r.air, r.dist, r.top, r.get("imp", 0.0), "fast" if r.stuck else ("ren" if r.q == 0 else ("slarvig" if r.q == 1 else ("KRASCH" if r.bail else "-")))])
	check(true, "mätt")


## Megahoppen: luften som lovas, ren landning i naturlig fart, plats för de stora tricken och ingen fälla för den som kommer sakta
func _mega(id: String) -> void:
	var r := await jump(id, "tuck", false)
	check(r.air >= MEGA[id] and r.q == 0 and not r.bail, "%s i tuck: %.2f s luft, %.0f m, ren landning" % [id, r.air, r.dist])
	r = await jump(id, "normal", true)
	check(r.air >= 3.0 and r.q == 0 and not r.bail, "%s utan tuck med pop: %.2f s luft, %.0f m, ren landning" % [id, r.air, r.dist])
	r = await jump(id, "normal", false)
	check(r.air >= 2.0 and r.q == 0 and not r.bail, "%s utan att göra något: %.2f s, %.0f m" % [id, r.air, r.dist])
	r = await jump(id, "tuck", true)
	check(r.q == 0 and not r.bail and main.field.base(r.s - 1.0) - main.field.base(r.s + 1.0) > 0.98, # minst 26 grader där man slår i
		 "%s i full fart med pop når inte förbi landningen (%.2f s, %.0f m)" % [id, r.air, r.dist])
	r = await jump(id, "tuck", true, Vector2(3, 0), Vector2(1, 0))
	check(absf(r.spin) > 1040.0 and not r.bail, "%s räcker till en 1080 med grab (%.0f grader)" % [id, r.spin])
	r = await jump(id, "normal", true, Vector2(0, 2), Vector2(1, 0))
	check(absf(r.flip) > 680.0 and not r.bail, "%s räcker till en dubbel volt med grab (%.0f grader)" % [id, r.flip])
	for pop: bool in [false, true]:
		r = await jump(id, "slow", pop)
		check(not r.stuck and not r.bail, "%s sakta%s går bra (%.0f m/s, %.1f s)" % [id, " med pop" if pop else "", r.v, r.air])
	for off: float in [-0.8, 0.8]: # ute på kanten av rampen
		r = await jump(id, "normal", false, Vector2.ZERO, Vector2.ZERO, off * main.course.kicker_by_id[id].width)
		check(not r.stuck and not r.bail, "%s från rampens kant går bra" % id)
	await at(main.course.kicker_by_id[id].s0 + 3.0, 0.0, 0.1); left(0, -1) # stannade mitt på rampen
	var up := await until(func() -> bool: return -rider.global_position.z > main.course.kicker_by_id[id].lip + 4.0, 12.0)
	check(up, "%s: den som stannat på rampen kommer loss" % id)


## De långa räckena går att åka hela vägen i olika farter, och man landar rent efteråt
func _long_rails() -> void:
	for id: String in ["mitten", "long", "ormen", "trossen", "mormor"]:
		var g: GrindRail = main.course.rail_by_id[id]
		check(g.length > 38.0, "%s är långt (%.0f m)" % [id, g.length])
		for v: float in [11.0, 18.0, 25.0]:
			var r := await grind(id, v, 0.0)
			check(r.on and r.end and r.clean, "%s i %.0f m/s: hela vägen och ren landning (%.0f %%, %.1f s, ut i %.0f m/s)" % [id, v, r.part * 100.0, r.time, r.v])


## Balansen för en människa: korta räcken sitter, de långa är en utmaning men går
func _fair() -> void:
	seed(5)
	for a: Array in [["rust", 1.0, 1.0], ["mitten", 0.8, 1.0], ["trossen", 0.2, 0.95]]:
		var ends := 0; const N := 10
		for i in N: ends += int((await grind(a[0], 15.0, 0.4)).end)
		check(ends >= a[1] * N and ends <= a[2] * N, "%s med mänskliga händer: %d av %d hela vägen" % [a[0], ends, N])


## Banan hänger ihop: inget i vägen för luftfärden, inga räcken i hoppen, alltid något att välja på
func _layout() -> void:
	var c: Course = main.course; var f: SnowField = main.field
	for id: String in ["small", "big", "medium", "last", "warm"]: check(c.kicker_by_id.has(id), "hoppet %s finns kvar" % id)
	for id: String in ["starter_box", "rust", "side_box", "long", "kink"]: check(c.rail_by_id.has(id), "räcket %s finns kvar" % id)
	for r: GrindRail in c.rails:
		for k in f.kickers:
			if k.ride_on: continue
			var hit := false
			for i in 21:
				var p := r.at(r.length * i / 20.0)
				if -p.z > k.s0 - 1.0 and -p.z < k.end - 4.0 and absf(p.x - k.x) < k.land_width + 0.6: hit = true
			if hit: check(false, "%s ligger i hoppet vid %.0f" % [r.id, k.s0])
	var space := main.get_world_3d().direct_space_state
	for k in f.kickers:
		if k.ride_on: continue
		var clear := true
		for d in range(0, int(k.deck + k.land), 3):
			var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(k.land_width * 2.0, 3.0, 3.0); q.shape = b; q.collision_mask = 2
			var s := k.lip + d; q.transform = Transform3D(Basis(), Vector3(k.x, f.height(k.x, -s) + 2.6, -s))
			for h: Dictionary in space.intersect_shape(q): clear = false; print("  i vägen: ", h.collider, " vid ", s)
		check(clear, "fritt över landningen vid %.0f" % k.lip)
	var empty := 0.0; var last := 130.0; var marks: Array[Vector2] = []
	for k in f.kickers: marks.append(Vector2(k.s0, k.end - 3.0))
	for r: GrindRail in c.rails: marks.append(Vector2(-r.points[0].z, -r.points[-1].z))
	marks.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for m in marks: empty = maxf(empty, m.x - last); last = maxf(last, m.y)
	check(empty < 40.0, "ingen död raksträcka (som mest %.0f m)" % empty)
	Ghost.folder = "x/"; check(Ghost.path("hill") == "x/ghost_hill_2.bin" and Ghost.path("street") == "x/ghost_street.bin", "spöket för den ombyggda backen har en egen fil (%s)" % Ghost.path("hill").get_file()); Ghost.folder = ""


## Hur svåra är räckena för en människa? Spaken följer balansen med fördröjning, lite skakigt och bara i grova steg.
func _balance(v0: float) -> void:
	for id: String in ["mitten", "long", "ormen", "trossen", "mormor"]:
		if not main.course.rail_by_id.has(id): continue
		for lag: float in [0.25, 0.4]:
			var ends := 0; var far := 0.0; var time := 0.0; const N := 8
			for i in N:
				var r := await grind(id, v0 if v0 > 0.0 else 18.0, lag)
				ends += int(r.end); far += r.part; time += r.time
			print("  | %s | %.0f m | %.0f m/s | %.2f s | klarar %d av %d | kommer %.0f %% | %.1f s |" % [id, main.course.rail_by_id[id].length, v0, lag, ends, N, far * 100.0 / N, time / N])
	check(true, "mätt")


## Ett räcke från rampen till slutet. lag = sekunder innan spaken hinner med, 0 = perfekt
func grind(id: String, v: float, lag: float) -> Dictionary:
	var g: GrindRail = main.course.rail_by_id[id]; var p := g.points[0]
	await at(-p.z - 12.0, p.x, v)
	await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.0)
	var mem: Array[float] = []; var out := {"end": false, "part": 0.0, "time": 0.0, "on": rider.state == RiderBody.State.GRIND, "bail": false, "clean": false, "v": 0.0}
	var hand := 0.0; var shake := 0.0
	while rider.state == RiderBody.State.GRIND and rider.grind.rail == g:
		var b := rider.grind
		out.part = clampf(b.dist / g.length, 0.0, 1.0); out.time = b.time; out.v = rider.speed()
		mem.append(b.balance * 2.5)
		var see: float = mem[maxi(mem.size() - 1 - int(lag * 120.0), 0)]
		if lag > 0.0:
			if mem.size() % 10 == 0: shake = randf_range(-0.12, 0.12)
			see = 0.0 if absf(see) < 0.22 else see + shake
			hand = move_toward(hand, clampf(-see, -1.0, 1.0), 9.0 / 120.0) # tummen hinner inte hur fort som helst
		else: hand = clampf(-see, -1.0, 1.0)
		left(hand)
		await ticks(1)
	left(0)
	out.end = out.part > 0.985
	land = {}
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4.0)
	out.bail = rider.state == RiderBody.State.BAIL; out.clean = int(land.get("q", 0)) == 0 and not out.bail
	return out


## Ut från läppen i full fart med pop. Ger true när man är i luften
func _send(id: String, sw := false) -> bool:
	var k: SnowField.Kicker = main.course.kicker_by_id[id]
	await at(k.lip - (82.0 if k.lip < 900.0 else 86.0), k.x, 27.5, sw) # samma ansats som jump()
	var n := 0
	while -rider.global_position.z < k.lip + 1.0 and n < 1200:
		n += 1; var s := -rider.global_position.z
		left(0, -0.8); button(JOY_BUTTON_A, s > k.lip - 0.62 * rider.speed() and s < k.lip - 0.05 * rider.speed())
		await ticks(1)
	neutral()
	return rider.state == RiderBody.State.AIR


## Krascher i megafart: högt uppe, precis i nedslaget och strax efter landningen. Kroppen ska hålla, stanna och resa sig i pisten
var _worst := {}
var _hard := 0.0 ## Hårdaste smällen i kraschen


func _slams() -> void:
	rider.slammed.connect(func(h: Dictionary) -> void: _hard = maxf(_hard, h.size))
	var worst := {"bent": 0.0, "apart": 0.0, "under": 0.0, "time": 0.0, "side": 0.0, "lie": 99.0}
	var up := 0; var n := 0; var round_ := 0; var row := ""
	for id: String in MEGA:
		for way: String in ["luft", "nedslag", "efter"]:
			for f in 3:
				if not await _send(id, f % 2 == 1): check(false, "%s: kom inte ut i luften" % id); continue
				rider.ragdoll._rng.seed = f + 1
				var g := 0
				while g < 900 and (rider.air_time < 1.2 if way == "luft" else rider.state == RiderBody.State.AIR and rider.land_eta > 0.03): g += 1; await ticks(1)
				if way == "efter": await secs(0.35)
				var v := rider.speed(); var from := -rider.global_position.z
				_worst.clear(); _hard = 0.0
				rider.do_bail("test"); var time := 0.0; var hit := -1.0
				while rider.state == RiderBody.State.BAIL and time < 12.0:
					await ticks(1); time += 1.0 / 120.0; _body(worst)
					if hit < 0.0 and rider.ragdoll.active and rider.ragdoll.center().y - main.field.height(rider.ragdoll.center().x, rider.ragdoll.center().z) < 0.7: hit = time
				n += 1; up += int(rider.state != RiderBody.State.BAIL); round_ += int(rider.ragdoll.turns >= 1.0)
				worst.time = maxf(worst.time, time); worst.lie = minf(worst.lie, time - hit)
				var p := rider.global_position
				worst.side = maxf(worst.side, absf(p.x - main.field.center(-p.z)) - main.field.half(-p.z))
				row += "\n    %s %s %.0f m/s: %.1f varv, %.1f s varav %.2f efter nedslaget, %.0f m" % [id, way, v, rider.ragdoll.turns, time, time - hit, -p.z - from]
				row += " | hårdast %.2f" % _hard
				for k: String in _worst: row += " | %s %.2f %s t%.2f, %d steg över" % ([k] + _worst[k])
				await secs(0.3)
	print("  krascher:", row)
	print("  värst: led +%.1f grader, isär %.1f cm, under snön %.1f cm, %.1f s, %.1f m utanför" % [worst.bent, worst.apart * 100.0, worst.under * 100.0, worst.time, worst.side])
	check(n == 18 and up == n, "reser sig efter varje krasch (%d av %d)" % [up, n])
	check(worst.lie > 0.5, "ligger kvar minst en halv sekund efter nedslaget (kortast %.2f s)" % worst.lie)
	check(round_ >= 6, "tomahawk i flera av dem (%d av %d)" % [round_, n])
	check(worst.bent < 7.0, "lederna håller")
	check(worst.apart < 0.06, "inget slits isär")
	check(worst.under < 0.10, "inget under snön")


func _body(worst: Dictionary) -> void:
	var r := rider.ragdoll
	if not r or not r.active or r.time < 0.01: return
	var was: Dictionary = worst.duplicate()
	for k: String in ["bent", "apart", "under"]: worst[k] = 0.0
	var at := {}
	for j: String in JointLimits.JOINTS:
		var d: Array = JointLimits.JOINTS[j]
		var a: RigidBody3D = r.body[d[0]]; var b: RigidBody3D = r.body[d[1]]
		var b0: float = worst.bent; var a0: float = worst.apart
		worst.bent = maxf(worst.bent, JointLimits.excess(j, a.global_basis.get_rotation_quaternion(), b.global_basis.get_rotation_quaternion()))
		worst.apart = maxf(worst.apart, (a.global_transform * r._off(d[0]).affine_inverse() * (r._anchor[j][0] as Vector3)).distance_to(b.global_transform * r._off(d[1]).affine_inverse() * (r._anchor[j][1] as Vector3)))
		if worst.bent > b0: at.bent = j
		if worst.apart > a0: at.apart = j
	for m: String in r.body:
		var p := (r.body[m] as RigidBody3D).global_position
		if main.field.height(p.x, p.z) - p.y > worst.under: at.under = m
		worst.under = maxf(worst.under, main.field.height(p.x, p.z) - p.y)
	for k: String in ["bent", "apart", "under"]: # värst i just den här kraschen: storlek, var, när och hur många steg över gränsen
		var w: Array = _worst.get_or_add(k, [0.0, "", 0.0, 0])
		if worst[k] > w[0]: w[0] = worst[k]; w[1] = at.get(k, ""); w[2] = r.time
		w[3] += int(worst[k] > {"bent": 7.0, "apart": 0.06, "under": 0.10}[k])
		worst[k] = maxf(worst[k], was[k])


## Ser spelet landningen i tid? Skriver hur länge land_eta är 9 (längre bort än _predict räknar) och hur fel den är sedan
func _sight() -> void:
	for id: String in MEGA:
		check(await _send(id), "%s: i luften" % id)
		var eta: Array[float] = []; var n := 0
		while rider.state == RiderBody.State.AIR and n < 900: n += 1; eta.append(rider.land_eta); await ticks(1)
		var blind := 0; var wrong := 0.0
		for i in eta.size():
			if eta[i] > 8.0: blind = i + 1
			else: wrong = maxf(wrong, absf(eta[i] - (eta.size() - i) / 120.0))
		print("  %s: %.2f s i luften, blind de första %.2f s, sedan som mest %.2f s fel" % [id, eta.size() / 120.0, blind / 120.0, wrong])
		check(eta.size() / 120.0 - blind / 120.0 > 3.0, "%s: landningen syns minst 3 s i förväg" % id)
		check(wrong < 0.15, "%s: landningstiden stämmer" % id)
