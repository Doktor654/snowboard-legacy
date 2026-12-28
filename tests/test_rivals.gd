extends TestHarness
## De andra åkarna: tar sig ner, gör trick, faller och reser sig, krockar med spelaren.
## Delar som börjar på s_ körs på gatan.

func before() -> void:
	main.course_id = {"s_": "street", "b_": "berget"}.get(part.left(2), "hill")


func run() -> void:
	var p := part.trim_prefix("s_").trim_prefix("b_")
	if p.begins_with("run"): await _run(int(p.trim_prefix("run")))
	match p:
		"bump": await _bump()
		"crash": await _crash()
		"free": await _free()
		"cost": await _cost()
		"queue": await _queue()


## Åtta i taget, hela vägen ner, två åk
## Hur länge åkaren varit kvar inom en meter, mätt på platsen och inte på åkarens egen räknare
## (den nollas när hen skjuts ifrån). Fall, väntan och målgång räknas inte.
func _stood(r: Rival, here: Dictionary, dt: float) -> float:
	var p := r.global_position
	if not here.has(r) or r.state == RiderBody.State.BAIL or r.waiting or r.done or (here[r][0] as Vector3).distance_to(p) > 1.0: here[r] = [p, 0.0]
	else: here[r][1] += dt
	return here[r][1]


func _run(seed_: int) -> void:
	var rv: Rivals = main.rivals
	await at(-10.0, 0.0) # bakom start, ur vägen
	rv.start(8, true)
	for r in rv.list: r.brain.rng.seed = 900 + seed_ * 77 + rv.list.find(r)
	check(rv.list.size() == 8, "åtta åkare på startlinjen")
	await secs(0.5)
	check(rv.list.all(func(r: Rival) -> bool: return r.speed() < 0.1), "de står still tills start")
	rv.go()
	var f: SnowField = main.field
	var got := {}; var stood := {}; var out := 0.0; var deep := 0.0; var high := 0.0; var fell := 0; var up := 0; var names := {}; var grinds := {}; var causes: Array = []
	for r in rv.list:
		got[r.info.name] = 0; stood[r.info.name] = 0.0
		r.tracker.trick_landed.connect(func(t: Dictionary) -> void:
			if t.name != "": got[r.info.name] += 1; names[t.name] = names.get(t.name, 0) + 1)
		r.grind_started.connect(func(g: GrindRail) -> void: grinds[g.id] = grinds.get(g.id, 0) + 1)
		r.bailed.connect(func(c: String) -> void: causes.append("%s %s s%.0f x%.1f" % [r.info.name, c, r.s(), r.global_position.x]))
		r.recovered.connect(func() -> void: stood[r.info.name] += 1)
	var still := 0.0; var here := {}; var best := {}; var where := {}; var from := {}
	var n := 0; var t0 := Time.get_ticks_usec()
	while n < 120 * 110 and not rv.list.all(func(r: Rival) -> bool: return r.done):
		n += 1
		await get_tree().physics_frame
		if n % 6: continue
		for r in rv.list:
			still = maxf(still, _stood(r, here, 0.05))
			if r.score() > int(best.get(r.info.name, 0)): best[r.info.name] = r.score()
			var p := r.global_position; var h := f.height(p.x, p.z)
			deep = maxf(deep, h - p.y); var o := absf(p.x - f.center(-p.z)) - f.half(-p.z)
			if r.done: o -= 10.0 # efter mål bromsar man på tvären och får glida ut i kanten av målområdet
			if o > maxf(out, 2.0): where[r.info.name] = "s%.0f %.1f m ut, +%.1f, %.0f m/s %s%s" % [-p.z, o, p.y - h, r.speed(), RiderBody.State.keys()[r.state], " efter mål" if r.done else ""]
			out = maxf(out, o)
			if r.state == RiderBody.State.BAIL:
				if not from.has(r): from[r] = p.y
				var up_ := minf(p.y - h, maxf(p.y - float(from[r]), 0.0) + 2.5) # den som glider ut över ett stup får mycket luft under sig utan att ha kastats uppåt
				if up_ > maxf(high, 2.5): where[r.info.name + " fall"] = "s%.0f x%.0f %.1f m över, v %s, %.1f s" % [-p.z, p.x, p.y - h, r.velocity.round(), r.time_in_state]
				high = maxf(high, up_)
			else: from.erase(r)
	await until(func() -> bool: return rv.list.all(func(r: Rival) -> bool: return r.state != RiderBody.State.BAIL), 5.0) # två kan krocka precis efter mål
	for r in rv.list:
		print("  %-11s %s %.0f s, poäng %d, %d trick, %d fall, s=%.0f" % [r.info.name, "i mål" if r.done else "INTE I MÅL", r.time, r.score(), got[r.info.name], r.bails, r.s()])
		fell += r.bails; up += int(stood[r.info.name])
	print("  %.1f s åktid, %.0f µs per tick\n  räcken %s\n  trick %s\n  fall %s" % [n / 120.0, (Time.get_ticks_usec() - t0) / float(n), grinds, names, causes])
	check(rv.list.all(func(r: Rival) -> bool: return r.done), "alla kommer i mål")
	check(rv.list.all(func(r: Rival) -> bool: return r.time > 22.0 and r.time < (100.0 if main.course.id == "berget" else 80.0)), "på rimlig tid")
	check(rv.list.all(func(r: Rival) -> bool: return got[r.info.name] >= 2 and int(best.get(r.info.name, 0)) > 0 and (r.score() > 0 or r.bails > 0)), "alla gör trick och får poäng, noll i mål bara om en krasch tog hela combon")
	for r in rv.list: if r.score() == 0: print("  %s hade som mest %d och tappade allt i en krasch" % [r.info.name, best.get(r.info.name, 0)])
	check(names.size() >= 14 and (grinds.size() >= (1 if main.course.id == "berget" else 3) or main.course.rails.is_empty()), "olika trick (%d) och räcken (%d)" % [names.size(), grinds.size()])
	if main.course.id == "berget":
		var within := causes.filter(func(q: String) -> bool: return "solid" in q and q.get_slice(" s", q.get_slice_count(" s") - 1).to_float() > 794.0 and q.get_slice(" s", q.get_slice_count(" s") - 1).to_float() < 862.0)
		check(within.is_empty(), "ingen kör in i tunnelns väggar %s" % [within])
	check(fell < 40 and up >= fell - 1, "de som faller reser sig (%d av %d)" % [up, fell])
	check(out < (2.4 if main.course.id == "street" else 12.0 if main.course.id == "berget" else 10.0) and deep < 0.6 and high < 5.0, "ingen hamnar utanför, under snön eller skjuts iväg (%.1f, %.2f, %.1f) %s" % [out, deep, high, where])
	check(still < 2.0, "ingen blir stående (%.1f s)" % still)
	var st := rv.standings()
	check(st.size() == 9 and st[0].score >= st[7].score, "ställningen är sorterad: %s" % [st.map(func(d: Dictionary) -> String: return "%s %d" % [d.name, d.score])])
	rv.reset(); await secs(0.2)
	check(rv.list.all(func(r: Rival) -> bool: return r.score() == 0 and not r.done and r.s() < 8.0), "reset ställer upp alla igen")
	rv.stop(); await secs(0.1)
	check(rv.list.is_empty() and rv.get_child_count() == 0, "stop plockar bort alla")


