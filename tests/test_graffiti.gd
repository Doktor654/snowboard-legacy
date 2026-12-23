extends TestHarness
## Graffitispåren: kommer först på en riktigt lång combo, försvinner efter en stund och går att stänga av

func add(n: int) -> void:
	for i in n: main.session.tracker._add({"kind": "air", "name": "T%d" % i, "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})
	main.session.tracker.combo_left = 9.0

func run() -> void:
	var g: Graffiti = main.graffiti; var t: TrickTracker = main.session.tracker
	check(Graffiti.PALETTE.size() == Looks.ITEMS.board.size(), "varje bräda har egna färger")
	check(range(Looks.ITEMS.board.size()).all(func(i: int) -> bool: return ResourceLoader.exists(Graffiti.sheet(i))) and Graffiti.SHEETS.keys().all(func(i: int) -> bool: return i < Looks.ITEMS.board.size()), "varje bräda har ett ark med motiv")
	await at(60, 0, 12.0); add(4); await secs(0.5)
	check(g.stage == -1 and g.bits.is_empty() and not g._drops.emitting, "fyra tricks ger ingen färg")
	add(1); await secs(0.5)
	check(g.stage == 0 and g.bits.size() > 1 and g._drops.emitting, "fem tricks ger färg (%d bitar)" % g.bits.size())
	check((g.mat.get_shader_parameter("art") as Texture2D).resource_path == Graffiti.sheet(Game.data.look.board), "rätt ark ligger i färgen")
	Game.data.look.board = 19; await secs(0.3)
	check((g.mat.get_shader_parameter("art") as Texture2D).resource_path == Graffiti.sheet(19) and g._wait == "", "brädbyte byter motiv")
	Game.data.look.board = 0; await secs(0.1)
	var steps: Array[int] = []
	for i in 2: add(2); await secs(0.2); steps.append(g.stage)
	check(steps == [1, 2], "sju och nio tricks ger nya motiv %s" % [steps])
	button(JOY_BUTTON_A, true); await secs(0.3); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 1.0); await ticks(3)
	check(g._pts.is_empty() and rider.state == RiderBody.State.AIR, "ingen färg i luften")
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3.0); await secs(0.1)
	t.bank(); await secs(0.2)
	check(g.stage == -1 and g._pts.is_empty() and g.bits.size() > 0, "slut på combon: slutar måla, men färgen ligger kvar en stund")
	await secs(rider.t.graffiti_life + rider.t.graffiti_fade + 0.5)
	check(g.bits.is_empty() and g.get_child_count() == 3, "sen är all färg borta")
	await at(60, 0, 12.0); add(6); await secs(0.4); g.enable(false); await secs(0.1)
	check(g.stage == -1 and g.bits.is_empty(), "av i inställningarna tar bort färgen direkt")
	g.enable(true); await secs(0.3)
	check(g.stage == 0 and g.bits.size() > 0, "på igen fungerar mitt i åket")
	await at(60, 0, 12.0)
	check(g.stage == -1, "omstart börjar utan färg")
	main.menu.open_pause(); main.menu._settings()
	var b: Button = null
	for c in main.menu._list.get_children(): if c is Button and "Graffiti" in c.text: b = c
	check(b != null and "On" in b.text, "knappen finns i Settings (%s)" % (b.text.replace("\n", " ") if b else "-"))
	main.menu.close()
