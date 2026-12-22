extends TestHarness
## Hela menyn med bara handkontroll

func tap(b: JoyButton) -> void:
	button(b, true); await wait(0.06); button(b, false); await wait(0.06)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func focus() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return (f as Button).text if f is Button else "inget"

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var m: Menu = main.menu
	await at(120, 0, 10.0); await secs(0.5)
	await tap(JOY_BUTTON_START)
	check(get_tree().paused and focus() == "Keep riding", "Start pausar (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus() == "Locker", "styrkors flyttar (%s)" % focus())
	await tap(JOY_BUTTON_A); await wait(0.1)
	check(focus().begins_with("Face"), "garderoben öppnas (%s)" % focus())
	await tap(JOY_BUTTON_RIGHT_SHOULDER); await wait(0.1); await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus().begins_with("Jacket"), "RB byter flik (%s)" % focus())
	var before: int = Game.data.look.jacket
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(int(Game.data.look.jacket) != before, "byter jacka (%s)" % focus().replace("\n", " "))
	await tap(JOY_BUTTON_B)
	check(get_tree().paused and focus() == "Locker", "B backar till raden man kom från (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A); await wait(0.1)
	var g: bool = Game.data.goofy
	await tap(JOY_BUTTON_A)
	check(Game.data.goofy != g, "stance byts (%s)" % focus())
	await tap(JOY_BUTTON_START); await wait(0.1)
	check(not get_tree().paused, "Start stänger")
	await tap(JOY_BUTTON_START); await tap(JOY_BUTTON_A); await secs(0.1)
	check(not get_tree().paused and rider.state == RiderBody.State.GROUND, "A i menyn blir ingen ollie")
	await tap(JOY_BUTTON_START); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await secs(0.1)
	check(rider.waiting and -rider.global_position.z < 20.0, "omstart från toppen")
	m.open_pause(); axis(JOY_AXIS_LEFT_Y, 1.0); await wait(0.1); axis(JOY_AXIS_LEFT_Y, 0.0); await wait(0.1)
	check(focus() == "Back to the top", "spaken flyttar (%s)" % focus())
	m.close()
	await steps(m)
	await locker(m)
	await keys(m)
	await pads(m)
	await finished(m)


var hits: Array[float] = [] ## tid för varje steg menyn tar
var clock := 0.0

func _process(dt: float) -> void:
	clock += dt

func count() -> int:
	var n := hits.size(); hits.clear(); return n

## Skickar en ny spakhändelse varje bild, som en riktig spak
func wiggle(a: JoyAxis, lo: float, hi: float, s: float) -> void:
	var end := clock + s
	while clock < end:
		axis(a, randf_range(lo, hi)); axis(JOY_AXIS_LEFT_X if a == JOY_AXIS_LEFT_Y else JOY_AXIS_LEFT_Y, randf_range(-0.15, 0.15))
		await get_tree().process_frame

func steps(m: Menu) -> void:
	m.nav.stepped.connect(func(_d: Vector2i, _r: bool) -> void: hits.append(clock))
	m.open_pause(); await wait(0.1)
	button(JOY_BUTTON_DPAD_DOWN, true); await wait(0.3); button(JOY_BUTTON_DPAD_DOWN, false); await wait(0.5)
	check(count() == 1 and focus() == "Back to the top", "ett tryck på 0,3 s är ett steg (%s)" % focus())
	for i in 3: await tap(JOY_BUTTON_DPAD_DOWN)
	check(count() == 3 and focus() == "Settings", "tre snabba tryck är tre steg (%s)" % focus())
	button(JOY_BUTTON_DPAD_UP, true); button(JOY_BUTTON_DPAD_UP, false); await wait(0.1)
	check(count() == 1 and focus() == "Locker", "tryck och släpp i samma bild räknas en gång (%s)" % focus())
	# håll inne: styrkors och spak med samma takt
	for src: String in ["styrkors", "spak"]:
		var t0 := clock
		if src == "spak":
			await wiggle(JOY_AXIS_LEFT_Y, 0.7, 1.0, 2.4); left(0)
		else:
			button(JOY_BUTTON_DPAD_DOWN, true); await wait(2.4); button(JOY_BUTTON_DPAD_DOWN, false)
		await wait(0.3)
		var h := hits.duplicate(); hits.clear()
		var gap: float = h[1] - h[0]
		var rate: float = (h.size() - 2) / (h[-1] - h[1])
		check(h[0] - t0 < 0.05 and absf(gap - 0.4) < 0.03, "%s: första steget direkt, nästa efter %.2f s" % [src, gap])
		check(absf(rate - 6.0) < 0.3 and h.size() in [13, 14], "%s: sedan %.1f steg per sekund (%d steg på 2,4 s)" % [src, rate, h.size()])
	check(focus() == "Quit", "stannar på sista raden (%s)" % focus())
	# spakens dödzon
	await wiggle(JOY_AXIS_LEFT_Y, -0.55, 0.55, 1.0)
	check(count() == 0, "skakig spak under tröskeln ger inga steg")
	await wiggle(JOY_AXIS_LEFT_Y, 0.45, 0.75, 0.35)
	check(count() == 1, "brus kring tröskeln under ett tryck ger ett steg")
	await wiggle(JOY_AXIS_LEFT_Y, -0.3, 0.55, 0.6); left(0); await wait(0.05)
	check(count() == 0, "brus när spaken släpps ger inga steg")
	for v: float in [0.3, 0.9, 1.0, 0.8, 0.3, 0.0]: axis(JOY_AXIS_LEFT_Y, v)
	await wait(0.1)
	check(count() == 1, "snabb knyck inom en bild är ett steg")
	left(0, 1); await wait(0.1); count()
	for v: float in [0.9, 0.7, 0.3, -0.2, 0.0]: axis(JOY_AXIS_LEFT_Y, v)
	await wait(0.2)
	check(count() == 0, "spaken som fjädrar tillbaka ger inget steg")
	left(0.7, 0.75); await wait(0.1); left(0.75, 0.7); await wait(0.1); left(0.0); await wait(0.05)
	check(count() == 1, "på snedden blir det en riktning")
	# två enheter för samma kontroll (Steam skapar ibland en extra)
	for d in 2:
		var e := InputEventJoypadButton.new(); e.device = d; e.button_index = JOY_BUTTON_DPAD_UP; e.pressed = true; Input.parse_input_event(e)
	await wait(0.05)
	for d in 2:
		var e := InputEventJoypadButton.new(); e.device = d; e.button_index = JOY_BUTTON_DPAD_UP; Input.parse_input_event(e)
	await wait(0.05)
	check(count() == 1, "samma tryck från två enheter är ett steg")
	button(JOY_BUTTON_DPAD_UP, true); await wait(0.02)
	m.nav.tick(0.7); m.nav.tick(0.7); await wait(0.02); button(JOY_BUTTON_DPAD_UP, false); await wait(0.05)
	check(count() == 1, "bildhack ger inga extra steg")
	m.close()
	left(0, 1); await wait(0.1); m.open_pause(); await wiggle(JOY_AXIS_LEFT_Y, 0.8, 1.0, 1.0)
	check(count() == 0 and focus() == "Keep riding", "spak som redan hålls när menyn öppnas flyttar inte")
	left(0); await wait(0.1); left(0, 1); await wait(0.1); left(0); await wait(0.1)
	check(count() == 1, "efter att den släppts fungerar den igen")
	m.close()

func locker(m: Menu) -> void:
	m.open_pause(3); await wait(0.1)
	await tap(JOY_BUTTON_A); await wait(0.1)
	check(m._sub == "locker" and m._tab == 0, "A öppnar garderoben")
	var seen: Array[int] = []
	for i in 5: await tap(JOY_BUTTON_RIGHT_SHOULDER); seen.append(m._tab)
	check(seen == [1, 2, 3, 0, 1], "RB byter en kategori per tryck %s" % [seen])
	await tap(JOY_BUTTON_LEFT_SHOULDER); await tap(JOY_BUTTON_LEFT_SHOULDER)
	check(m._tab == 3 and focus().begins_with("Board"), "LB går åt andra hållet")
	button(JOY_BUTTON_LEFT_SHOULDER, true); await wait(1.0); button(JOY_BUTTON_LEFT_SHOULDER, false); await wait(0.05)
	check(m._tab == 2 and focus().begins_with("Hat"), "LB inne i en sekund är en kategori")
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	# ett långt spaktryck med en händelse per bild: förr blev varje händelse ett steg
	Game.data.look.board = 0; m._locker_tab(3); await wait(0.05); count()
	await wiggle(JOY_AXIS_LEFT_X, 0.65, 1.0, 0.35); left(0); await wait(0.1)
	check(Game.data.look.board == 1 and count() == 1, "långt spaktryck byter bräda en gång (%s)" % focus().replace("\n", " "))
	check(m._name.title.text == Looks.ITEMS.board[1].name and m._name.sub.text == "Board", "namnet visas vid förhandsvisningen (%s)" % m._name.title.text)
	button(JOY_BUTTON_DPAD_LEFT, true); await wait(0.1); button(JOY_BUTTON_DPAD_LEFT, false); await wait(0.05)
	check(Game.data.look.board == 0, "vänster går ett steg tillbaka")
	button(JOY_BUTTON_A, true); await wait(0.8); button(JOY_BUTTON_A, false); await wait(0.1)
	check(Game.data.look.board == 0 and focus().begins_with("Board"), "A behåller det som visas")
	# höger spak vrider, vänster spak och steg påverkas inte
	count()
	var turn := func(x: float, y: float) -> float:
		right(x, y); await wait(0.05)
		var a := m._model.rotation.y; await wait(0.5)
		return angle_difference(a, m._model.rotation.y)
	var hi: float = await turn.call(1, 0)
	var lo: float = await turn.call(-1, 0)
	var half: float = await turn.call(0.5, 0)
	var idle: float = await turn.call(0.15, 0.9)
	right(0)
	check(hi > 1.0 and lo < -1.0 and half > 0.4 and half < hi * 0.7, "höger spak vrider åt båda håll (%.2f, %.2f, halvt %.2f rad)" % [hi, lo, half])
	check(absf(idle) < 0.2, "höger spak i dödzonen vrider inte (%.2f rad)" % idle)
	check(count() == 0 and focus().begins_with("Board"), "höger spak flyttar inte markeringen")
	await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus() == "Done", "Done nås (%s)" % focus())
	await tap(JOY_BUTTON_A); await wait(0.05)
	check(m._sub == "" and focus() == "Locker", "Done går tillbaka (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await wait(0.05)
	var g: bool = Game.data.goofy
	button(JOY_BUTTON_DPAD_RIGHT, true); await wait(1.5); button(JOY_BUTTON_DPAD_RIGHT, false); await wait(0.05)
	check(Game.data.goofy != g, "av/på fladdrar inte när man håller inne")
	Game.data.goofy = g; Game.data.music = 0.0
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_RIGHT); await tap(JOY_BUTTON_DPAD_RIGHT)
	check(is_equal_approx(Game.data.music, 0.2), "två tryck är två volymsteg (%.1f)" % Game.data.music)
	for i in 3: await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus().contains("Look") and focus().contains("Punchy") and main.atmo.look.name == "Punchy", "looken är Punchy från start (%s)" % focus())
	var a: Atmosphere = main.atmo
	await tap(JOY_BUTTON_DPAD_RIGHT)
	var pm: ShaderMaterial = a.post.material
	Game.data.grain = 1.0; a.set_grain(1.0)
	var fog := a.env.fog_light_color; var g0: float = pm.get_shader_parameter("grain")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(Game.data.picture == "clean" and focus().contains("Clean") and a.env.fog_light_color != fog and pm.get_shader_parameter("grain") == 0.0, "höger byter look direkt (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_RIGHT)
	check(focus().begins_with("Grain") and pm.get_shader_parameter("grain") > 0.0, "korn går att lägga på en look utan korn (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_LEFT); await tap(JOY_BUTTON_DPAD_UP); await tap(JOY_BUTTON_DPAD_LEFT)
	check(Game.data.picture == "classic" and a.env.fog_light_color == fog and is_equal_approx(pm.get_shader_parameter("grain"), g0), "vänster går tillbaka till samma bild (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_LEFT); await tap(JOY_BUTTON_DPAD_RIGHT)
	check(Game.data.picture == "classic", "listan går runt")
	a.set_look("finns inte")
	check(a.look.name == "Punchy", "okänd look i sparfilen ger Punchy")
	await tap(JOY_BUTTON_B)
	check(get_tree().paused and focus() == "Settings", "B till pausmenyn (%s)" % focus())
	await tap(JOY_BUTTON_B)
	check(not get_tree().paused, "B igen stänger")

func key(k: Key, echo := false) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = down; e.echo = echo and down; Input.parse_input_event(e)
		await wait(0.03)

func mouse(p: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new(); e.position = p; e.global_position = p; e.relative = rel
	get_viewport().push_input(e, true)

func click(p: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new(); e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		get_viewport().push_input(e, true); await wait(0.03)

func keys(m: Menu) -> void:
	m.open_pause(); await wait(0.1)
	await key(KEY_DOWN); await key(KEY_DOWN); await key(KEY_DOWN)
	check(focus() == "Locker", "piltangenter (%s)" % focus())
	await key(KEY_ENTER); await wait(0.1)
	check(m._sub == "locker", "Enter öppnar")
	Game.data.look.face = 0; m._locker_tab(0); await wait(0.05)
	await key(KEY_RIGHT); await key(KEY_RIGHT); await key(KEY_LEFT); await key(KEY_ENTER)
	check(Game.data.look.face == 2, "pilar och Enter bläddrar som förr (%d)" % Game.data.look.face)
	var skin: Control = m._list.get_child(2)
	var at_ := skin.get_global_rect().get_center()
	mouse(at_, Vector2.ZERO); await wait(0.05)
	check(focus().begins_with("Face"), "en stilla pekare tar inte markeringen")
	mouse(at_, Vector2(3, 0)); await wait(0.05)
	check(focus().begins_with("Skin"), "musen markerar när den rör sig")
	var s: int = Game.data.look.skin
	await click(at_)
	check(Game.data.look.skin == s + 1, "klick bläddrar som förr")
	await key(KEY_ESCAPE)
	check(not get_tree().paused, "Esc stänger som förr")
	m.close()

## Knapparnas namn för PlayStation och Xbox
func pads(m: Menu) -> void:
	check(Pad.kind_of("PS4 Controller", {}) == "ps4" and Pad.kind_of("Wireless Controller", {"vendor_id": 1356}) == "ps4" and Pad.kind_of("DualSense Wireless Controller", {}) == "ps5", "känner igen PlayStation-kontroller")
	check(Pad.kind_of("Xbox 360 Controller", {"vendor_id": 1118}) == "xbox" and Pad.kind_of("", {}) == "xbox", "allt annat är Xbox")
	m.open_pause()
	var says := func() -> String: return " ".join(get_tree().get_nodes_in_group("pad_text").map(func(l: Label) -> String: return l.text))
	check("press A to" in says.call() and "RT / LT" in says.call(), "Xbox-namn från början")
	Pad.use(get_tree(), "ps4"); var t: String = says.call()
	check("press Cross to" in t and "R2 / L2" in t and "Share" in t and "Options / F1" in t and not "{" in t, "PS4-namn direkt när kontrollen byts")
	Pad.use(get_tree(), "xbox"); check("press A to" in says.call(), "och tillbaka")
	m.close()

func finished(m: Menu) -> void:
	main.session.time = 52.3; main.session._finish()
	await wait(2.0)
	check(focus() == "Back to the top" and title(m) == "Bottom of the hill", "resultatet visas (%s)" % title(m))
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await wait(0.05)
	check(title(m) == "Locker", "garderoben från resultatet")
	await tap(JOY_BUTTON_B)
	check(focus() == "Locker" and title(m) == "Bottom of the hill", "B går tillbaka till resultatet (%s)" % title(m))
	m.close()

func title(m: Menu) -> String:
	return (m._page.get_child(0).get_child(0) as Label).text