## Ställer en av de andra bredvid eller framför spelaren, med given fart
func _pair(s: float, off: Vector2, v: float, w: Vector2) -> Rival:
	var rv: Rivals = main.rivals
	if rv.list.is_empty(): rv.start(1, true)
	var r := rv.list[0]
	await at(s, 0.0, v)
	r.brain.hold = true
	r.launch(Vector3(off.x, 0, -s - off.y), 0.0)
	r.waiting = false; r.calm = 0.0; r.brain.hold = false; r.brain.cap = INF; r.brain.peers.clear()
	r.velocity = Vector3(w.x, 0, -w.y); r.heading = RiderBody.dir_yaw(r.velocity)
	return r


func _crash() -> void:
	var f: SnowField = main.field; var both := 0; var top := 0.0; var fast := 0.0; var deep := 0.0; var out := -99.0; var up := 0; var n := 0
	var street: bool = main.course.id == "street"
	for i in 10:
		var s: float = ([60.0, 75.0, 240.0, 270.0, 90.0] if main.course.id == "hill" else [105.0, 125.0, 245.0, 290.0, 340.0])[i % 5] if not street else [64.0, 80.0, 264.0, 275.0, 145.0][i % 5]
		var c := f.center(s)
		var edge := i >= 5 # nära kanten: ingen får tryckas ut genom väggen
		var kind := i % 5
		var r: Rival = await _pair(s, Vector2.ZERO, 0.0, Vector2(0, 10))
		var x := c + ((f.half(s) + (0.9 if street else -1.0)) if edge else 0.0)
		rider.place(Vector3(x, 0, -s), 0.0); rider.waiting = false
		var v: float = [14.0, 20.0, 12.0, 24.0, 9.0][kind]
		rider.velocity = Vector3(0, 0, -v)
		var other: Vector2 = [Vector2(0, 3), Vector2(0, 8), Vector2(0, -8), Vector2(0, 0.5), Vector2(6, 0)][kind] # bakifrån, i fatt, rakt mot, stillastående, från sidan
		if main.course.id == "berget" and kind == 1: other.y = 4.0 # brant: den framför hinner få upp farten, och krocken ska ligga klart över gränsen
		if kind == 4: r.launch(Vector3(x - 2.4, 0, -s), 0.0); other = Vector2(10, 9) # in från sidan i samma fart nedför
		else: r.launch(Vector3(x, 0, -s - 3.0), 0.0)
		r.waiting = false; r.calm = 0.0
		r.velocity = Vector3(other.x, 0, -other.y); r.heading = RiderBody.dir_yaw(r.velocity) if other.length() > 1.0 else 0.0
		if main.course.id == "berget":
			for q: RiderBody in [rider, r]: q.velocity = q.velocity.slide(f.normal(q.global_position.x, q.global_position.z)) # längs marken, annars flyger de över varandra där det är brant
		if i == 6: rider.velocity = rider.velocity.slide(rider.ground_n) + Vector3.UP * 3.0; rider._take_off(rider.velocity) # i luften
		var y0 := maxf(rider.global_position.y, r.global_position.y); var a := false; var b := false; var a2 := false; var b2 := false; var ms := 0.0
		for k in 120 * 4:
			await get_tree().physics_frame
			a = a or rider.state == RiderBody.State.BAIL; b = b or r.state == RiderBody.State.BAIL
			a2 = a2 or a and rider.state == RiderBody.State.GROUND; b2 = b2 or b and r.state == RiderBody.State.GROUND
			for q: RiderBody in [rider, r]:
				if q.state != RiderBody.State.BAIL: continue
				var p := q.global_position
				top = maxf(top, p.y - f.height(p.x, p.z)); ms = maxf(ms, q.velocity.length()); deep = maxf(deep, f.height(p.x, p.z) - p.y)
				out = maxf(out, absf(p.x - f.center(-p.z)) - f.half(-p.z))
		n += 1; both += int(a and b); up += int(a2 and b2); fast = maxf(fast, ms - maxf(v, other.length()))
		print("  krock %d s%.0f: spelaren %s, den andra %s, högsta fart %.1f (in %.0f och %.0f)" % [i, s, a, b, ms, v, other.length()])
	print("  högst över snön %.2f m, ut %.2f m, fart utöver ingången %.1f" % [top, out, fast])
	check(both == n, "krock i fart fäller båda (%d av %d)" % [both, n])
	check(up == n, "båda reser sig igen (%d)" % up)
	check(top < 2.6 and fast < 5.0, "ingen skjuts iväg (%.1f m, %.1f m/s)" % [top, fast])
	check(deep < 0.3 and (not street or out < 2.4), "ingen trycks genom snö eller vägg (%.2f, %.2f)" % [deep, out])


