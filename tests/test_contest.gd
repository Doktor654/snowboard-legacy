extends TestHarness
## Tävlingen: reglerna, vägen genom menyerna och hur mycket de andra tar. Delar som börjar på s_ körs på gatan.
## par<nivå>_<frö> = hela tre minuter, skriver ut hur mycket de tar

func before() -> void:
	main.course_id = {"s_": "street", "b_": "berget"}.get(part.left(2), "hill")
	if part.ends_with("arrive"): FrontMenu.arrive = "contest"


func run() -> void:
	var p := part.trim_prefix("s_").trim_prefix("b_")
	if p.begins_with("par"): # par0_2 = nivå 0, frö 2
		Game.data.contest_level = int(p.substr(3, 1)); await _par(int(p.get_slice("_", 1)))
	match p:
		"rules": await _rules()
		"menu": await _menu()
		"arrive": await _arrive()


func _rules() -> void:
	var c: Contest = main.contest; var got := []; var res := []
	c.counted.connect(func(n: int) -> void: got.append(n)); c.over.disconnect(c.over.get_connections()[0].callable); c.over.connect(func(r: Dictionary) -> void: res.append(r))
	Game.data.contest = {}; Game.data.best_score = 100000; Game.data.best_score_street = 100000
	c.length = 14.0
	c.start()
	check(main.rivals.list.size() == 8 and c.on() and rider.waiting, "nio på startlinjen")
	var p := rider.global_position
	left(0.0, -1.0); button(JOY_BUTTON_A, true); await secs(1.5); button(JOY_BUTTON_A, false); await secs(0.5)
	check(rider.global_position.distance_to(p) < 0.1 and main.rivals.list.all(func(r: Rival) -> bool: return r.speed() < 0.1), "ingen kommer iväg under nedräkningen")
	neutral()
	await until(func() -> bool: return c.phase == Contest.Phase.RUN, 5.0); await secs(0.6)
	check(got == [3, 2, 1, 0], "3, 2, 1 och iväg (%s)" % [got])
	check(rider.speed() > 3.0 and main.rivals.list.filter(func(r: Rival) -> bool: return r.speed() > 1.0).size() >= 6, "alla rullar (%.1f m/s)" % rider.speed())
	check(main.hud._score.visible and main.rivals.tags, "poängen och namnen syns")
	session_input()
	check(main.session.marker.is_empty(), "ingen markör i en tävling")
	# nere: upp igen med poängen kvar
	main.session.tracker.total = 5000
	main.session.tracker.counts["Tail"] = 3
	await at(main.course.finish_s - 4.0, main.field.center(main.course.finish_s - 4.0), 12.0)
	await until(func() -> bool: return c.laps == 2, 3.0); await ticks(5)
	check(c.laps == 2 and main.session.tracker.total == 5000 and -rider.global_position.z < 40.0 and rider.speed() > 5.0 and not main.session.done, "i mål: upp igen i fart, poängen kvar")
	check(main.session.tracker.counts.is_empty(), "samma trick ger full poäng på nytt åk")
	var goal: Rival = main.rivals.list[0]; goal.tracker.total = 777
	goal.global_position = Vector3(main.field.center(main.course.finish_s + 1.0), main.field.height(main.field.center(main.course.finish_s + 1.0), -main.course.finish_s - 1.0), -main.course.finish_s - 1.0)
	await until(func() -> bool: return goal.done, 3.0)
	var fin := goal.done
	await until(func() -> bool: return not goal.done, 5.0)
	check(fin and not goal.done and goal.tracker.total >= 777 and goal.s() < main.course.finish_s - 60.0, "de andra tar också ett åk till med poängen kvar")
	# tiden går ut mitt i luften: sista tricket räknas
	await until(func() -> bool: return c.left < 0.5, 14.0)
	await at(150, main.field.center(150.0), 14.0); rider.global_position.y += 4.0; rider.velocity.y = 4.0; rider.state = RiderBody.State.AIR
	main.session.tracker.combo.append({"name": "Test", "points": 1000}); main.session.tracker.combo_points = 1000; main.session.tracker.combo_left = 2.0
	await until(func() -> bool: return c.phase == Contest.Phase.LAST, 2.0)
	check(c.phase == Contest.Phase.LAST and res.is_empty(), "tiden är ute men sista tricket hålls öppet")
	await until(func() -> bool: return res.size() > 0, 8.0)
	check(res.size() == 1 and c.phase == Contest.Phase.OVER, "sedan är det slut")
	var r: Dictionary = res[0] if res else {"rows": [], "place": 0, "score": 0}
	check(r.score >= 6000 or rider.state == RiderBody.State.BAIL, "combon är med (%d)" % r.score)
	var ok: bool = r.rows.size() == 9
	for i in range(1, r.rows.size()): ok = ok and r.rows[i - 1].score >= r.rows[i].score
	check(ok and r.rows[r.place - 1].you, "nio rader i ordning, spelaren på plats %d" % r.place)
	var s := Contest.saved(main.course.id)
	check(int(s.place) == r.place and Contest.saved(main.course.id, 3).is_empty(), "placeringen sparas på sin nivå")
	Game.data.contest = {"hill": {"place": 1, "score": 688570, "level": 318570.4}}
	check(int(Contest.saved("hill", 1).place) == 1 and Contest.saved("hill", 0).is_empty(), "gamla rekord räknas som Solid")
	check(Game.data.best_score == 100000 and Game.data.best_score_street == 100000, "vanliga rekord rörs inte")
	c.quit()
	check(main.rivals.list.is_empty() and main.session.contest == null and rider.inp.enabled and not main.rivals.tags, "fri åkning igen")


