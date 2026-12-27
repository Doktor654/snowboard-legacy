extends TestHarness
## De andra åkarnas attityd: hållningen, snacket och hämnden.
## :lines raderna, :pose lederna, :grudge reglerna och sparfilen, :ride hur ofta de pratar och var bubblorna ligger,
## :hunt den som jagar håller sig nära, :cost vad det kostar, :lista skriver shots/v_rival_repliker.md

const BRANDS := ["volvo", "saab", "ikea", "tesla", "red bull", "gopro", "youtube", "tiktok", "spotify", "coca", "nokia", "burton"]


func before() -> void:
	main.course_id = "street" if part.begins_with("s_") else "hill"


func run() -> void:
	var p := part.trim_prefix("s_")
	if p.begins_with("heat"): await _heat(int(p.substr(4, 1)), int(p.get_slice("_", 1))) # heat2_1 = så arg, frö
	match p:
		"lines": _lines()
		"pose": await _pose()
		"grudge": await _grudge()
		"ride": await _ride()
		"hunt": await _hunt()
		"cost": await _cost()
		"lista": _lista()


func _lines() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	var long := []; var few := []; var twice := []; var seen := {}; var odd := []; var brands := []
	for r in RivalCrew.LIST:
		var n := 0
		check(RivalManner.STYLE.has(r.name), "%s har en egen hållning" % r.name)
		for w in RivalLines.WHEN:
			var l := RivalLines.of(r.name, w); n += l.size()
			if l.size() < 2: few.append("%s %s" % [r.name, w])
			for t: String in l:
				var full := t.format({"pts": "1 234 567", "n": 12, "where": "Slaskköping"})
				if full.length() > RivalLines.MAX + 8 or t.length() > RivalLines.MAX: long.append(t)
				if seen.has(t): twice.append(t)
				if "{" in full or ("{pts}" in t or "{where}" in t) and w != "rev_start" or "{n}" in t and w != "rev_lost": odd.append(t)
				for b: String in BRANDS:
					if b in t.to_lower(): brands.append(t)
				seen[t] = true
			var last := ""
			for i in 40:
				var t := RivalLines.pick(r.name, w, rng)
				if t == last: twice.append("%s två gånger i rad" % t)
				last = t
		check(n >= 12, "%s har %d rader" % [r.name, n])
	check(brands.is_empty(), "inga riktiga märken %s" % [brands])
	check(few.is_empty(), "minst två för varje tillfälle %s" % [few])
	check(long.is_empty(), "alla är korta nog %s" % [long])
	check(twice.is_empty(), "ingen kommer två gånger i följd, och ingen delar rad med någon annan %s" % [twice])
	check(odd.is_empty(), "allt inom klamrar blir ifyllt %s" % [odd])


## Lederna håller sig inom gränserna i alla hållningar och gester, åt båda hållen, så att ragdollen inte börjar med ett ryck
func _pose() -> void:
	var rv: Rivals = main.rivals
	rv.start(8, true); rv.set_process(false); rv.set_physics_process(false); await ticks(2)
	var worst := {}; var feet := 0.0; var jump := 0.0
	for r in rv.list:
		r.set_physics_process(false); r.vis.set_process(false); r.brain.hold = true
		for sw: bool in [false, true]:
			for g: String in [""] + RivalManner.GESTURES.keys():
				for moving: bool in [false, true]:
					r.place(Vector3(main.field.center(60.0), 0, -60.0), 0.0, sw)
					r.waiting = not moving
					if moving: r.velocity = Vector3(0, 0, -12)
					if g: r.vis.manner.act(g, 9.0)
					r.vis.manner.stare = r.global_position + Vector3(4, 1, 2)
					for i in 40: r.vis.super_step(1.0 / 60.0)
					var b := r.vis.body_rotations()
					for j: String in ["shoulder_L", "shoulder_R", "elbow_L", "elbow_R", "neck", "spine"]:
						var d: Array = JointLimits.JOINTS[j]
						var off: float = (JointLimits.clamped(j, b[d[0]], b[d[1]]) as Quaternion).angle_to(b[d[1]])
						if off > worst.get(j, [0.0])[0]: worst[j] = [off, "%s %s %s" % [r.info.name, g, "fart" if moving else "still"]]
					feet = maxf(feet, r.vis.foot_error())
	for j: String in worst: print("  %s %.0f grader över: %s" % [j, rad_to_deg(worst[j][0]), worst[j][1]])
	check(worst.values().all(func(w: Array) -> bool: return w[0] < 0.35), "lederna håller sig inom gränserna")
	check(feet < 0.01, "fötterna sitter kvar i bindningarna (%.3f m)" % feet)


