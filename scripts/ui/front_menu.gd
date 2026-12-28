class_name FrontMenu
extends Control
## Huvudmenyn och banväljaren. Åkaren står i den riktiga banan (MenuStage), spelet är pausat bakom.
## Garderob, inställningar och utmaningar är samma sidor som i pausmenyn, se menu.gd. Pausen lånar rubriken och knappraden härifrån.

## En rad till är en rad här, plus vad den gör i choose() och vad som står bredvid i _hint().
const ROWS := [["ride", "RIDE"], ["contest", "CONTEST"], ["challenges", "CHALLENGES"], ["locker", "LOCKER"], ["settings", "SETTINGS"], ["quit", "QUIT"]]

static var arrive := "" ## "ride" eller "contest" = världen byggs om för ett åk, visa inte menyn

signal riding ## menyn är borta och åket börjar

var menu: Menu
var stage: MenuStage
var on := false ## huvudmenyn är grunden, inte pausmenyn
var page := "" ## main, pick, result eller sub (en av menu.gd:s sidor). Tom i pausen
var guest := false ## garderoben öppnades från pausen: åkaren står här, men åket väntar bakom
var _levels: LevelRow ## tävlingens svårighetsgrad
var mode := "ride" ## vad banväljaren väljer till: ride eller contest
var busy := false ## mitt i en övergång: inga tryck
var wipe: Wipe
var rows: Array[PaintRow] = []
var posters: Array[Poster] = []
var reload := func() -> void: get_tree().reload_current_scene()
var _main: Control
var _rows: Control
var _logo: Control
var _bar: Control
var _who: Label
var _hints: HBoxContainer
var _grad: TextureRect
var _pick: Control
var _wall: Wipe
var _head: Tagg
var _rules: Label ## tävlingens regler bredvid rubriken
var _card: ContestCard
var _done: Tagg ## placeringen, 2ND PLACE
var _again: Array[Button] = []
var _title: Tagg ## rubrik över garderob och inställningar
var _next: Control
var _game_cam: Camera3D
var _train := [] ## tåget i staden, som det stod när åket pausades
var _tw: Tween


func setup(m: Menu) -> void:
	menu = m
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_build_main()
	_build_pick()
	_build_result()
	_title = Tagg.new("LOCKER", 96, Tagg.YEL, 1.0); _title.position = Vector2(112, 70); _title.rotation = deg_to_rad(-2.5); _title.visible = false
	add_child(_title)
	wipe = Wipe.new(); wipe.z_index = 50 # över den valda affischen
	menu.add_child(wipe)
	_next = Control.new(); _next.set_anchors_and_offsets_preset(PRESET_CENTER); _next.visible = false; _next.z_index = 51
	menu.add_child(_next)


func _layer(to: Node = self) -> Control:
	var c := Control.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.mouse_filter = MOUSE_FILTER_IGNORE
	to.add_child(c)
	return c


# ------------------------------------------------------------------ bygget