func session_input() -> void:
	button(JOY_BUTTON_BACK, true); button(JOY_BUTTON_BACK, false)


func press(b: JoyButton) -> void:
	button(b, true); await get_tree().process_frame; await get_tree().process_frame
	button(b, false); await get_tree().process_frame; await get_tree().process_frame


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func calm(f: FrontMenu) -> void:
	for i in 900:
		if not f.busy: return
		await get_tree().process_frame


func focus() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return (f as Button).text if f is Button else "-"


## Andra banan vald i väljaren: världen har byggts om och tävlingen ska börja av sig själv
func _arrive() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var c: Contest = main.contest; var f: FrontMenu = main.menu.front
	await wait(0.5); await calm(f)
	check(c.on() and not f.on and FrontMenu.arrive == "" and not get_tree().paused, "tävlingen är igång efter banbytet")
	check(main.rivals.list.size() == 8 and main.cam.current and main.hud.visible, "åkarna och skärmen är på plats")
	check(await until(func() -> bool: return c.phase == Contest.Phase.RUN, 6.0) and not f.wipe.visible, "nedräkningen går i mål")
	await secs(1.0); check(rider.speed() > 3.0, "och man rullar (%.1f m/s)" % rider.speed())
	# byta bana därifrån i tävlingsläge: läget följer med
	var n := []; f.reload = func() -> void: n.append(FrontMenu.arrive)
	main.menu.open_pause(); await main.menu.to_front(); await wait(0.3); await calm(f)
	f.choose("contest"); await calm(f)
	f.drop_in("hill" if main.course.id == "street" else "street"); await until(func() -> bool: return n.size() > 0, 6.0)
	check(n == ["contest"], "banväljaren skickar med tävlingen till nästa bana %s" % [n])
	FrontMenu.arrive = ""


func _menu() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var m: Menu = main.menu; var f := m.front; var c: Contest = main.contest
	Game.data.contest_level = 1; Game.data.contest = {"hill": {"place": 2, "score": 12340, "level": 20000.0}}
	c.length = 3.0
	f.open(); await wait(0.2)
	await press(JOY_BUTTON_DPAD_DOWN)
	check(focus() == "CONTEST", "Contest ligger under Ride (%s)" % focus())
	await press(JOY_BUTTON_A); await calm(f); await wait(0.2)
	check(f.page == "pick" and f.mode == "contest" and f._rules.visible and "2ND" in f.posters[0]._best.text, "banvalet visar bästa placeringen (%s)" % f.posters[0]._best.text)
	await press(JOY_BUTTON_LEFT_SHOULDER); await press(JOY_BUTTON_LEFT_SHOULDER)
	check(Contest.level() == 0 and f.posters[0]._best.text == "No contest yet", "LB sänker nivån och stannar på Chill, med egna rekord")
	for i in 4: await press(JOY_BUTTON_RIGHT_SHOULDER)
	check(Contest.level() == 3 and "Good luck" in f._rules.text, "RB höjer till Legend (%s)" % f._rules.text.get_slice("\n", 1))
	await press(JOY_BUTTON_LEFT_SHOULDER); await press(JOY_BUTTON_LEFT_SHOULDER)
	check(Contest.level() == 1 and "2ND" in f.posters[0]._best.text, "tillbaka på Solid står rekordet kvar")
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	await press(JOY_BUTTON_A); await wait(0.4); await calm(f)
	check(c.on() and not f.on and not get_tree().paused and main.rivals.list.size() == 8, "tävlingen drar igång")
	check(main.rivals.level == 2 and main.rivals.list.all(func(r: Rival) -> bool: return is_equal_approx(r.brain.save, 0.68 * (0.75 + 0.27 * r.info.skill))), "de andra åker på vald nivå")
	await secs(1.0)
	await press(JOY_BUTTON_START); await wait(0.1)
	var t := c.count
	check(get_tree().paused and m._list.get_children().map(func(r: PaintRow) -> String: return r.text) == ["Keep riding", "Restart contest", "Settings", "Main menu", "Quit"] and focus() == "Keep riding", "pausen har tävlingens rader")
	var says := f._card.get_children().filter(func(l: Node) -> bool: return l is Label).map(func(l: Label) -> String: return l.text)
	check(f._card.visible and f._card._rows.size() == 9 and not m._page.visible and Contest.clock(c.left) + " left" in says, "ställningen på tävlingens tavla, med tiden kvar %s" % [says])
	await wait(0.4); check(c.count == t, "klockan står still i pausen")
	for i in 2: await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A); await wait(0.1); await press(JOY_BUTTON_B); await wait(0.1)
	check(focus() == "Settings", "inställningarna går tillbaka till raden (%s)" % focus())
	await press(JOY_BUTTON_DPAD_UP); await press(JOY_BUTTON_A); await wait(0.4); await calm(f)
	check(c.phase == Contest.Phase.COUNT and c.count > 2.5 and not get_tree().paused, "Restart contest börjar om")
	for i in 2000:
		await get_tree().process_frame
		if f.page == "result" and not f.busy: break
	await wait(2.4)
	check(f.page == "result" and get_tree().paused and f._card.visible and f._card._rows.size() == 9 and focus() == "AGAIN", "resultattavlan kommer upp av sig själv (%s)" % focus())
	check(f._done.text == ("YOU WON!" if c.result.place == 1 else Contest.nth(c.result.place) + " PLACE") and not c.on() and main.rivals.list.is_empty(), "placeringen står stort (%s)" % f._done.text)
	await press(JOY_BUTTON_DPAD_RIGHT); check(focus() == "MAIN MENU", "höger till Main menu")
	await press(JOY_BUTTON_DPAD_LEFT); await press(JOY_BUTTON_A); await wait(0.4); await calm(f)
	check(c.phase == Contest.Phase.COUNT and not f.on and not f._card.visible and main.cam.current, "Again kör en till")
	await wait(0.3); await press(JOY_BUTTON_START); await wait(0.1)
	for i in 3: await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A); await wait(0.4); await calm(f); await wait(0.4)
	check(f.on and f.page == "main" and not c.on() and main.session.contest == null, "ut till huvudmenyn mitt i")
	await press(JOY_BUTTON_DPAD_UP if focus() == "CONTEST" else JOY_BUTTON_DPAD_LEFT); await press(JOY_BUTTON_A); await calm(f); await wait(0.2)
	check(f.mode == "ride" and not f._rules.visible and f.posters[0]._best.text.begins_with("Best run") or f.posters[0]._best.text == "No run yet", "Ride visar bästa åket som förut")
	await press(JOY_BUTTON_A); await wait(0.4); await calm(f); await wait(0.6)
	check(not f.on and rider.waiting and rider.inp.enabled and main.session.contest == null, "vanligt åk")