func _bump() -> void:
	var f: SnowField = main.field; var fell := 0; var apart := 0; var lost := 0.0; var jump := 0.0; var touched := [0]
	rider.bumped.connect(func(_x: float) -> void: touched[0] += 1)
	for i in 8:
		var s: float = [60.0, 70.0, 80.0, 90.0][i % 4]
		var c := f.center(s); var side := 1.0 if i % 2 else -1.0
		var r: Rival = await _pair(s, Vector2.ZERO, 0.0, Vector2(0, 9))
		rider.place(Vector3(c, 0, -s), 0.0); rider.waiting = false; rider.velocity = Vector3(0, 0, -10.0)
		r.launch(Vector3(c + side * 1.0, 0, -s), 0.0); r.waiting = false; r.calm = 0.0
		r.velocity = Vector3(-side * [1.5, 2.5, 3.5, 3.0][i % 4], 0, -10.0); r.heading = RiderBody.dir_yaw(r.velocity)
		r.brain.hold = true
		var v0 := rider.speed(); var last := rider.global_position; var min_d := 9.0
		for k in 100:
			await get_tree().physics_frame
			fell += int(rider.state == RiderBody.State.BAIL or r.state == RiderBody.State.BAIL)
			min_d = minf(min_d, Vector2(rider.global_position.x - r.global_position.x, rider.global_position.z - r.global_position.z).length())
			jump = maxf(jump, rider.global_position.distance_to(last) - 0.12); last = rider.global_position
		apart += int(min_d > 0.35); lost = maxf(lost, absf(rider.speed() - v0))
	check(touched[0] >= 7, "de tar i varandra (%d)" % touched[0])
	check(fell == 0, "en lätt knuff fäller ingen")
	check(apart == 8 and lost < 4.0 and jump < 0.12, "man glider isär utan ryck (%d, fart %.1f, hopp %.2f)" % [apart, lost, jump])
	# ensam: spelarens åkning är exakt densamma med och utan de andra ute
	var ends: Array[Vector3] = []
	for k in 2:
		if k == 0: main.rivals.stop()
		else: main.rivals.start(5)
		await at(60, f.center(60), 10.0)
		if k: 
			for r: Rival in main.rivals.list: r.launch(Vector3(f.center(400), 0, -400.0 - 12.0 * main.rivals.list.find(r)), 0.0); r.brain.hold = true
		for q in 240:
			left(sin(q * 0.05) * 0.6)
			await ticks(1)
		ends.append(rider.global_position)
	check(ends[0].distance_to(ends[1]) < 0.02, "spelaren åker likadant med andra ute (%.4f m)" % ends[0].distance_to(ends[1]))