func _build_main() -> void:
	_grad = TextureRect.new()
	var g := GradientTexture2D.new(); g.gradient = Gradient.new(); g.fill_to = Vector2(1, 0)
	g.gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.62])
	g.gradient.colors = PackedColorArray([Color("120c2cd2"), Color("120c2c7a"), Color("120c2c00")])
	_grad.texture = g; _grad.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _grad.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_grad)
	_main = _layer()
	_logo = Control.new(); _logo.position = Vector2(88, 118); _logo.rotation = deg_to_rad(-5); _logo.scale = Vector2.ONE * 0.88
	_main.add_child(_logo)
	var blob := TextureRect.new(); blob.texture = load("res://assets/textures/menu/splat_1.png"); blob.modulate = Color(1.0, 1.9, 0.35); blob.scale = Vector2(0.62, 0.95); blob.position = Vector2(-70, 60)
	blob.mouse_filter = MOUSE_FILTER_IGNORE; _logo.add_child(blob); blob.visible = false
	var a := Tagg.new("SNOWBOARD", 168, Tagg.HOT, 0.8, true, 4); a.position = Vector2(0, 0); _logo.add_child(a)
	var b := Tagg.new("LEGACY", 208, Tagg.CYAN, 1.0, true, 9); b.position = Vector2(150, 156); _logo.add_child(b)
	var st := TextureRect.new(); st.texture = load("res://assets/textures/menu/star.png"); st.position = Vector2(a.size.x - 34, -44); st.scale = Vector2.ONE * 0.66; st.rotation = 0.2; st.mouse_filter = MOUSE_FILTER_IGNORE
	_logo.add_child(st)
	_rows = _layer(_main)
	for r: Array in ROWS:
		var row := painted(r[0], r[1], choose.bind(r[0]))
		row.position.x = 128
		_rows.add_child(row); rows.append(row)
	_chain(rows, SIDE_TOP, SIDE_BOTTOM)
	_bar = Control.new(); _bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bar)
	_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); _bar.offset_top = -62
	var bg := ColorRect.new(); bg.color = Color("0c0a1cd0"); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); bg.mouse_filter = MOUSE_FILTER_IGNORE; _bar.add_child(bg)
	_hints = HBoxContainer.new(); _hints.position = Vector2(126, 7); _hints.add_theme_constant_override("separation", 34); _bar.add_child(_hints)
	_who = Style.label("", 32, Style.PAPER)
	_bar.add_child(_who)
	_who.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT); _who.grow_horizontal = GROW_DIRECTION_BEGIN; _who.offset_right = -42


## En rad med färg och ljud, här och i pausen
func painted(id: String, t: String, act: Callable, k := 1.0) -> PaintRow:
	var row := PaintRow.new(id, t, k)
	row.focus_entered.connect(func() -> void: menu.sound.play("tick", 0.6); menu.sound.play("slap", 0.22, 1.5))
	row.gui_input.connect(menu.hover.bind(row))
	row.pressed.connect(func() -> void:
		if not busy: row.punch(); act.call())
	return row


func _build_pick() -> void:
	_pick = _layer()
	move_child(_bar, -1)
	_wall = Wipe.new(load("res://assets/textures/menu/wall.png"))
	_pick.add_child(_wall)
	_head = Tagg.new("PICK YOUR SPOT", 116, Tagg.YEL, 1.0, true, 6); _head.position = Vector2(92, 24); _head.rotation = deg_to_rad(-1.5)
	_pick.add_child(_head)
	_rules = Style.label("You vs 8. Three minutes.\n", 32, Style.PAPER, Style.pen()); _rules.add_theme_color_override("font_outline_color", Tagg.NAVY); _rules.add_theme_constant_override("outline_size", 14)
	_rules.add_theme_constant_override("line_spacing", -12); _rules.position = Vector2(560, 34); _rules.rotation = deg_to_rad(-1.5); _pick.add_child(_rules)
	_levels = LevelRow.new(); _levels.position = Vector2(100, 176); _levels.picked.connect(pick_level); _pick.add_child(_levels)
	var gnag := TextureRect.new(); gnag.name = "Gnag"; gnag.texture = load("res://assets/textures/menu/gnag.png"); gnag.scale = Vector2.ONE * 0.5; gnag.mouse_filter = MOUSE_FILTER_IGNORE
	_pick.add_child(gnag)
	gnag.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); gnag.offset_left = -440; gnag.offset_top = 14
	var rat := TextureRect.new(); rat.name = "Rat"; rat.texture = load("res://assets/textures/menu/rat.png"); rat.scale = Vector2.ONE * 0.52; rat.mouse_filter = MOUSE_FILTER_IGNORE
	_pick.add_child(rat)
	rat.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT); rat.offset_left = -300; rat.offset_top = -330; rat.rotation = 0.12
	for id: String in Course.LIST:
		var p := Poster.new(id)
		p.focus_entered.connect(func() -> void: menu.sound.play("tick", 0.6); menu.sound.play("slap", 0.35, 1.25))
		p.gui_input.connect(menu.hover.bind(p))
		p.pressed.connect(func() -> void:
			if not busy: drop_in(p.id))
		p.changed_hour.connect(func(_p: Poster) -> void: menu.sound.play("slap", 0.6, 1.3))
		p.focus_entered.connect(func() -> void: if page == "pick": _pick_bar())
		_pick.add_child(p); posters.append(p)
	_chain(posters, SIDE_LEFT, SIDE_RIGHT)
	_pick.move_child(_head, -1) # rubriken ska alltid gå att läsa
	_pick.move_child(_levels, -1)
	_pick.visible = false