## Tre minuter med spelaren ur vägen
func _par(seed_: int) -> void:
	var c: Contest = main.contest
	for x in c.over.get_connections(): c.over.disconnect(x.callable)
	c.start()
	for r in main.rivals.list: r.brain.rng.seed = 500 + seed_ * 91 + main.rivals.list.find(r)
	var why := {}; var ends := {}; var walls := []
	for r in main.rivals.list:
		r.bailed.connect(func(x: String) -> void:
			var k := "%s %s" % [x.get_slice(" into", 0), "luft" if r.air_time > 0.05 and r.brain._was == RiderBody.State.AIR else "mark"]
			if x.begins_with("Came"): k += " spin%d flip%d %s" % [absi(int(r.brain._trick.get("spin", 0.0) / PI + 0.1 * signf(r.brain._trick.get("spin", 0.0)))), absi(int(r.brain._trick.get("flip", 0.0) / 6.0)), "slarv" if r.brain._trick.get("oops", false) else ""]
			why[k] = why.get(k, 0) + 1
			if x.begins_with("Hit"): walls.append("s%.0f x%.0f %s" % [-r.global_position.z, r.global_position.x, "luft" if r.brain._was == RiderBody.State.AIR else "%.1fs" % r.time_in_state]))
		r.tracker.combo_banked.connect(func(_t: int, l: Array) -> void: ends[mini(l.size(), 12)] = ends.get(mini(l.size(), 12), 0) + 1)
	await until(func() -> bool: return c.phase == Contest.Phase.RUN, 5.0)
	rider.place(Vector3(main.field.center(-9.0), 0, 9.0), 0.0); rider.inp.enabled = false
	await until(func() -> bool:
		if rider.speed() > 0.1: rider.place(Vector3(main.field.center(-9.0), 0, 9.0), 0.0)
		return c.phase == Contest.Phase.OVER, 185.0)
	var rows_: Array = c.result.rows.filter(func(d: Dictionary) -> bool: return not d.you)
	print("  NIVÅ %s %s: %s" % [main.course.id, Contest.LEVELS[Contest.level()].name, ", ".join(rows_.map(func(d: Dictionary) -> String: return "%s %d" % [d.name, d.score]))])
	print("    ", ", ".join(main.rivals.list.map(func(r: Rival) -> String: return "%s combo %d fall %d" % [r.info.name, r.longest, r.bails])))
	walls.sort(); print("     hinder ", walls)
	print("     fall ", why, " combolängder ", ends)
	check(rows_.all(func(d: Dictionary) -> bool: return d.score > 0), "alla tar poäng")