func _row(n: String, s: int, you := false) -> Dictionary:
	return {"name": n, "score": s, "you": you}


func _grudge() -> void:
	Game.data.contest = {"hill": {"1": {"place": 2, "score": 100}}}
	for bad: Variant in [null, "skräp", 7, [], {"Slasken": 3}, {"Slasken": {"heat": "x"}}, {"Okänd": {"heat": 2}}, {"Slasken": {"heat": 2.0, "times": 2.0, "pts": -5.0, "where": "borta"}}]:
		Game.data["grudges"] = bad
		var a := Grudges.all()
		check(a.size() == (1 if bad is Dictionary and bad.has("Slasken") and bad.Slasken is Dictionary and bad.Slasken.heat is float else 0), "trasig sparfil går bra: %s" % [bad])
	Game.data.erase("grudges"); check(Grudges.hunter() == "" and Grudges.tags().is_empty(), "gammal sparfil utan hämnd")
	Game.data["grudges"] = {}
	var r := Grudges.settle([_row("Doris", 900), _row("YOU", 800, true), _row("Slasken", 500), _row("Bettan", 400)], "street")
	check(Grudges.heat("Slasken") == 1 and Grudges.all().size() == 1 and r.tags == {"Slasken": "REVENGE"} and r.moods.Slasken == "lost" and r.moods.Doris == "won", "slå Slasken: bara han vill ha revansch %s" % [r])
	check(Grudges.words("Slasken") == {"pts": "300", "n": 1, "where": Grudges.place_name("street")}, "han minns hur det gick %s" % [Grudges.words("Slasken")])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Game.data))
	Game.data["grudges"] = saved.grudges
	check(Grudges.heat("Slasken") == 1 and Grudges.hunter() == "Slasken", "kvar efter sparfilen")
	r = Grudges.settle([_row("YOU", 800, true), _row("Doris", 700), _row("Slasken", 500)], "hill")
	check(Grudges.heat("Slasken") == 2 and Grudges.heat("Doris") == 1 and r.tags.Slasken == "REVENGE X2" and r.words.Slasken.n == 2, "slå honom igen: värre. Tvåan man tog segern från blir också sur")
	for i in 3: r = Grudges.settle([_row("YOU", 800, true), _row("Doris", 700), _row("Slasken", 500)], "hill")
	check(Grudges.heat("Slasken") == 3 and Grudges.all().Slasken.times == 5 and r.tags.Doris in ["GAVE UP", "REVENGE"], "Slasken ger sig aldrig, de andra gör det till slut")
	Game.data["grudges"] = {"Slasken": {"heat": 3, "times": 5, "pts": 1, "where": "hill"}}
	r = Grudges.settle([_row("Slasken", 900), _row("YOU", 800, true)], "hill")
	check(Grudges.all().is_empty() and r.tags.Slasken == "EVEN" and r.moods.Slasken == "rev_won", "får han vinna är det utrett")
	r = Grudges.settle([_row("Doris", 900), _row("YOU", 800, true), _row("Bettan", 100)], "hill", {"Bettan": 2})
	check(Grudges.heat("Bettan") == 1, "köra på någon två gånger och sedan slå hen räcker")
	check(Game.data.contest == {"hill": {"1": {"place": 2, "score": 100}}}, "resultaten rörs inte")
	# i en riktig tävling
	Game.data["grudges"] = {"Slasken": {"heat": 2, "times": 2, "pts": 4100, "where": "street"}}
	var c: Contest = main.contest; var t: RivalTalk = main.talk; var res := []
	c.over.disconnect(c.over.get_connections()[0].callable); c.over.connect(func(q: Dictionary) -> void: res.append(q))
	c.length = 3.0; c.start()
	var h: Rival = main.rivals.hunter
	check(h != null and h.info.name == "Slasken", "Slasken jagar")
	var skill := h.brain.skill; c.start()
	check(is_equal_approx(main.rivals.hunter.brain.skill, skill) and skill > RivalCrew.LIST[2].skill and h.brain.bail < 0.3 * 0.8, "bättre än vanligt, men inte ännu bättre för varje omstart (%.2f)" % skill)
	await until(func() -> bool: return c.phase == Contest.Phase.RUN, 6.0)
	check(t.said.size() >= 2 and t.said[-2].who == "Slasken" and t.said[-2].when == "rev_start" and t.said[-1].who != "Slasken", "han börjar, någon annan får också säga något %s" % [t.said.map(func(q: Dictionary) -> String: return q.who + ": " + q.text)])
	main.session.tracker.total = 900000
	await until(func() -> bool: return res.size() > 0, 12.0)
	var q: Dictionary = res[0] if res else {}
	check(q.get("tags", {}).get("Slasken", "") == "REVENGE X3" and q.quote.who == "Slasken" and q.quote.rev, "tavlan säger det, och han får sista ordet: %s" % [q.get("quote")])
	var card := ContestCard.new(); add_child(card); card.fill("TEST", q)
	check(card.find_children("Stamp", "", true, false).size() >= 1 and card._rows.size() == 9, "stämpeln sitter på hans rad")
	Game.data.trash_talk = false; await secs(0.2)
	check(t._live.is_empty(), "Trash talk av: tyst direkt")
	var n := t.said.size(); c.quit(); c.start(); await secs(3.9)
	check(t.said.size() == n, "och ingen säger något på startlinjen")
	Game.data.trash_talk = true; c.quit()