## Piltangenter och styrkors går i ordning, oavsett hur raderna rör sig
func _chain(l: Array, prev: Side, next: Side) -> void:
	for i in l.size():
		var c: Control = l[i]
		for s: Side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]: c.set_focus_neighbor(s, NodePath("."))
		if i > 0: c.set_focus_neighbor(prev, c.get_path_to(l[i - 1]))
		if i < l.size() - 1: c.set_focus_neighbor(next, c.get_path_to(l[i + 1]))


func _process(_dt: float) -> void:
	if not visible: return
	var y := size.y * 0.5 - 34.0
	for r in rows:
		r.position.y = y
		y += r.size.y
	_card.position = Vector2(size.x - 110.0 - ContestCard.W, 72.0)
	for i in 2: _again[i].position = Vector2(_card.position.x + 10.0 + i * 250.0, _card.position.y + _card.size.y + 16.0)
	var n := posters.size() # plats för fler banor: de delar på bredden
	for i in n:
		posters[i].rest = Vector2(size.x * 0.5 + (i - (n - 1) * 0.5) * minf(760.0, (size.x - 330.0) / n) - 50.0, size.y * 0.5 + 26.0)


# ------------------------------------------------------------------ in och ut

## Spelets start: menyn, eller rakt ut i backen när världen just byggts om för ett åk
func boot() -> void:
	if arrive == "contest":
		arrive = ""
		menu.contest.start()
		_uncover()
		return
	if arrive == "ride":
		arrive = ""
		_uncover()
		return
	open()
	_uncover()


func _uncover() -> void:
	wipe.p = 1.0
	for i in 3: await get_tree().process_frame # första bilderna i en ny värld hackar
	menu.sound.play("slap", 0.5, 0.8)
	wipe.reveal()


## Ställer fram åkaren och visar huvudmenyn
func open(focus := "ride", res := {}) -> void:
	_raise(MenuStage.WIN[menu.session.course.id] if res else {})
	if res: _show_result(res)
	else: show_main(focus)
	stage.splash()


## Åkaren på sin plats i banan. Allt som rörs här läggs tillbaka i leave().
func _raise(spot := {}) -> void:
	on = true
	visible = true
	stage = MenuStage.new()
	menu.get_parent().add_child(stage)
	stage.setup(menu.session.course, spot)
	_game_cam = get_viewport().get_camera_3d()
	stage.cam.make_current()
	var c := menu.comic
	c.vis.visible = false
	c.set_meta("vis", c.vis); c.vis = stage.rider # tuschen ritas runt den som står här
	if stage.spot.key > 1.0: c.mat.set_shader_parameter("sun_dir", stage.light_dir())
	if menu.rivals: menu.rivals.visible = false; c.crew([]) # bara den egna åkaren står i menyn
	if c.scenery is Street: _train = [c.scenery.town.train_t, c.scenery.town.train_wait, c.scenery.town.train.position]
	c.scenery.process_mode = PROCESS_MODE_ALWAYS # tåg, snöfall och ljus lever fast spelet är pausat
	_numb(0.0) # pausade man mitt i en krasch är världen grå, men inte garderoben


