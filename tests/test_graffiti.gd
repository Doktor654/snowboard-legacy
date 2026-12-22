extends TestHarness
## Graffitispåren: kommer med combon, slutar med den och går att stänga av

func painted() -> int:
	return main.terrain.paints.filter(func(p: PaintMap) -> bool: return p.size == PaintMap.RES).size()

func add(n: int) -> void:
	for i in n: main.session.tracker._add({"kind": "air", "name": "T%d" % i, "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})

func run() -> void:
	var g: Graffiti = main.graffiti; var t: TrickTracker = main.session.tracker
	check(Graffiti.PALETTE.size() == Looks.ITEMS.board.size(), "varje bräda har egna färger")
	await at(60, 0, 12.0); add(1); await secs(0.5)
	check(g.level == 0.0 and painted() == 0, "ett trick ger ingen färg")
	add(1); await secs(0.6)
	check(g.level > 1.8 and painted() > 0, "två tricks ger färg (%.1f)" % g.level)
	t.combo_left = 9.0; add(3); await secs(0.6)
	check(g.level > 4.5, "fler tricks ger mer färg (%.1f)" % g.level)
	button(JOY_BUTTON_A, true); await secs(0.3); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 1.0); await ticks(3)
	check(g._last.is_empty(), "ingen färg i luften")
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3.0); await secs(0.1)
	t.bank(); await secs(1.0)
	check(g.level == 0.0 and g._last.is_empty(), "slut på combon, slut på färgen")
	add(4); await secs(0.4); g.enable(false); await secs(0.1)
	check(g.level == 0.0 and g._last.is_empty() and main.terrain._mats[0].get_shader_parameter("paint") == 0.0, "av i inställningarna tar bort färgen direkt")
	g.enable(true); await secs(0.4)
	check(g.level > 1.0 and main.terrain._mats[0].get_shader_parameter("paint") == 1.0, "på igen fungerar mitt i åket")
	await at(60, 0, 12.0)
	check(g.level == 0.0, "omstart börjar utan färg")
	main.menu.open_pause(); main.menu._settings()
	var b: Button = null
	for c in main.menu._list.get_children(): if c is Button and "Graffiti" in c.text: b = c
	check(b != null and "On" in b.text, "knappen finns i Settings (%s)" % (b.text.replace("\n", " ") if b else "-"))
	main.menu.close()
