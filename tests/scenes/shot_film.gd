extends TestHarness
## Filmaren och spöket. film:hopp, film:rail, film:gata, film:berg = åk, starta filmen, se den. film:meny = raden i pausen. film:spok = eget spöke.
## Med _bild efter namnet sparas stillbilder, annars är det tänkt för --write-movie. Skriver ut bildnumren att klippa vid.

var names: Array[String] = []
var still := false

func before() -> void:
	still = part.ends_with("_bild"); part = part.trim_suffix("_bild")
	main.course_id = {"gata": "street", "gatrail": "street", "berg": "berget"}.get(part, "hill")
	Game.data.goofy = true
	Game.data.look = Looks.DEFAULT.merged({"under": 21, "jacket": 9, "pants": 9, "hat": 13, "board": 19}, true)


func run() -> void:
	main.panel.visible = false
	main.session.tracker.trick_landed.connect(func(t: Dictionary) -> void: names.append("%s %d" % [t.name, t.points]))
	rider.bailed.connect(func(c: String) -> void: print("  föll: ", c, " vid ", rider.global_position))
	rider.landed.connect(func(q: int, i: float) -> void: print("  landade %d %.1f vid %s luft %.2f snurr %.1f" % [q, i, rider.global_position, rider.air_time, rider.spin]))
	match part:
		"meny":
			await _jump(stora.s0 - 14.0, stora.x, 5.0 - stora.lip, 21.0, Vector2(1, 0), 1.75, Vector2(1, 0))
			main.menu.open_pause(2); await secs(1.0); await shot("film_meny"); return
		"hopp": await _jump(stora.s0 - 14.0, stora.x, 5.0 - stora.lip, 21.0, Vector2(1, 0), 1.75, Vector2(1, 0))
		"flip": await _jump(stora.s0 - 14.0, stora.x, 5.0 - stora.lip, 21.0, Vector2(0, 1), 0.9, Vector2(-1, 0))
		"rail": await _rail(langa - 16.0, 0, 13.0)
		"gata": await _jump(372, -2.5, -385.5, 17.0, Vector2(-1, 0), 1.2, Vector2(0, 1))
		"gatrail": await _town()
		"berg": await _jump(1194, -4, -1214.0, 24.0, Vector2(-1, 0), 1.5, Vector2(0, -1))
	print("  trick: ", names, "  klipp: ", main.film.clip.get("name", "inget"), " ", main.film.clip.get("points", 0))
	if main.film.clip: await _watch()


func _jump(s: float, x: float, lip: float, v: float, spin: Vector2, time: float, grab: Vector2) -> void:
	await at(s - 14.0, x, v); print("  start bild ", Engine.get_frames_drawn())
	await until(func() -> bool: return rider.global_position.z < lip + 9.0, 6); button(JOY_BUTTON_A, true)
	await until(func() -> bool: return rider.global_position.z < lip or rider.state == RiderBody.State.AIR, 6); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2); left(spin.x, spin.y); right(grab.x, grab.y)
	await secs(time * 0.7); left(0); await secs(time * 0.2); right(0)
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4); await secs(2.4)


func _rail(s: float, x: float, v: float) -> void:
	await at(s, x, v); print("  start bild ", Engine.get_frames_drawn())
	await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.5)
	await _hold(0.25); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
	await _hold(9.0); await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await secs(1.5)


## En hel linje på gatan tills något värt film har hänt på ett räcke
func _town() -> void:
	var line: Array = (load("res://tests/test_street.gd") as GDScript).get_script_constant_map().LINES["hard"]
	var bot := RideBot.new(self)
	for p: Array in line[0]: bot.way.append(Vector2(p[0], p[1]))
	bot.jumps.assign(line[1]); main.session.restart_top()
	rider.grind_ended.connect(func(_a: Variant = null, _b: Variant = null) -> void: if main.film._chain: main.film._chain.points = 500; main.film._chain.rail = true; main.film._chain.name = "50-50") # vilket räcke som helst duger här
	var n := 0
	while n < 120 * 60 and not (main.film.clip and main.film.clip.tape): n += 1; await bot.drive()
	neutral()


func _hold(time: float) -> void:
	var n := 0
	while rider.state == RiderBody.State.GRIND and n < time * 120:
		n += 1; var g := rider.grind
		left(clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1, 1)); await ticks(1)
	left(0)


func _watch() -> void:
	if part == "gatrail": main.film.clip.points = names[0].get_slice(" ", names[0].get_slice_count(" ") - 1).to_int() # den riktiga poängen
	var t0 := Time.get_ticks_usec()
	main.film.start()
	print("  film från bild %d, %.1f s, start tog %.1f ms, klipp: %s" % [Engine.get_frames_drawn(), main.film.plan.length(), (Time.get_ticks_usec() - t0) / 1000.0, main.film.plan.shots.map(func(s: FilmPlan.Shot) -> String: return "%s sida %d skymd %.2f fylld %.2f %s" % [s.kind, s.side, s.bad, s.full, s.spot - rider.global_position])])
	var n := 0; var k := 0
	while main.film.on and n < 3000:
		await get_tree().process_frame
		n += 1
		if still and n % 36 == 20: await shot("film_%s_%02d" % [part, k]); k += 1
	print("  film slut bild ", Engine.get_frames_drawn())
	await secs(1.0); print("  klart bild ", Engine.get_frames_drawn())