## Tillbaka till spelet
func leave() -> void:
	if not on: return
	on = false; visible = false; guest = false; page = ""; _next.visible = false; _hide_result()
	var c := menu.comic
	c.vis = c.get_meta("vis"); c.vis.visible = true
	c.mat.set_shader_parameter("sun_dir", Atmosphere.key_dir())
	if menu.rivals: menu.rivals.visible = true
	c.scenery.process_mode = PROCESS_MODE_INHERIT
	if c.scenery is Street:
		var t: Town = c.scenery.town
		t.train_t = _train[0]; t.train_wait = _train[1]; t.train.position = _train[2]; t.train.visible = t.train_t >= 0.0
	_numb(menu.atmo.numb)
	if is_instance_valid(_game_cam): _game_cam.make_current()
	if menu.rivals and menu.rivals.list.size(): menu.rivals._draw_near() # tuschen på de andra räknas annars först när spelet går igen
	stage.queue_free(); stage = null


func _numb(v: float) -> void:
	(menu.atmo.post.material as ShaderMaterial).set_shader_parameter("numb", smoothstep(0.0, 1.0, v))


## Rubrik, knapprad och ton åt en sida i menu.gd. Bakom syns åkaren, eller spelet där det pausades.
func dress(title: String, l: Array, px := 96, col := Tagg.YEL) -> void:
	visible = true
	_main.visible = false; _pick.visible = false; _hide_result()
	_grad.visible = stage == null or stage.frame != "left"; _bar.visible = true # en skugga över åkaren behövs inte där
	_title.px = px; _title.fill = col; _title.put(title); _title.visible = true; _title.slam()
	_fill_bar(l)


## Ställningen mitt i en tävling, på samma tavla som resultatet
func standings(l: Array, left: float) -> void:
	_card.fill(_contest_name(), {"rows": l, "level": Contest.level()})
	_card.left(left)
	_card.visible = true


func _contest_name() -> String:
	return str(Poster.INFO[menu.session.course.id][0]) + " CONTEST"


func show_main(focus := "ride") -> void:
	var from := page
	page = "main"
	_hide_result()
	menu.show_front("main")
	stage.frame = ""
	_title.visible = false
	_pick.visible = false; _wall.p = 0.0
	_main.visible = true; _bar.visible = true; _grad.visible = true
	_fill_bar([["A", "Enter", "Pick", Tagg.LIME, Callable()], ["Y", "R", "Change rider", Tagg.YEL, func() -> void: choose("locker")]])
	for r in rows: r.say(_hint(r.id))
	_slide(_main, -760.0 if from == "sub" else -120.0)
	(_logo.get_child(1) as Tagg).slam(0.05); (_logo.get_child(2) as Tagg).slam(0.22)
	for r in rows:
		if r.id == focus: r.grab_focus()