## Två på samma räcke, den bakre fortare: hen får aldrig åka igenom den främre
func _queue() -> void:
	var rail: GrindRail = main.course.rail_by_id["long" if main.course.id == "hill" else "bridge_long"]
	var rv: Rivals = main.rivals; rv.start(2, true); rv.go()
	for who in 2:
		var swaps := 0; var close := 9.0; var both := 0
		await at(-10.0, 0.0)
		var a: RiderBody = rv.list[0]; var b: RiderBody = rv.list[1] if who == 0 else rider # den främre är alltid en av de andra
		if who: rv.list[1].launch(main.course.start_pos(), 0.0); rv.list[1].brain.hold = true
		for q: Array in [[a, 4.0, 5.0], [b, 0.6, 9.0]]:
			var r: RiderBody = q[0]
			r.waiting = false; r.state = RiderBody.State.AIR; r.global_position = rail.at(q[1]) + Vector3.UP * 0.02
			r.velocity = rail.tangent(q[1]) * q[2]; r.cur_q = Quaternion.IDENTITY; r.grind.start(r, rail); r._go(RiderBody.State.GRIND); r.grind.balance = 0.0
		for i in 240:
			if a.state != RiderBody.State.GRIND or b.state != RiderBody.State.GRIND: break
			both += 1
			if who: left(clampf(-(b.grind.balance * 2.5 + b.grind.balance_v * 1.2), -1, 1))
			await get_tree().physics_frame
			swaps += int(a.grind.dist < b.grind.dist); close = minf(close, a.grind.dist - b.grind.dist)
		neutral()
		check(swaps == 0 and both > 60 and close > 0.8, "%s bakom på räcket åker inte igenom (närmast %.1f m, %.1f s ihop)" % ["en av de andra" if who == 0 else "spelaren", close, both / 120.0])