## En åktur med gänget: de pratar, men inte för mycket, och aldrig över spelaren eller landningen
func _ride() -> void:
	var c: Contest = main.contest; var t: RivalTalk = main.talk
	c.start(); await until(func() -> bool: return c.phase == Contest.Phase.RUN, 6.0)
	var bot := RideBot.new(self)
	for p: Array in [[0, 0], [42, 0], [88, 13], [142, -10], [186, 0], [360, 0], [800, 0]]: bot.way.append(Vector2(p[0], p[1]))
	var from := t._time; var over := 0; var shown := 0; var most := 0; var worst := 0.0
	for i in 120 * 80:
		await bot.drive()
		if i % 1500 == 700: rider.do_bail("Test")
		if i % 6: continue
		most = maxi(most, t._live.size())
		var cam := get_viewport().get_camera_3d()
		for l in t._live:
			var b: SpeechBubble = l.b
			if b._t < 0.25 or not b.visible: continue
			shown += 1
			var box := Rect2(l.at - b.size * 0.5 * b.far, b.size * b.far)
			var me := t._spot(cam, rider.global_position, 0.35, 1.7)
			var a := box.intersection(me).get_area() / maxf(me.get_area(), 1.0)
			worst = maxf(worst, a); over += int(a > 0.02)
			var v := get_viewport().get_visible_rect()
			if not v.grow(12.0).encloses(box): over += 1000
	var time := t._time - from
	var l := t.said.filter(func(q: Dictionary) -> bool: return q.at >= from)
	for q: Dictionary in l: print("  %5.1f %-11s %-10s %s" % [q.at - from, q.who, q.when, q.text])
	var gaps := 99.0
	for i in range(1, l.size()): gaps = minf(gaps, l[i].at - l[i - 1].at)
	print("  %d rader på %.0f s, tätast %.1f s, bubbla framme %d bilder, över spelaren %d (som mest %.0f %%)" % [l.size(), time, gaps, shown, over, worst * 100.0])
	check(l.size() >= 4 and l.size() <= time / 5.0, "de pratar lagom (%d på %.0f s)" % [l.size(), time])
	check(most <= RivalTalk.MOST and gaps > 1.5, "aldrig fler än två, aldrig tätt på varandra")
	check(over <= shown * 0.02, "bubblan täcker inte spelaren och är hel i bild")
	c.quit(); await secs(0.2)
	check(t._live.is_empty(), "tyst när tävlingen är slut")