## Glider in med lite överslag
func _slide(c: Control, from: float, to := 0.0) -> void:
	if _tw: _tw.kill()
	c.position.x = from; c.modulate.a = 0.0
	_tw = create_tween().set_parallel()
	_tw.tween_property(c, "position:x", to, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(c, "modulate:a", 1.0, 0.10)


func _hint(id: String) -> String:
	match id:
		"ride": return Course.LIST[menu.session.course.id].name
		"contest": return "You vs 8, against the clock"
		"challenges":
			var c := menu.session.challenges
			return "%d of %d done" % [c.done_count(), c.list.size()] if c.list.size() else "Controls and records"
		"locker": return "%s and the gear" % Looks.ITEMS.face[Looks.current("face")].name
		"settings": return "Sound, picture, stance"
		"quit": return "Going home already?"
	return ""


func _fill_bar(l: Array) -> void:
	for c in _hints.get_children(): _hints.remove_child(c); c.queue_free()
	for h: Array in l: _hints.add_child(KeyHint.new(h[0], h[1], h[2], h[3], h[4]))
	var b := menu.session.best("best_score")
	if page == "pick": # rekorden står på affischerna
		_who.text = str(Looks.ITEMS.face[Looks.current("face")].name).to_upper()
		return
	_who.text = "%s   /   %s" % [str(Looks.ITEMS.face[Looks.current("face")].name).to_upper(), "Best run %s" % Hud.num(b) if b > 0 else "No run yet"]


## Vad raderna gör
func choose(id: String) -> void:
	menu.sound.play("slap", 0.8)
	match id:
		"ride", "contest":
			mode = id
			show_pick()
		"challenges": _sub("challenges", "CHALLENGES", "left")
		"locker": _sub("locker", "LOCKER", "full")
		"settings": _sub("settings", "SETTINGS", "")
		"quit": menu._quit()


## Någon av menu.gd:s egna sidor, med åkaren kvar i bild eller med spelet stilla bakom
func _sub(id: String, title: String, frame: String) -> void:
	page = "sub"
	if stage: stage.frame = frame
	menu.show_front(id)
	var l := [["A", "Enter", "Pick", Tagg.LIME, Callable()], ["B", "Esc", "Back", Color("ff5a4a"), menu.back]]
	if id == "locker": l.append_array([["RB", "E", "Next tab", Tagg.CYAN, func() -> void: menu._locker_tab(menu._tab + 1)], ["Right stick", "Drag", "Turn around", Style.PAPER, Callable()]])
	dress(title, l)
	_slide(menu._list, -300.0, menu._list.position.x)


## En sida från pausen. Inställningarna läggs direkt över spelet. Garderoben är huvudmenyns egen, så dit och hem går färgen.
func visit(id: String) -> void:
	if id != "locker":
		_sub(id, id.to_upper(), "")
		return
	busy = true
	await wipe.cover()
	_raise()
	guest = true
	_sub(id, id.to_upper(), "full")
	stage.splash()
	busy = false
	wipe.reveal()


func _home_to_pause() -> void:
	busy = true
	await wipe.cover()
	leave()
	menu.open_pause(menu.row)
	busy = false
	wipe.reveal()


# ------------------------------------------------------------------ banväljaren

func show_pick() -> void:
	page = "pick"
	menu.show_front("pick")
	_pick.visible = true
	_head.put("CONTEST" if mode == "contest" else "PICK YOUR SPOT", 6)
	_head.slam(0.20)
	_rules.visible = mode == "contest"
	if mode == "contest": menu.rivals.warm(RivalCrew.LIST.size()) # kläderna läses medan man väljer bana
	for p in posters:
		p.show_hour(Atmosphere.hour_of(p.id))
		if mode != "contest": p.best(best_of(p.id))
	_levels.visible = mode == "contest"
	if mode == "contest":
		_levels.show_level(); _finishes(); _rules.text = _rule()
	_pick_bar()
	for n: String in ["Rat", "Gnag"]:
		var c: Control = _pick.get_node(n); c.modulate.a = 0.0
		create_tween().tween_property(c, "modulate:a", 1.0, 0.12).set_delay(0.42)
	var i := 0
	for p in posters:
		if p.id == menu.session.course.id: p.grab_focus()
		p.slap_up(0.24 + i * 0.11)
		_later(0.30 + i * 0.11, "slap", 0.7, 0.9 + i * 0.12)
		i += 1
	busy = true
	await _wall.cover(0.40)
	if page != "pick": return
	_main.visible = false; _grad.visible = false
	busy = false


func _pick_bar() -> void:
	var bar := [["A", "Enter", "Drop in", Tagg.LIME, Callable()], ["B", "Esc", "Back", Color("ff5a4a"), menu.back]]
	var f := get_viewport().gui_get_focus_owner()
	if f is Poster and (f as Poster).has_hours(): bar.append(["Up / down", "Up / down", "Time of day", Tagg.YEL, func() -> void: pick_hour(1)])
	if mode == "contest":
		bar.append(["LB", "Q", "Easier", Tagg.CYAN, func() -> void: pick_level(Contest.level() - 1)])
		bar.append(["RB", "E", "Harder", Tagg.HOT, func() -> void: pick_level(Contest.level() + 1)])
	_fill_bar(bar)


## Tid på dygnet för affischen som är vald: upp och ner
func pick_hour(d: int) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if busy or d == 0 or page != "pick" or not f is Poster: return
	(f as Poster).step_hour(d)


## Hur bra de andra är: LB/RB, Q/E, eller klick på nivån
func pick_level(l: int) -> void:
	if busy or page != "pick" or mode != "contest": return
	l = clampi(l, 0, Contest.LEVELS.size() - 1)
	if l == Contest.level(): return
	Game.data.contest_level = l; Game.save()
	menu.sound.play("slap", 0.7, 0.85 + l * 0.13)
	_levels.show_level(true); _finishes(); _rules.text = _rule()


func _rule() -> String:
	return ("You vs 8. Three minutes.\n%s.\n%s" % [Contest.LEVELS[Contest.level()].sub, Grudges.headline()]).strip_edges()


func _finishes() -> void:
	for p in posters: p.finish(Contest.saved(p.id))


## Bästa åket på en bana som inte är laddad. Samma namn i sparfilen som Session använder.
static func best_of(id: String) -> int:
	return int(Game.data.get("best_score" if id == "hill" else "best_score_" + id, 0))


func _later(t: float, snd: String, vol: float, pitch: float) -> void:
	await get_tree().create_timer(t).timeout
	if visible: menu.sound.play(snd, vol, pitch)


## Tillbaka från väggen: samma drag fast bort
func leave_pick() -> void:
	busy = true
	for p in posters:
		var t := p.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_property(p, "scale", Vector2.ONE * 0.5, 0.16); t.tween_property(p, "modulate:a", 0.0, 0.16)
	_head.still(); _head.visible = false; _rules.visible = false
	for n: String in ["Rat", "Gnag"]: (_pick.get_node(n) as Control).modulate.a = 0.0
	menu.sound.play("slap", 0.4, 0.8)
	_main.visible = true; _grad.visible = true
	await _wall.reveal(0.36)
	_head.visible = true
	busy = false
	show_main(mode)


func drop_in(id: String) -> void:
	busy = true
	for p in posters:
		if p.id == id:
			p.punch()
			if p.has_hours(): Game.data.hours[id] = p.hour; Game.save()
	var here: bool = id == menu.session.course.id and Atmosphere.hour_of(id) == Atmosphere.hour # en annan tid bygger om banan
	menu.sound.play("slap", 1.0); menu.sound.play("complete", 0.45)
	await get_tree().create_timer(0.24).timeout
	if here and mode == "contest":
		enter_contest()
	elif here:
		await wipe.cover()
		leave()
		menu.session.restart_top()
		menu.close()
		busy = false
		riding.emit()
		await get_tree().process_frame
		wipe.reveal()
	else:
		travel(id)


## Byter bana: färgen täcker skärmen, världen byggs om och färgen dras undan
func travel(id: String) -> void:
	busy = true
	Game.data.course = id
	Game.save()
	await wipe.cover()
	_sign("NEXT STOP", id)
	for i in 3: await get_tree().process_frame # skylten ska synas medan världen byggs
	arrive = mode
	get_tree().paused = false
	reload.call()


## Skylten på den täckta skärmen medan något laddas
func _sign(over: String, id: String) -> void:
	for c in _next.get_children(): c.queue_free()
	var info: Array = Poster.INFO.get(id, [str(Course.LIST[id].name).to_upper(), "", Tagg.LIME, 0.0])
	var a := Tagg.new(over, 74, Style.PAPER, 0.0, false); a.position = Vector2(-a.size.x * 0.5, -214); _next.add_child(a)
	var b := Tagg.new(info[0], 190, info[2], 1.0); b.position = Vector2(-b.size.x * 0.5, -90); b.rotation = deg_to_rad(-3); _next.add_child(b)
	_next.visible = true; a.still(); b.still()


# ------------------------------------------------------------------ tävlingen

## In i en tävling på banan som är laddad, från menyn, pausen eller resultatet
func enter_contest() -> void:
	busy = true
	await wipe.cover()
	_sign("CONTEST", menu.session.course.id)
	for i in 3: await get_tree().process_frame
	leave()
	menu.close()
	menu.contest.start()
	for i in 3: await get_tree().process_frame
	_next.visible = false
	busy = false
	riding.emit()
	wipe.reveal()


## Tiden är ute och sista tricket landat: låt det sjunka in, sedan tavlan
func finish(r: Dictionary) -> void:
	await get_tree().create_timer(1.9, false).timeout
	if menu.contest.phase != Contest.Phase.OVER: return
	busy = true
	await wipe.cover()
	menu.contest.quit()
	menu.session.restart_top()
	open("", r)
	busy = false
	wipe.reveal()


func _build_result() -> void:
	_card = ContestCard.new(); _card.visible = false; add_child(_card)
	_card.hit.connect(func(i: int) -> void:
		if page == "result": menu.sound.play("slap", 1.0 if i == 0 else 0.45, 0.8 if i == 0 else 1.5 - i * 0.05))
	_done = Tagg.new("1ST PLACE", 176, Tagg.YEL, 1.0); _done.position = Vector2(84, 52); _done.rotation = deg_to_rad(-5); _done.visible = false; add_child(_done)
	for a: Array in [["again", "AGAIN"], ["home", "MAIN MENU"]]:
		var b := menu.big_button(a[1])
		b.visible = false; b.pressed.connect(func() -> void:
			if busy or page != "result": return
			if a[0] == "again": enter_contest()
			else: show_main("contest"))
		add_child(b); _again.append(b)
	_chain(_again, SIDE_LEFT, SIDE_RIGHT)


func _show_result(r: Dictionary) -> void:
	page = "result"
	menu.show_front("result")
	_main.visible = false; _pick.visible = false; _title.visible = false; _grad.visible = false; _bar.visible = true
	_card.fill(_contest_name(), r)
	_card.visible = true
	_done.fill = [Tagg.YEL, Tagg.CYAN, Tagg.LIME].get(r.place - 1) if r.place <= 3 else Style.PAPER
	_done.put("YOU WON!" if r.place == 1 else "%s PLACE" % Contest.nth(r.place), 3)
	_done.visible = true
	var t := _card.reveal(0.45)
	_done.slam(t)
	_later(t, "complete", 0.9 if r.place == 1 else 0.5, 1.0 if r.place <= 3 else 0.8)
	for b in _again: b.visible = true
	_again[0].grab_focus()
	_fill_bar([["A", "Enter", "Pick", Tagg.LIME, Callable()], ["B", "Esc", "Main menu", Color("ff5a4a"), menu.back]])
	_who.text = "New best finish" if r.record else ""


func _hide_result() -> void:
	_card.visible = false; _done.visible = false
	for b in _again: b.visible = false


# ------------------------------------------------------------------ styrning

## Vänster och höger mellan affischerna
func side(d: int) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if page == "result":
		_again[clampi(_again.find(f) + d, 0, 1)].grab_focus()
		return
	if page != "pick" or not f is Poster: return
	var n := f.find_valid_focus_neighbor(SIDE_LEFT if d < 0 else SIDE_RIGHT)
	if n and n != f: n.grab_focus()


func back() -> void:
	if busy: return
	match page:
		"main": (rows[-1] as PaintRow).grab_focus() # B i huvudmenyn pekar på Quit men stänger aldrig spelet
		"pick": leave_pick()
		"result": show_main("contest")
		"sub":
			menu.sound.play("slap", 0.4, 0.85)
			if guest: _home_to_pause()
			elif on: show_main(menu.last_sub)
			else: menu.open_pause(menu.row)
