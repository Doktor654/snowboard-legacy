extends TestHarness
## Hela menyn med bara handkontroll

func before() -> void:
	if part == "street": main.course_id = "street"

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
	if part == "front":
		await front(m)
		return
	if part == "street": # nattens ljus och tåget finns bara här
		await untouched(m)
		return
	if part in ["banor", "banor_kb"]:
		await courses(part == "banor_kb")
		return
	await at(120, 0, 10.0); await secs(0.5)
	await tap(JOY_BUTTON_START)
	check(get_tree().paused and focus() == "Keep riding", "Start pausar (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus() == "Locker", "styrkors flyttar (%s)" % focus())
	await tap(JOY_BUTTON_A); await calm(m.front)
	check(focus().begins_with("Face"), "garderoben öppnas (%s)" % focus())
	await tap(JOY_BUTTON_RIGHT_SHOULDER); await wait(0.1); await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus().begins_with("Jacket"), "RB byter flik (%s)" % focus())
	var before: int = Game.data.look.jacket
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(int(Game.data.look.jacket) != before, "byter jacka (%s)" % focus().replace("\n", " "))
	await tap(JOY_BUTTON_B); await calm(m.front)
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
	await untouched(m)
	await keys(m)
	await fits(m)
	await tape(m)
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
	await tap(JOY_BUTTON_A); await calm(m.front)
	check(m._sub == "locker" and m._tab == 0, "A öppnar garderoben")
	var seen: Array[int] = []
	for i in 5: await tap(JOY_BUTTON_RIGHT_SHOULDER); seen.append(m._tab)
	check(seen == [1, 2, 3, 4, 0], "RB byter en kategori per tryck %s" % [seen])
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
	await tap(JOY_BUTTON_A); await calm(m.front)
	check(m._sub == "" and focus() == "Locker", "Done går tillbaka (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await wait(0.05)
	var g: bool = Game.data.goofy
	button(JOY_BUTTON_DPAD_RIGHT, true); await wait(1.5); button(JOY_BUTTON_DPAD_RIGHT, false); await wait(0.05)
	check(Game.data.goofy != g, "av/på fladdrar inte när man håller inne")
	Game.data.goofy = g; Game.data.music = 0.0
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_RIGHT); await tap(JOY_BUTTON_DPAD_RIGHT)
	check(is_equal_approx(Game.data.music, 0.2), "två tryck är två volymsteg (%.1f)" % Game.data.music)
	for i in 3: await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_DPAD_LEFT)
	check(focus().contains("Graphics") and focus().contains("Medium") and get_viewport().msaa_3d == Viewport.MSAA_2X, "grafikläget byts direkt (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_RIGHT); await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(focus().contains("Headlamp") and main.lamp.visible, "pannlampan tänds härifrån (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_RIGHT); check(not main.lamp.visible, "och släcks"); await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus().contains("Show FPS") and not main.fps.visible, "fps syns inte från början (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_RIGHT)
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 700: await get_tree().process_frame # räknas i riktig tid
	check(main.fps.visible and main.fps.label.text.to_int() > 0, "Show FPS visar siffran, även i pausen (%s)" % main.fps.label.text)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(not main.fps.visible and not Game.data.show_fps, "och går att stänga av")
	await tap(JOY_BUTTON_DPAD_DOWN)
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

## Garderoben från pausen lånar banan. Åket ska stå exakt där det stod, även mitt i luften med en combo på gång.
func run_state() -> Dictionary:
	var tr: TrickTracker = main.session.tracker; var grey: Variant = (main.atmo.post.material as ShaderMaterial).get_shader_parameter("numb")
	return {"plats": rider.global_transform, "fart": rider.velocity, "läge": rider.state, "luft": rider.air_time, "vrid": rider.cur_q, "tid": main.session.time,
		"poäng": tr.total, "combo": tr.combo_points, "combotid": tr.combo_left, "tricks": tr.combo.size(), "markör": main.session.marker.duplicate(),
		"andra": main.rivals.list.map(func(r: Rival) -> Array: return [r.global_transform, r.velocity, r.score(), r.state]), "syns": [main.vis.visible, main.rivals.visible],
		"kamera": [main.cam.global_transform, main.cam.fov, main.cam.current], "ljus": main.comic.mat.get_shader_parameter("sun_dir"), "tusch": [main.comic.vis, main.comic.mat.get_shader_parameter("crew_n")],
		"grå": grey if grey else 0.0, "scen": main.comic.scenery.process_mode, "tåg": [main.scenery.town.train_t, main.scenery.town.train_wait, main.scenery.town.train.position, main.scenery.town.train.visible] if main.scenery is Street else []}

func untouched(m: Menu) -> void:
	main.rivals.start(5)
	for crash: bool in [false, true]:
		await at(300, main.field.center(300.0), 13.0); main.rivals.spread(); await secs(0.4)
		main.session.set_marker()
		rider.global_position.y += 3.0; rider.velocity.y = 3.0; rider.state = RiderBody.State.AIR; await secs(0.1)
		main.session.tracker.total = 4321; main.session.tracker.combo.append({"name": "Test", "points": 700}); main.session.tracker.combo_points = 700; main.session.tracker.combo_left = 1.5
		if crash: rider.do_bail("test"); await secs(0.3)
		if main.scenery is Street: main.scenery.town.train_t = 3.0; await secs(0.05)
		await get_tree().process_frame
		m.open_pause(3); await wait(0.05)
		check(main.rivals.list.any(func(r: Rival) -> bool: return r.vis.show_me), "det finns andra åkare i bild att lägga tillbaka")
		var was := run_state(); var frozen := main.get_child_count()
		await tap(JOY_BUTTON_A); await calm(m.front)
		check(m.front.guest and m.front.stage.cam.current and m._model == m.front.stage.rider and not main.vis.visible and not main.rivals.visible and not main.hud.visible, "garderoben från pausen är huvudmenyns, i banan man är på")
		check((main.atmo.post.material as ShaderMaterial).get_shader_parameter("numb") == 0.0, "full färg i garderoben%s" % (" fast man pausade i en krasch" if crash else ""))
		await tap(JOY_BUTTON_RIGHT_SHOULDER); await tap(JOY_BUTTON_DPAD_RIGHT); right(1); await wait(0.7); right(0)
		await tap(JOY_BUTTON_B)
		check(m.front.busy, "färgen sveper hem")
		await calm(m.front)
		var now := run_state()
		var off := was.keys().filter(func(k: String) -> bool: return was[k] != now[k])
		check(off.is_empty() and m.front.stage == null and main.get_child_count() == frozen, "åket är orört efter garderoben%s %s" % [" mitt i en krasch" if crash else " mitt i luften", off])
		check(get_tree().paused and focus() == "Locker" and not m.front.guest and not main.hud.visible, "och pausen ligger kvar på raden (%s)" % focus())
		await tap(JOY_BUTTON_B)
		check(not get_tree().paused and main.hud.visible and main.cam.current and not m.front.visible and not m._root.visible, "B fortsätter åket direkt")
		var p := rider.global_position; await secs(0.1)
		check(rider.global_position.distance_to(p) > 0.3 and rider.global_position.distance_to(p) < 3.0, "och åkaren far vidare därifrån (%.2f m)" % rider.global_position.distance_to(p))
		neutral()
	main.rivals.stop(); main.session.marker = {}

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
	await key(KEY_ENTER); await calm(m.front)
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
	await key(KEY_ESCAPE); await calm(m.front)
	check(get_tree().paused and m._sub == "" and focus() == "Locker", "Esc går tillbaka till pausen, som det står i knappraden (%s)" % focus())
	await key(KEY_ESCAPE)
	check(not get_tree().paused, "Esc i pausen stänger")
	await key(KEY_ESCAPE); await key(KEY_DOWN); await key(KEY_DOWN); await key(KEY_DOWN); await key(KEY_DOWN); await key(KEY_ENTER); await wait(0.05)
	check(m._sub == "settings" and focus().begins_with("Stance") and "Esc" in hints(m.front), "Enter på Settings (%s)" % focus())
	await key(KEY_ESCAPE)
	check(get_tree().paused and focus() == "Settings", "Esc därifrån går också ett steg i taget (%s)" % focus())
	m.close()

const RIDING: Array[String] = ["Keep riding", "Back to the top", "Go to marker", "Locker", "Settings", "Main menu", "Quit"] ## pausens rader
const TAPED: Array[String] = ["Keep riding", "Back to the top", "Roll the tape", "Go to marker", "Locker", "Settings", "Main menu", "Quit"] ## med ett trick på band
const DONE: Array[String] = ["Back to the top", "Go to marker", "Locker", "Settings", "Main menu", "Quit"] ## i mål

func texts(m: Menu) -> Array[String]:
	var l: Array[String] = []
	for r: PaintRow in m._list.get_children(): l.append(r.text)
	return l

## Med ett trick på band: filmen ligger under Back to the top, och undersidorna hittar tillbaka till sin rad
func tape(m: Menu) -> void:
	main.film.clip = {"name": "Method", "points": 900}
	m.open_pause(); await wait(0.1)
	check(texts(m) == TAPED, "raderna med ett trick på band %s" % [texts(m)])
	for i in 2: await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus() == "Roll the tape", "två steg ner till filmen (%s)" % focus())
	for i in 2: await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A); await calm(m.front); await tap(JOY_BUTTON_B); await calm(m.front)
	check(focus() == "Locker" and texts(m) == TAPED, "garderoben går tillbaka till sin rad (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await wait(0.1); await tap(JOY_BUTTON_B); await wait(0.1)
	check(focus() == "Settings", "och inställningarna till sin (%s)" % focus())
	m.close(); main.film.clip = {}

## Alla rader får plats i fyra bildformat, även när den längsta är vald, och musen når dem
func fits(m: Menu) -> void:
	var before_ := get_window().size
	for size_: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1680, 1050), Vector2i(2560, 1080)]:
		get_window().size = size_; await wait(0.1)
		main.film.clip = {"name": "Method", "points": 900} # den längsta listan
		m.open_pause(1); await wait(0.6)
		var l := m._list; var bar := m._root.size.y - 62.0
		check(texts(m) == TAPED and focus() == "Back to the top", "raderna i ordning, den bredaste vald (%s)" % focus())
		var wide := 0.0
		for r: PaintRow in l.get_children(): wide = maxf(wide, r._big.size.x)
		check(l.position.y > m.front._title.position.y + m.front._title.size.y and l.position.y + l.get_combined_minimum_size().y < bar and l.position.x + wide < m._page.position.x and m._page.position.y + m._page.size.y < bar and m._page.position.x + m._page.size.x < m._root.size.x,
			"%s: rader till %.0f av %.0f, bredaste till %.0f, tavlan från %.0f till %.0f" % [size_, l.position.y + l.size.y, bar, l.position.x + wide, m._page.position.x, m._page.position.y + m._page.size.y])
		m.front.visit("settings"); await wait(0.4)
		check(l.position.y + l.get_combined_minimum_size().y * l.scale.y < bar and l.position.x + l.size.x * l.scale.x < m._page.position.x and m._page.position.y + m._page.size.y < bar, "inställningarna får plats (%.0f av %.0f)" % [l.position.y + l.size.y * l.scale.y, bar])
		m._back(); await wait(0.05); m.close()
	get_window().size = before_; main.film.clip = {}; await wait(0.1)
	m.open_pause(); await wait(0.6)
	check(texts(m) == RIDING, "raderna utan trick på band %s" % [texts(m)])
	var c := (m._list.get_child(4) as Control).get_global_rect().get_center()
	mouse(c, Vector2(3, 0)); await wait(0.4)
	check(focus() == "Settings", "musen väljer rad i pausen (%s)" % focus())
	await click((m._list.get_child(4) as Control).get_global_rect().get_center()); await wait(0.1)
	check(m._sub == "settings", "och ett klick öppnar den")
	await wait(0.4); await click((m.front._hints.get_child(1) as Control).get_global_rect().get_center()); await wait(0.1)
	check(m._sub == "" and get_tree().paused and focus() == "Settings", "klick på Back i knappraden går tillbaka (%s)" % focus())
	await click((m.front._hints.get_child(1) as Control).get_global_rect().get_center()); await wait(0.1)
	check(not get_tree().paused, "och Keep riding där stänger")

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
	main.film.clip = {"name": "Method", "points": 900} # filmen visas aldrig i mål
	main.session.time = 52.3; main.session._finish()
	await wait(2.0)
	check(texts(m) == DONE, "raderna i mål %s" % [texts(m)]); main.film.clip = {}
	check(focus() == "Back to the top" and title(m) == "Bottom of the hill", "resultatet visas (%s)" % title(m))
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await calm(m.front)
	check(m._sub == "locker" and m.front._title.text == "LOCKER" and not m._page.visible, "garderoben från resultatet")
	await tap(JOY_BUTTON_B); await calm(m.front)
	check(focus() == "Locker" and title(m) == "Bottom of the hill", "B går tillbaka till resultatet (%s)" % title(m))
	m.close()
	# alla värden, och New best när det är ett
	var s: Session = main.session
	Game.data.best_score = 100
	for score: int in [5000, 4000]:
		s.restart_top(); await secs(0.1)
		s.time = 83.4; s.bails = 3; s.best_combo = 2750; s.best_trick = {"name": "Indy 360", "points": 910}; s.tracker.total = score
		s._finish(); await wait(2.4)
		var said := " | ".join(m._page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
		check(["1:23.4", "Score", Hud.num(score), "Bails", "3", "Best combo", "2 750", "Best trick", "Indy 360  +910", "Best run", "5 000"].all(func(t: String) -> bool: return t in said) and m.front._title.text == Hud.num(score), "allt om åket står där (%s)" % said)
		check((m._result != null and m._result.visible and m._result.title.text == "New best") == (score == 5000), "New best bara när det är sant (%d)" % score)
		m.close()

func title(m: Menu) -> String:
	return m._page.title.text


# ------------------------------------------------------------------ huvudmenyn (menu:front)

## Väntar ut en övergång
func calm(f: FrontMenu) -> void:
	for i in 400:
		await get_tree().process_frame
		if not f.busy: break
	await wait(0.05)

func hints(f: FrontMenu) -> String:
	return " ".join(f._hints.get_children().map(func(k: KeyHint) -> String: return k.shown()))

func tint(r: RiderVisual) -> Color:
	return r.mats["jacket"].get_shader_parameter("tint")

func front(m: Menu) -> void:
	var f := m.front
	Game.data.look = Looks.DEFAULT.duplicate(); Game.data.best_score = 24850; Game.data.best_score_street = 18200; m.look_changed.emit()
	check(not f.on and not get_tree().paused and main.cam.current, "tester börjar i backen, inte i menyn")
	f.boot(); await calm(f); await wait(0.9)
	check(f.on and get_tree().paused and f.page == "main" and focus() == "RIDE", "spelet startar i huvudmenyn på Ride (%s)" % focus())
	check(f.stage.cam.current and not main.vis.visible and not main.hud.visible and main.comic.vis == f.stage.rider, "menyns kamera och åkare är framme, spelets är undan")
	check(not f.wipe.visible, "färgen har dragits undan")
	var r: MenuRider = f.stage.rider
	check(r.grab_error() < 0.02 and r.foot_error() < 0.02, "handen ligger på brädan (%.3f m) och fötterna på snön (%.3f m)" % [r.grab_error(), r.foot_error()])
	var worst := 0.0; var bad := ""
	for i in 40: # genom hela den lilla rörelsen
		await wait(0.12)
		var rot := r.body_rotations()
		for j: String in JointLimits.JOINTS:
			if j.begins_with("ankle"): continue # räknas mot brädan under fötterna, och den står vid sidan nu
			var e := JointLimits.excess(j, rot[JointLimits.JOINTS[j][0]], rot[JointLimits.JOINTS[j][1]])
			if e > worst: worst = e; bad = j
	check(worst < 6.0, "alla leder håller sig inom vad en kropp klarar (%.1f grader över i %s)" % [worst, bad])
	# kontroll
	var order: Array[String] = []
	for i in 6: await tap(JOY_BUTTON_DPAD_DOWN); order.append(focus())
	check(order == (["CONTEST", "CHALLENGES", "LOCKER", "SETTINGS", "QUIT", "QUIT"] as Array[String]), "styrkors går rad för rad %s" % [order])
	for i in 2: await tap(JOY_BUTTON_DPAD_UP)
	left(0, -1); await wait(0.1); left(0); await wait(0.05)
	check(focus() == "CHALLENGES", "spaken också (%s)" % focus())
	await tap(JOY_BUTTON_B)
	check(f.on and focus() == "QUIT", "B pekar på Quit men stänger inget")
	await tap(JOY_BUTTON_START)
	check(f.on and get_tree().paused, "Start gör inget i huvudmenyn")
	# tangentbord och mus
	await key(KEY_UP); await key(KEY_UP)
	check(focus() == "LOCKER" and KeyHint.keys and "Enter" in hints(f), "piltangenter, och knapparna visar tangenter (%s)" % hints(f))
	await wait(0.4); mouse(f.rows[0].get_global_rect().get_center(), Vector2(3, 0)); await wait(0.05)
	check(focus() == "RIDE", "musen väljer rad (%s)" % focus())
	await wait(0.4); await click(f.rows[0].get_global_rect().get_center()); await calm(f)
	check(f.page == "pick" and focus() == "THE HILL", "klick på Ride öppnar banväljaren på banan man är på (%s)" % focus())
	check(f.posters[0]._best.text == "Best run  24 850" and f.posters[1]._best.text == "Best run  18 200", "varje bana visar sitt eget bästa åk (%s, %s)" % [f.posters[0]._best.text, f.posters[1]._best.text])
	await tap(JOY_BUTTON_DPAD_RIGHT)
	check(focus() == "SLASKKÖPING" and "A" in hints(f).split(" "), "höger väljer nästa affisch (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_RIGHT); check(focus() == "BERGET", "och den tredje (%s)" % focus()); await tap(JOY_BUTTON_DPAD_RIGHT); await key(KEY_LEFT); await key(KEY_LEFT)
	check(focus() == "THE HILL", "vänsterpil tillbaka (%s)" % focus())
	left(1); await wait(0.1); left(0); await wait(0.05)
	check(focus() == "SLASKKÖPING", "spaken byter affisch (%s)" % focus())
	await tap(JOY_BUTTON_B); await calm(f)
	check(f.page == "main" and focus() == "RIDE" and main.course.id == "hill" and f.stage != null, "B går tillbaka utan att byta bana (%s)" % focus())
	# garderoben: samma åkare byter kläder direkt
	for i in 3: await tap(JOY_BUTTON_DPAD_DOWN)
	await tap(JOY_BUTTON_A); await wait(0.1)
	check(f.page == "sub" and m._sub == "locker" and focus().begins_with("Face") and m._model == r, "garderoben klär på åkaren som står där (%s)" % focus().replace("\n", " "))
	await tap(JOY_BUTTON_RIGHT_SHOULDER); await tap(JOY_BUTTON_DPAD_DOWN)
	var was := tint(r)
	button(JOY_BUTTON_DPAD_RIGHT, true); await get_tree().process_frame; await get_tree().process_frame
	var now := tint(r)
	button(JOY_BUTTON_DPAD_RIGHT, false); await wait(0.05)
	check(Game.data.look.jacket == 1 and now != was and tint(main.vis) == now, "jackan byts på en gång, på menyns åkare och i spelet")
	await key(KEY_E)
	check(m._tab == 2, "E byter flik på tangentbordet")
	await key(KEY_Q); await key(KEY_Q); await key(KEY_Q); await key(KEY_Q)
	check(m._tab == 3 and focus().begins_with("Board"), "Q går åt andra hållet, runt förbi ryggen till brädan")
	var deck: MeshInstance3D = r._deck.get_child(0)
	var top := deck.get_surface_override_material(0)
	var pic: Variant = top.get_shader_parameter("tex") if top is ShaderMaterial else null
	await tap(JOY_BUTTON_DPAD_RIGHT); await wait(0.05)
	check(r.parts["Board"].layers == 0 and Game.data.look.board == 1 and deck.get_surface_override_material(0) == r.parts["Board"].get_surface_override_material(0), "brädan i handen är den valda (%s)" % [pic])
	var a := f.stage._spin; right(1); await wait(0.4); right(0); await wait(0.05)
	check(f.stage._spin - a > 0.5, "höger spak vrider åkaren (%.2f rad)" % (f.stage._spin - a))
	await tap(JOY_BUTTON_B); await wait(0.1)
	check(f.page == "main" and focus() == "LOCKER" and not is_instance_valid(m._name), "tillbaka till raden man kom från (%s)" % focus())
	await tap(JOY_BUTTON_DPAD_DOWN); await tap(JOY_BUTTON_A); await wait(0.1)
	check(m._sub == "settings" and focus().begins_with("Stance"), "inställningarna öppnas (%s)" % focus())
	var rv: Rivals = main.rivals
	var row: Button = m._list.get_children().filter(func(c: Node) -> bool: return c is Button and c.text.begins_with("Other riders"))[0]
	check(not rv.visible and m._list.position.y + m._list.size.y < m._root.size.y - 62.0, "åkarna syns inte i menyn och alla rader får plats (%.0f)" % (m._list.position.y + m._list.size.y))
	(row.get_meta("step") as Callable).call(1)
	check(not Game.data.riders and rv.list.is_empty() and "Off" in row.text, "Other riders av (%s)" % row.text)
	(row.get_meta("step") as Callable).call(1)
	check(Game.data.riders and rv._want == Rivals.FREE, "Other riders på: fem är på väg ut")
	var jr: Button = m._list.get_children().filter(func(c: Node) -> bool: return c is Button and c.text.begins_with("Juice"))[0]
	var seen: Array[String] = [jr.text]
	for i in 3: (jr.get_meta("step") as Callable).call(1); seen.append(jr.text)
	check("Normal" in seen[0] and "Max" in seen[1] and "Off" in seen[2] and Game.data.juice == 1, "Juice: Normal, Max, Off och runt igen %s" % [seen])
	await key(KEY_ESCAPE); await wait(0.1)
	check(f.page == "main" and focus() == "SETTINGS" and get_tree().paused, "Esc går tillbaka (%s)" % focus())
	for i in 2: await tap(JOY_BUTTON_DPAD_UP)
	await tap(JOY_BUTTON_A); await wait(0.1)
	check(m._sub == "challenges" and focus() == "Back" and m._page.visible and title(m).begins_with("Challenges"), "utmaningarna öppnas (%s)" % title(m))
	await tap(JOY_BUTTON_A); await wait(0.1)
	check(f.page == "main" and focus() == "CHALLENGES" and not m._page.visible, "Back går tillbaka (%s)" % focus())
	await tap(JOY_BUTTON_Y); await wait(0.1)
	check(m._sub == "locker", "Y går rakt till garderoben")
	await tap(JOY_BUTTON_START); await wait(0.1)
	check(f.page == "main" and get_tree().paused, "Start backar ut")
	Pad.use(get_tree(), "ps4"); await wait(0.05)
	check("Cross" in hints(f) and "Triangle" in hints(f), "PS4-namn i huvudmenyn (%s)" % hints(f))
	Pad.use(get_tree(), "xbox")
	# åk på samma bana
	f.rows[0].grab_focus(); await tap(JOY_BUTTON_A); await calm(f); await tap(JOY_BUTTON_A)
	check(f.busy, "färgen sveper in")
	await tap(JOY_BUTTON_B); await calm(f); await wait(0.9)
	check(not f.on and not get_tree().paused and main.cam.current and main.vis.visible and main.hud.visible and main.comic.vis == main.vis and f.stage == null, "affischen släpper ner en i backen")
	await until(func() -> bool: return rv.list.size() == Rivals.FREE, 20.0)
	check(rv.visible and rv.list.size() == Rivals.FREE, "åkarna är ute i backen (%d)" % rv.list.size())
	check(rider.waiting and rider.state == RiderBody.State.GROUND and main.comic.scenery.process_mode == PROCESS_MODE_INHERIT and not f.wipe.visible, "åkaren väntar på toppen")
	# pausen -> huvudmenyn
	await at(200, 0, 12.0); await secs(0.4); await tap(JOY_BUTTON_START)
	for i in 5: await tap(JOY_BUTTON_DPAD_DOWN)
	check(focus() == "Main menu", "pausen har raden Main menu (%s)" % focus())
	await tap(JOY_BUTTON_A); await calm(f); await wait(0.9)
	check(f.on and get_tree().paused and focus() == "RIDE" and -rider.global_position.z < 20.0 and is_instance_valid(f.stage), "pausen leder till huvudmenyn och åket är slut")
	# tillbaka till pausen: lappen är lika stor som innehållet varje gång
	f.leave(); m.close(); await wait(0.1)
	for i in 2:
		m.open_pause(); await wait(0.1)
		check(m._page.size.y >= (m._page.get_child(0) as Control).size.y and m._page.size.y > 400.0 and m._list.modulate.a == 1.0, "pausens lapp får plats med allt (%.0f px)" % m._page.size.y)
		m.close(); await wait(0.1)
	f.open(); await wait(0.1)
	# byt bana: världen byggs om och man börjar åka direkt
	m = await other(m, "street", JOY_BUTTON_DPAD_RIGHT); f = m.front
	f.open(); await wait(0.1)
	check(f.stage.rider.is_inside_tree() and f.rows[0]._sub.text == "Slaskköping by Night", "huvudmenyn står i staden (%s)" % f.rows[0]._sub.text)
	m = await other(m, "berget", JOY_BUTTON_DPAD_RIGHT); f = m.front
	f.open(); await wait(0.1)
	check(f.stage.rider.is_inside_tree() and f.rows[0]._sub.text == "Berget", "huvudmenyn står på berget (%s)" % f.rows[0]._sub.text)
	m = await other(m, "street", JOY_BUTTON_DPAD_LEFT); f = m.front
	f.open(); await wait(0.1); f.leave(); m.close(); await wait(0.1)
	check(not get_tree().paused and main.cam.current and main.vis.visible, "menyn lämnar inget efter sig")


## Väljer den andra banan i menyn och bygger en ny värld, som när spelet laddar om
func other(m: Menu, id: String, dir: JoyButton) -> Menu:
	var hit := [0]
	m.front.reload = func() -> void: hit[0] += 1
	m.front.rows[0].grab_focus(); await tap(JOY_BUTTON_A); await calm(m.front)
	await tap(dir); await tap(JOY_BUTTON_A)
	for i in 600:
		await get_tree().process_frame
		if hit[0]: break
	check(hit[0] == 1 and Game.data.course == id and FrontMenu.arrive == "ride" and not get_tree().paused and m.front._next.visible, "%s väljs och världen byggs om" % id)
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	main = load("res://scenes/main.tscn").instantiate(); main.course_id = id; add_child(main); rider = main.rider
	await get_tree().physics_frame
	await wait(1.4)
	var n: Menu = main.menu
	check(main.course.id == id and not n.front.on and FrontMenu.arrive == "" and rider.waiting and main.hud.visible and not n.front.wipe.visible, "framme: %s, redo att åka" % id)
	return n


# ------------------------------------------------------------------ banbytet (menu:banor och menu:banor_kb)

## Pausen byter inte bana längre: från varje bana ska huvudmenyn nå alla tre, med kontroll och med tangentbord
func courses(kb: bool) -> void:
	var ids: Array = Course.LIST.keys(); var at_ := "hill"; var been: Array[String] = []
	var go := func(b: JoyButton, k: Key) -> void:
		if kb: await key(k)
		else: await tap(b)
	for to: String in ["hill", "street", "street", "berget", "berget", "hill", "berget", "street", "hill"]: # alla nio par
		var m: Menu = main.menu; var f := m.front; var hit := [0]
		f.reload = func() -> void: hit[0] += 1
		await at(120, main.field.center(120.0), 8.0); await secs(0.3)
		await go.call(JOY_BUTTON_START, KEY_ESCAPE); await wait(0.1)
		var clean := texts(m) == RIDING
		for i in 5: await go.call(JOY_BUTTON_DPAD_DOWN, KEY_DOWN)
		clean = clean and focus() == "Main menu"
		await go.call(JOY_BUTTON_A, KEY_ENTER); await calm(f); await wait(0.5)
		clean = clean and f.on and focus() == "RIDE"
		await go.call(JOY_BUTTON_A, KEY_ENTER); await calm(f); await wait(0.1)
		clean = clean and f.page == "pick" and (get_viewport().gui_get_focus_owner() as Poster).id == at_
		var d := ids.find(to) - ids.find(at_)
		for i in absi(d):
			await go.call(JOY_BUTTON_DPAD_RIGHT if d > 0 else JOY_BUTTON_DPAD_LEFT, KEY_RIGHT if d > 0 else KEY_LEFT)
		clean = clean and (get_viewport().gui_get_focus_owner() as Poster).id == to
		await go.call(JOY_BUTTON_A, KEY_ENTER)
		if to != at_:
			await until(func() -> bool: return hit[0] > 0, 6.0)
			clean = clean and hit[0] == 1 and Game.data.course == to and FrontMenu.arrive == "ride"
			main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate(); main.course_id = to; add_child(main); rider = main.rider
			await get_tree().physics_frame
		else: await calm(f)
		await wait(1.0)
		check(clean and main.course.id == to and not main.menu.front.on and not get_tree().paused and rider.waiting, "%s -> %s från pausen via Main menu" % [at_, to])
		been.append(at_ + to); at_ = to
	check(been.size() == 9 and ids.size() == 3, "alla par av banor är provade")
