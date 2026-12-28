extends TestHarness
## Tid på dygnet och pannlampan. dygn:natt (The Hill på natten), dygn:gata, dygn:svart, dygn:lampa, dygn:meny

func before() -> void:
	if part == "natt": Game.data.hours = {"hill": "night"}
	if part == "svart": Game.data.hours = {"berget": "black"}; main.course_id = "berget"
	if part == "gata": main.course_id = "street"; Game.data.hours = {"street": "day"}


func run() -> void:
	match part:
		"natt": await _natt()
		"gata":
			check(Atmosphere.city and Atmosphere.night and main.atmo.look.sky_night == 1.0 and main.atmo.look.get("sky_wild", 0.0) == 0.0, "gatan är alltid natt med staden kvar")
			check(not main.menu.front.posters.any(func(p: Poster) -> bool: return p.id == "street" and p.has_hours()), "gatans affisch har ingen tid att välja")
		"lampa": await _lampa()
		"svart":
			check(Atmosphere.night and main.atmo.env.fog_depth_end < 100.0 and main.atmo.env.fog_density == 1.0, "mörkret slukar allt inom hundra meter")
			check(main.lamp.lamp.spot_range > 90.0, "lampan når längre här")
			var all: Dictionary = main.atmo.look; check(all.sun_energy + all.env_ambient_light_energy < 0.06, "nästan inget ljus utan lampa")
			for q in 3: main.atmo.set_quality(q); check(main.atmo.env.fog_enabled, "dimman finns på " + Atmosphere.QUALITY[q].name)
		"meny": await _meny()


func _natt() -> void:
	check(Atmosphere.night and not Atmosphere.city and main.atmo.look.sky_wild == 1.0, "natt på backen, med bergen kvar")
	check((main.atmo.sky.get_shader_parameter("moon_dir") as Vector3).distance_to(main.atmo.sun.global_basis.z) < 0.01, "månen står där ljuset kommer ifrån")
	var day: Dictionary = Atmosphere.BASE.merged(Atmosphere.LOOKS[Atmosphere.DEFAULT], true)
	for id: String in Atmosphere.LOOKS:
		main.atmo.set_look(id)
		if main.atmo.look.sun_energy > 0.6: check(false, "natten försvinner med looken " + id)
	check(Atmosphere.HOURS.day.look.is_empty() and Atmosphere.HOURS.day.at == Atmosphere.SUN and day.sun_energy == 2.0, "dagen är oförändrad")
	Game.data.hours = {"hill": "lunch"}; check(Atmosphere.hour_of("hill") == "day", "okänd tid i sparfilen blir dag")
	Game.data.hours = []; check(Atmosphere.hour_of("hill") == "day", "trasig sparfil blir dag")


func _lampa() -> void:
	var l: Headlamp = main.lamp
	check(not l.visible, "släckt från början")
	await at(200, main.field.center(200), 14.0); await secs(0.5)
	button(JOY_BUTTON_DPAD_LEFT, true); await ticks(3); button(JOY_BUTTON_DPAD_LEFT, false); await ticks(30)
	check(l.visible and l.lamp.is_visible_in_tree() and Game.data.lamp, "styrkors vänster tänder")
	check((-l.lamp.global_basis.z).dot(rider.velocity.normalized()) > 0.8, "ljuset pekar dit hen åker (%.2f)" % (-l.lamp.global_basis.z).dot(rider.velocity.normalized()))
	var worst := 0.0; var bad := ""
	for h in Looks.ITEMS.hat.size(): # sitter på huvudet på alla mössor och med alla goggles
		for g in 3:
			Game.data.look = Looks.DEFAULT.merged({"hat": h, "goggles": g}, true); main.vis.apply_look(Game.data.look); l.fit()
			var p: Vector3 = main.vis.skel.get_bone_global_rest(l.bone_idx) * l._box.position; var d := Vector2(p.x + 0.015, p.z).length()
			if d < 0.08 or d > 0.19 or p.y < 1.62 or p.y > 1.80: bad += " %s/%d (%.2f, %.2f)" % [Looks.item("hat", Game.data.look).name, g, d, p.y]
			worst = maxf(worst, d)
	check(bad == "", "sitter på alla mössor, längst ut %.3f m%s" % [worst, bad])
	button(JOY_BUTTON_DPAD_LEFT, true); await ticks(3); button(JOY_BUTTON_DPAD_LEFT, false); await ticks(3)
	check(not l.visible and not Game.data.lamp, "och släcker")


func _meny() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var m: Menu = main.menu; var f := m.front; var trips: Array[String] = []
	f.open(); await _calm(f); f.choose("ride"); await _calm(f)
	f.reload = func() -> void: trips.append(Atmosphere.hour_of(Game.data.course))
	var p: Poster = get_viewport().gui_get_focus_owner()
	check(p.id == "hill" and p.hour == "day", "börjar på dagen")
	button(JOY_BUTTON_DPAD_DOWN, true); await _wait(0.06); button(JOY_BUTTON_DPAD_DOWN, false); await _wait(0.1)
	check(p.hour == "fog" and get_viewport().gui_get_focus_owner() == p, "styrkors ner byter till dimma (%s)" % p.hour)
	check((Game.data.hours as Dictionary).is_empty(), "sparas inte förrän man åker")
	for i in Atmosphere.HOURS.size() - 1: f.pick_hour(1)
	check(p.hour == "day", "går runt")
	f.pick_hour(-1); check(p.hour == "morning", "och bakåt")
	f.drop_in("hill"); await _wait(2.5)
	check(trips == ["morning"], "samma bana med ny tid byggs om (%s)" % str(trips))


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _calm(f: FrontMenu) -> void:
	await _wait(0.3)
	for i in 100:
		if not f.busy: break
		await _wait(0.05)