## Den som vill ha revansch är i närheten mycket mer än de andra, utan att köra på spelaren
func _hunt() -> void:
	Game.data["grudges"] = {"Slasken": {"heat": 1, "times": 1, "pts": 4100, "where": "street"}}
	var c: Contest = main.contest; c.start(); await until(func() -> bool: return c.phase == Contest.Phase.RUN, 6.0)
	var bot := RideBot.new(self); var near := {}; var all := 0; var hits := [0]; var was := {}; var pops := 0
	main.rivals.crashed.connect(func(a: RiderBody, b: RiderBody) -> void: hits[0] += int(a == rider and b == main.rivals.hunter or b == rider and a == main.rivals.hunter))
	for p: Array in [[0, 0], [42, 0], [88, 13], [142, -10], [186, 0], [360, 0], [800, 0]]: bot.way.append(Vector2(p[0], p[1]))
	for i in 120 * 90:
		await bot.drive()
		if i % 12: continue
		all += 1
		for r: Rival in main.rivals.list:
			near[r.info.name] = near.get(r.info.name, 0) + int(r.global_position.distance_to(rider.global_position) < 40.0)
			if r == main.rivals.hunter:
				if was.has(r) and (was[r] as Vector3).distance_to(r.global_position) > 8.0 and main.rivals.seen(r.global_position) and r.s() > 20.0: pops += 1
				was[r] = r.global_position
	print("  poäng ", main.rivals.standings().map(func(d: Dictionary) -> String: return "%s %d" % [d.name, d.score]))
	print("  inom 40 m: ", near, " av ", all, ", krockar ", hits[0], ", syntes dyka upp ", pops)
	var others := 0
	for n: String in near: others += near[n] if n != "Slasken" else 0
	check(near.Slasken > all * 0.6 and near.Slasken > others / 7.0 * 1.3, "Slasken hänger på (%d %%)" % (near.Slasken * 100 / all))
	check(hits[0] <= 3 and pops <= 1, "utan att köra på spelaren eller dyka upp i bild")
	c.quit()


## Hel tävling på Solid med spelaren ur vägen: hur mycket bättre blir Slasken av ilskan?
func _heat(h: int, seed_: int) -> void:
	Game.data.contest_level = 1; Game.data["grudges"] = {"Slasken": {"heat": h, "times": h, "pts": 1, "where": "hill"}} if h else {}
	var c: Contest = main.contest
	for x in c.over.get_connections(): c.over.disconnect(x.callable)
	c.start(); c.length = 100.0; c.left = 100.0
	for r in main.rivals.list: r.brain.rng.seed = 500 + seed_ * 91 + main.rivals.list.find(r)
	await until(func() -> bool: return c.phase == Contest.Phase.RUN, 5.0)
	rider.place(Vector3(main.field.center(-9.0), 0, 9.0), 0.0); rider.inp.enabled = false
	await until(func() -> bool:
		if rider.speed() > 0.1: rider.place(Vector3(main.field.center(-9.0), 0, 9.0), 0.0)
		return c.phase == Contest.Phase.OVER, 105.0)
	print("  FALL %d" % main.rivals.list.reduce(func(n: int, r: Rival) -> int: return n + r.bails, 0))
	print("  ILSKA %d: %s" % [h, ", ".join(c.result.rows.map(func(d: Dictionary) -> String: return "%s %d" % [d.name, d.score]))])


func _cost() -> void:
	var rv: Rivals = main.rivals; await at(-10.0, 0.0)
	rv.start(8, true); rv.go(); await secs(6.0)
	var sum := [0.0, 0.0]; var n := 0
	for i in 40:
		await secs(0.05)
		for r in rv.list:
			r.vis.far = false
			var m := r.vis.manner
			for k: int in [0, 1, 1, 0]:
				r.vis.manner = m if k else null
				var a := Time.get_ticks_usec(); r.vis.super_step(1.0 / 60.0); sum[k] += Time.get_ticks_usec() - a
			n += 2
	print("  posen utan hållning %.0f µs, med %.0f µs" % [sum[0] / n, sum[1] / n])
	var t: RivalTalk = main.talk
	for i in 2: t._say(rv.list[i], "start", 99.0)
	await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in 200: t._process(0.0)
	print("  snacket med två bubblor %.0f µs per bild" % ((Time.get_ticks_usec() - a) / 200.0))
	check(sum[1] < sum[0] * 1.45, "hållningen kostar lite")


func _lista() -> void:
	var o := "# Allt de andra åkarna säger\n\nByt, stryk eller lägg till fritt. Raderna ligger i `scripts/rider/rival_lines.gd`. `{pts}` = hur mycket du vann med, `{n}` = gånger i rad, `{where}` = banan.\n"
	var all := 0
	for r in RivalCrew.LIST:
		o += "\n## %s\n\n*%s*\n" % [r.name, RivalLines.VOICE[r.name]]
		for w in RivalLines.WHEN:
			o += "\n**%s**\n" % RivalLines.TITLES[w]
			for t: String in RivalLines.of(r.name, w): o += "- %s\n" % t; all += 1
	var f := FileAccess.open("res://shots/v_rival_repliker.md", FileAccess.WRITE); f.store_string(o.replace("# Allt de andra åkarna säger\n", "# Allt de andra åkarna säger (%d rader)\n" % all)); f.close()
	check(all > 96, "%d rader" % all)