## Fri åkning medan spelaren åker, stannar och börjar om: gänget finns i närheten och ingen fastnar
func _free() -> void:
	var rv: Rivals = main.rivals
	rv.enable(true)
	for i in 80:
		OS.delay_msec(20); await secs(0.1) # bilderna läses i verklig tid
	check(rv.list.size() == Rivals.FREE, "en handfull ute")
	main.session.restart_top()
	var bot := RideBot.new(self)
	var street: bool = main.course.id == "street"
	for p: Array in ([[0, 0], [20, 8], [52, 7], [98, 12.5], [120, 12.5], [165, 1], [228, 1], [262, -2], [298, 11], [330, 11], [380, 2], [408, 0], [600, 3]] if street
		else [[0, 0], [42, 0], [88, 13], [142, -10], [186, 0], [360, 0], [800, 0]]): bot.way.append(Vector2(p[0], p[1]))
	var near := 0; var all := 0; var stuck := 0.0; var pops := 0; var was := {}; var hits := [0]; var tops := 0; var here := {}
	rv.crashed.connect(func(a: RiderBody, _b: RiderBody) -> void: hits[0] += int(a == rider))
	for n in 120 * 100:
		if n > 120 * 60: # spelaren står still på slutet, också på Berget där det är för brant för att göra det av sig själv
			neutral(); await ticks(1)
			if main.course.id == "berget": rider.velocity = Vector3.ZERO
		else: await bot.drive()
		if n == 120 * 60: neutral(); await ticks(3) # annars skjuter en vriden spak i gång åket igen
		if -rider.global_position.z > main.course.finish_s - 6.0 or n == 120 * 60: main.session.restart_top(); was.clear()
		if n % 12: continue
		all += 1
		near += int(rv.list.any(func(r: Rival) -> bool: return r.global_position.distance_to(rider.global_position) < 60.0))
		for r in rv.list:
			var st := _stood(r, here, 0.1); stuck = maxf(stuck, st)
			if st > 1.2: print("  stilla: %s s%.1f x%.1f läge %s fart %.2f, mål %s, linje %.1f, bromsar %s, riktning %.2f" % [r.info.name, r.s(), r.global_position.x, r.state, r.speed(), r.brain.spot.id if r.brain.spot else "-", r.brain.line(r.s() + 5.0), r.brain._brake_go, r.heading])
			if was.has(r) and (was[r] as Vector3).distance_to(r.global_position) > 8.0: # flyttad: får inte synas
				var shown := rv.seen(r.global_position) or (rv.seen(was[r]) and (was[r] as Vector3).distance_to(rider.global_position) < 175.0); pops += int(shown); tops += 1
				if shown: print("  syntes: %s %.0f -> %.0f, spelaren %.0f" % [r.info.name, -was[r].z, r.s(), -rider.global_position.z])
			was[r] = r.global_position
	print("  någon inom 60 m %d %% av tiden, %d nya åk, %d syntes, som mest stilla %.1f s, krockar med spelaren %d" % [near * 100 / all, tops, pops, stuck, hits[0]])
	check(near > all * 0.8, "det finns alltid någon i närheten")
	check(tops > 3 and pops <= 1, "nya åk börjar utom synhåll")
	check(stuck < 2.0, "ingen blir stående (%.1f s)" % stuck)
	check(hits[0] <= 4, "de håller undan för spelaren (%d krockar)" % hits[0])
	check(not get_tree().paused and not rv.tags, "spelet rullar hela tiden, namnen är av")
	rv.enable(false); await secs(0.1)
	check(rv.list.is_empty(), "av i inställningarna: alla borta")


## Vad varje del kostar på processorn, i mikrosekunder per åkare. Bara siffror, inget krav.
func _cost() -> void:
	var rv: Rivals = main.rivals
	await at(-10.0, 0.0)
	var t0 := Time.get_ticks_usec()
	rv.start(8, true); print("  att ställa ut åtta: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0)); print("  hinder: ", rv.map.blocks.size())
	rv.go(); await secs(12.0)
	var sum := {}
	var clock := func(k: String, f: Callable) -> void:
		var a := Time.get_ticks_usec(); f.call(); sum[k] = sum.get(k, 0.0) + Time.get_ticks_usec() - a
	for n in 60:
		await secs(0.1)
		for r in rv.list:
			clock.call("tanke", func() -> void: r.brain.poll(0.0))
			clock.call("höjd x18", func() -> void: for i in 18: main.field.height(r.global_position.x, r.global_position.z))
			clock.call("fysik", func() -> void: r.step(1.0 / 120.0))
			clock.call("pose", func() -> void: r.vis.refresh())
			clock.call("spår", func() -> void: r.fx._physics_process(1.0 / 120.0))
			clock.call("sprut", func() -> void: r.fx._process(1.0 / 120.0))
			clock.call("poäng", func() -> void: r.tracker._physics_process(0.0))
		clock.call("krockar (alla)", func() -> void: rv._physics_process(0.0))
		clock.call("bild (alla)", func() -> void: rv._draw_near())
	for k: String in sum: print("  %-16s %.0f µs" % [k, sum[k] / (60.0 if "alla" in k else 480.0)])
	# hela spelet per bild med 0, 5 och 8 ute, spelaren åker samma bit
	var base := 0.0
	for n: int in [0, 5, 8, 0, 5, 8]:
		rv.stop(); await secs(0.1)
		if n: rv.start(n)
		main.session.restart_top(); await secs(2.0)
		left(0, -0.8); var a := Time.get_ticks_usec(); await secs(10.0)
		var ms := (Time.get_ticks_usec() - a) / 1200000.0; neutral()
		if n == 0: base = ms
		print("  %d ute: %.2f ms per tick och bild (+%.2f)" % [n, ms, ms - base])
	check(true, "mätt")
