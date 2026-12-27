class_name Menu
extends CanvasLayer
## Pausmeny, garderob, utmaningar, kontroller, inställningar och resultatlapp. Huvudmenyn ligger i front_menu.gd,
## och därifrån kommer också rubriken, knappraden och åkaren i garderoben. Sidorna är desamma från båda hållen.

signal look_changed

var session: Session
var sound: Sound
var atmo: Atmosphere
var graffiti: Graffiti
var comic: Comic
var fps: FpsLabel
var ghost: Ghost
var film: Film ## det senaste stora tricket, visas härifrån
var rivals: Rivals
var contest: Contest
var hud: Hud
var _fresh: Array[Dictionary] = [] ## klarade utmaningar under åket
var _root: Control
var _list: VBoxContainer
var _page: PaperCard ## tavlan till höger
var _low := false ## tavlan ligger nere i hörnet i stället för uppe
var _result: Sticker ## New best
var _open := false
var _model: RiderVisual ## åkaren i garderoben
var _shade: ColorRect
var _sub := ""
var _tab := 0
var _refresh: Callable
var nav := MenuNav.new()
var _name: Sticker ## namnet på det valda i garderoben
var front: FrontMenu
var row := 0 ## raden i pausen som man gick ifrån
var last_sub := "ride" ## raden i huvudmenyn som sidan öppnades från
var _last := {} ## senaste resultatet, visas igen när man backar ur en undersida

const ROW := 0.86 ## pausens rader mot huvudmenyns
const CLOSE := {"boxers": "waist", "face": "head", "skin": "head", "hair": "head", "haircol": "head", "beard": "head", "hat": "head", "hatcol": "head",
	"goggles": "head", "lens": "head", "buff": "head", "buffcol": "head", "board": "board", "boots": "feet"} ## närbilder, annars hela åkaren


func setup(s: Session, snd: Sound, a: Atmosphere) -> void:
	session = s; sound = snd; atmo = a
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	_shade = ColorRect.new()
	_shade.color = Color("120c2c6e")
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_shade)
	front = FrontMenu.new()
	_root.add_child(front)
	_list = VBoxContainer.new(); _list.mouse_filter = Control.MOUSE_FILTER_IGNORE # knappraden ska gå att klicka på
	_list.add_theme_constant_override("separation", 6)
	_root.add_child(_list)
	_page = PaperCard.new(); _page.visible = false
	_page.hit.connect(func(i: int) -> void: sound.play("slap", 1.0 if i == 0 else 0.45, 0.8 if i == 0 else 1.5 - i * 0.08))
	_root.add_child(_page)
	front.setup(self)
	snd.boombox.bodies.push_front(func() -> RiderVisual: return front.stage.rider if front.stage and front.stage.cam.current else null)
	snd.boombox.added.connect(func(t: String) -> void: BoomRows.tell(self, t); nav.active = _open; nav.rearm())
	s.finished.connect(_show_result)
	s.challenges.completed.connect(func(c: Dictionary) -> void: _fresh.append(c))
	s.respawned.connect(func() -> void: _fresh.clear(); _last = {})
	nav.stepped.connect(_step)
	Input.joy_connection_changed.connect(func(device: int, on: bool) -> void:
		if not on: nav.forget(device))


## Styrkors och spak går genom MenuNav och når aldrig knapparna direkt. Tangentbord och mus går som vanligt.
func _input(e: InputEvent) -> void:
	if sound.boombox.choosing: nav.active = false # filväljaren ligger överst
	var mine := nav.feed(e)
	if not _open:
		return
	if sound.boombox.choosing and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey: KeyHint.keys = true
	elif e is InputEventJoypadButton: KeyHint.keys = false
	if front.busy and not e is InputEventMouseMotion: # mitt i en övergång
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A and get_viewport().gui_get_focus_owner() is Chooser:
		mine = true # det som visas är redan på: A slår fast det i stället för att bläddra vidare
		sound.play("slap", 0.6)
		_name.slap(-3)
	if mine:
		get_viewport().set_input_as_handled()


func _step(d: Vector2i, repeated: bool) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if front.busy or f == null or not _root.is_ancestor_of(f):
		return
	if d.y:
		var n := f.find_valid_focus_neighbor(SIDE_TOP if d.y < 0 else SIDE_BOTTOM)
		if n: n.grab_focus()
	elif front.page in ["pick", "result"]:
		front.side(d.x)
	elif f.has_meta("step") and not (repeated and f.has_meta("toggle")): # av/på ska inte fladdra
		(f.get_meta("step") as Callable).call(d.x)


## Musen väljer när den faktiskt rör sig, inte när en rad råkar hamna under en stilla pekare
func hover(e: InputEvent, c: Control) -> void:
	if e is InputEventMouseMotion and e.relative != Vector2.ZERO and not c.has_focus():
		c.grab_focus()


func _unhandled_input(e: InputEvent) -> void:
	if _open and _sub == "locker" and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_Q, KEY_E]:
		_locker_tab(_tab + (1 if e.keycode == KEY_E else -1))
		return
	if _open and front.page == "pick" and e.is_pressed() and not e.is_echo(): # tävlingens svårighetsgrad
		var way := 0
		if e is InputEventKey: way = {KEY_Q: -1, KEY_E: 1}.get(e.keycode, 0)
		elif e is InputEventJoypadButton: way = {JOY_BUTTON_LEFT_SHOULDER: -1, JOY_BUTTON_RIGHT_SHOULDER: 1}.get(e.button_index, 0)
		if way:
			front.pick_level(Contest.level() + way)
			return
	if _open and _sub == "locker" and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: # dra för att vrida
		front.stage.turn(e.relative.x * 0.004, 1.0)
		return
	if _open and _sub == "locker" and e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_locker_tab(_tab + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1))
		return
	if front.on:
		if _open and not e.is_echo():
			if e.is_action_pressed("ui_cancel") or (e.is_action_pressed("pause") and front.page not in ["main", "result"]): back()
			elif front.page == "main" and e.is_action_pressed("marker_go"): front.choose("locker")
		return
	if e.is_action_pressed("pause"):
		if not _open:
			open_pause()
		elif _sub != "" and e is InputEventKey: # Esc heter Back i knappraden
			_back()
		else:
			close()
	elif _open and e.is_action_pressed("ui_cancel") and (_sub != "" or not session.done):
		if _sub != "":
			_back()
		else:
			close()


## Ur garderob eller inställningar, till raden man kom från
func _back() -> void:
	front.back()


func back() -> void:
	_back()


## Visar en av sidorna här, eller döljer dem. Anropas av FrontMenu, både från huvudmenyn och från pausen.
func show_front(id: String) -> void:
	_show()
	_sub = id
	_clean()
	_shade.visible = not front.on
	_list.visible = id in ["settings", "challenges", "locker"]
	_list.add_theme_constant_override("separation", 6)
	if _list.visible: last_sub = id
	match id:
		"locker": _locker()
		"settings": _settings()
		"challenges":
			_overview()
			_list.add_child(_btn("Back", _back))
			_lay()
			_list.reset_size()
			_list.position = _page.position + Vector2(10, _page.get_combined_minimum_size().y + 16)
			(_list.get_child(0) as Control).grab_focus()


## Tomt bord inför nästa sida
func _clean() -> void:
	_list.scale = Vector2.ONE
	_clear(_list)
	_list.modulate.a = 1.0
	_page.visible = false
	for s: Sticker in [_name, _result]:
		if is_instance_valid(s): s.queue_free()
	_name = null; _result = null


## Tavlan sitter till höger, uppe eller nere
func _lay() -> void:
	var s := _page.get_combined_minimum_size()
	_page.position = Vector2(_root.size.x - 70.0 - s.x, _root.size.y - 62.0 - 44.0 - s.y if _low else 72.0)


## Från pausen till huvudmenyn: åket är slut, världen står kvar
func to_front() -> void:
	front.busy = true
	await front.wipe.cover()
	contest.quit()
	session.restart_top()
	front.open()
	front.busy = false
	front.wipe.reveal()


## Anropas när spelet startar. Tester och bildkörningar börjar i backen om de inte ber om menyn.
func start() -> void:
	if not Game.testing or FrontMenu.arrive != "":
		front.boot()


func _btn(t: String, cb: Callable, size := 46) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Style.fat())
	b.add_theme_font_size_override("font_size", size)
	for st: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, Style.box(Color(0, 0, 0, 0), Color.TRANSPARENT, 0, 8, 7))
	b.add_theme_stylebox_override("focus", Style.brush())
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Style.PAPER)
	b.add_theme_color_override("font_outline_color", Tagg.NAVY); b.add_theme_constant_override("outline_size", 12)
	b.pressed.connect(func() -> void: sound.play("slap", 0.6); cb.call())
	b.focus_entered.connect(func() -> void: sound.play("tick", 0.5))
	b.gui_input.connect(hover.bind(b))
	return b


func big_button(t: String) -> Button:
	return _btn(t, func() -> void: pass, 44)


func _clear(n: Node) -> void:
	if n == _list: _list.add_theme_constant_override("separation", 6)
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _show() -> void:
	_open = true
	nav.active = true
	nav.rearm()
	_root.visible = true
	if hud: hud.visible = false
	get_tree().paused = true
	sound.duck = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_open = false; _sub = ""
	nav.active = false
	_root.visible = false
	front.leave(); front.visible = false; front.page = ""
	if hud: hud.visible = true
	get_tree().paused = false
	sound.duck = 0.0
	session.rider.inp.swallow()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Game.save()


const TO := {"hill": "To the hill", "street": "To Slaskköping", "berget": "To Berget"} ## Byta bana direkt från pausen
const ABOUT := {"street": "Downtown after dark. Yellow means ride it.", "berget": "Deep snow and no groomer. Something is hiding under the big cliff."}


func set_contest(c: Contest) -> void:
	contest = c
	c.over.connect(func(r: Dictionary) -> void: front.finish(r))


func open_pause(focus := 0) -> void:
	var race := contest != null and contest.on()
	if race and contest.phase == Contest.Phase.OVER: return
	_show()
	_sub = ""; front.page = ""
	_clean()
	_shade.visible = true; _list.visible = true
	var items: Array = [["ride", "Keep riding", close]]
	if race: items.append(["restart", "Restart contest", func() -> void: front.enter_contest()])
	else:
		if session.done: items.clear()
		items.append_array([["top", "Back to the top", func() -> void: close(); session.restart_top()], ["marker", "Go to marker", func() -> void: close(); session.go_marker()],
			["locker", "Locker", func() -> void: front.visit("locker")]])
		if film and film.has_tape(): items.insert(1, ["film", "Roll the tape", func() -> void: close(); film.start()])
	items.append(["settings", "Settings", func() -> void: front.visit("settings")])
	if not race:
		for id: String in Course.LIST:
			if id != session.course.id: items.append(["switch", TO[id], front.travel.bind(id)])
	items.append_array([["main", "Main menu", to_front], ["quit", "Quit", _quit]])
	var tall := PaintRow.TALL + PaintRow.LOW * (items.size() - 1); var gaps := 6.0 * (items.size() - 1)
	var k := minf(ROW, (_root.size.y - 62.0 - 262.0 - 24.0 - gaps) / tall) # fler rader än vanligt blir lite mindre
	for i in items.size():
		_list.add_child(front.painted(items[i][0], items[i][1], func() -> void: row = i; sound.play("slap", 0.8); items[i][2].call(), k))
	var hints := [["A", "Enter", "Pick", Tagg.LIME, Callable()]]
	if not session.done: hints.append(["B", "Esc", "Keep riding", Color("ff5a4a"), close])
	if session.done and _last:
		front.dress(Hud.num(_last.score), hints, 176, Tagg.YEL if _last.record else Tagg.CYAN)
		_result_page(_last)
	else:
		front.dress("PAUSED", hints, 150, Tagg.CYAN)
		if race: _standings()
		elif not session.done: _overview() # nyss i mål: tavlan kommer strax
	var h := tall * k + gaps
	_list.reset_size()
	_list.position = Vector2(128, 262.0 + (_root.size.y - 62.0 - 262.0 - h) * 0.5) # mitt emellan rubriken och knappraden
	_lay()
	(_list.get_child(clampi(focus, 0, items.size() - 1)) as Control).grab_focus()


## Pausen i en tävling: klockan står still och ställningen syns
func _standings() -> void:
	front.standings(rivals.standings().map(func(d: Dictionary) -> Dictionary:
		var me: bool = d.rider == session.rider
		return {"name": "YOU" if me else d.name, "score": d.score, "you": me}), contest.left)


func _quit() -> void:
	Game.quit()


## Utmaningar och kontroller tillsammans
func _overview() -> void:
	var all := session.challenges.list
	_low = false
	if all.size(): _page.fresh("Challenges", "%d / %d" % [session.challenges.done_count(), all.size()], 1040)
	else:
		_page.fresh(Course.LIST[session.course.id].name, "", 1040)
		_page.note(ABOUT.get(session.course.id, ""), 28)
	for i in all.size():
		var c: Dictionary = all[i]; var done := session.challenges.is_done(c.id)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); _page.body.add_child(h)
		if done:
			var st := TextureRect.new(); st.texture = load("res://assets/textures/menu/star.png"); st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; st.custom_minimum_size = Vector2(44, 44); h.add_child(st)
		else:
			var n := Style.label(str(i + 1), 36, Color("8d8577")); n.custom_minimum_size.x = 44; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(n)
		var l := Style.label(c.name, 34, Style.TEAL if done else Style.INK); l.custom_minimum_size.x = 222; h.add_child(l)
		h.add_child(Style.label(c.text, 22, Style.INK, Style.pen()))
	_page.gap(6)
	_page.head("Controls")
	var g := GridContainer.new(); g.columns = 4
	g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 3)
	_page.body.add_child(g)
	for a: Array in [["Left stick", "Turn, spin, flip, balance"], ["{A}", "Hold and let go to ollie"], ["Stick up / down", "Tuck / brake"], ["{B}", "Revert to switch"],
			["Right stick in air", "Grab, let go to land"], ["{RT} / {LT} on snow", "Butter: nose / tail, stick spins"], ["{LT} / {RT}", "Tweak a grab, turn on a rail"], ["{Back} / {Y}", "Set / back to marker"],
			["Right stick on snow", "Look around"], ["{RB} + right stick", "Harder grabs"], ["{RB} in a turn", "Lay it down in the snow"], ["{RB} + brake", "Slash"], ["{RB} over a pipe edge", "Handplant"], ["Stick up / down on rail", "Nose or tail"], ["{Start} / F1", "Pause / tuning panel"]]:
		var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var st := Style.box(Style.INK, Style.INK, 0, 9, 10); st.content_margin_top = 1; st.content_margin_bottom = 2
		p.add_theme_stylebox_override("panel", st); p.add_child(Pad.label(a[0], 21, Style.PAPER))
		g.add_child(p); g.add_child(Style.label(a[1], 19, Style.INK, Style.pen()))
	_page.gap(6)
	_page.body.add_child(Style.label("Best run %s     Best combo %s" % [Hud.num(session.best("best_score")), Hud.num(session.best("best_combo"))], 34, Style.PURPLE))


# ------------------------------------------------------------------ garderob

## Åkaren står redan i banan, så det är hen som byter kläder
func _locker() -> void:
	nav.rearm()
	_model = front.stage.rider
	_name = Sticker.new(Tagg.YEL, 54, 22)
	_name.rotation_degrees = -3
	_root.add_child(_name)
	var board := [Looks.current("board")]
	_refresh = func() -> void:
		_model.apply_look(Game.data.look)
		(_model as MenuRider).hop()
		if board[0] != Looks.current("board"): (_model as MenuRider).flip = 1.0
		board[0] = Looks.current("board")
		look_changed.emit()
		BoomRows.sync(self)
	_locker_tab(0)


## En flik i taget: LB och RB byter
func _locker_tab(i: int) -> void:
	_tab = posmod(i, Looks.TABS.size())
	nav.rearm()
	_clear(_list)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	_list.add_child(bar)
	bar.add_child(Pad.label("{LB}", 24, Style.GOLD))
	for k in Looks.TABS.size():
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Style.sticker_box(Style.GOLD, 10, 12) if k == _tab else Style.box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 10, 12))
		p.add_child(Style.label(Looks.TABS[k][0], 28, Style.INK if k == _tab else Style.PAPER))
		p.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _locker_tab.call_deferred(k))
		bar.add_child(p)
	bar.add_child(Pad.label("{RB}", 24, Style.GOLD))
	for l: Node in [bar.get_child(0), bar.get_child(-1)]:
		(l as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c: String in Looks.TABS[_tab][1]:
		var ch := Chooser.new(self, c, _refresh)
		ch.shown.connect(_show_item)
		_list.add_child(ch)
	_list.add_child(_btn("Done", _back))
	BoomRows.sync(self)
	(_list.get_child(1) as Control).grab_focus()
	_fit()


## Namn och närbild för raden som är vald
func _show_item(ch: Chooser) -> void:
	_name.put(ch.item_name(), Looks.TITLES[ch.cat])
	_name.pivot_offset = Vector2.ZERO # vänsterkanten ligger still när namnet byter längd
	_name.position = Vector2(clampf(_root.size.x * 0.5 + 180.0 - _name.get_combined_minimum_size().x, 655.0, 740.0), _root.size.y - 200.0) # håller sig till vänster om åkaren
	front.stage.frame = CLOSE.get(ch.cat, "full"); front.stage.behind(ch.cat == "back")


func _process(dt: float) -> void:
	nav.tick(dt)
	if not _open: return
	if _page.visible: _lay()
	if _sub == "locker" and front.stage:
		var x := RiderInput.raw_right().x
		if absf(x) > 0.2: front.stage.turn(x, dt)


# ------------------------------------------------------------------ inställningar

func _settings() -> void:
	nav.rearm()
	_clear(_list)
	_low = true
	_page.fresh("Good to know", "", 760)
	_page.note("Your own songs go in this folder (mp3, ogg, wav):", 24)
	var dir := Sound.music_dir(); var line := ""
	for part in dir.split("/"): # långa sökvägar bryts vid ett snedstreck
		var more := line + part + "/"
		if Style.pen().get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > 690.0:
			_page.note(line, 20, Style.TEAL); more = part + "/"
		line = more
	_page.note(line.trim_suffix("/"), 20, Style.TEAL)
	_page.note("F1 opens the tuning panel with every feel value.", 24)
	_lay()
	_list.add_child(_opt("Stance", func() -> String: return "Goofy" if Game.data.goofy else "Regular", func(_d: int) -> void: Game.data.goofy = not Game.data.goofy))
	_list.add_child(_opt("Music", func() -> String: return "%d" % roundi(Game.data.music * 10), func(d: int) -> void: Game.data.music = clampf(Game.data.music + d * 0.1, 0, 1); sound.apply_volumes()))
	_list.add_child(_opt("Sounds", func() -> String: return "%d" % roundi(Game.data.sfx * 10), func(d: int) -> void: Game.data.sfx = clampf(Game.data.sfx + d * 0.1, 0, 1); sound.apply_volumes()))
	_list.add_child(_opt("Rumble", func() -> String: return "On" if Game.data.rumble else "Off", func(_d: int) -> void: Game.data.rumble = not Game.data.rumble; Game.rumble(0.5, 0.5, 0.2)))
	_list.add_child(_opt("Graphics", func() -> String: return Atmosphere.QUALITY[Game.data.quality].name, func(d: int) -> void: Game.data.quality = posmod(Game.data.quality + d, Atmosphere.QUALITY.size()); atmo.set_quality(Game.data.quality)))
	_list.add_child(_opt("Show FPS", func() -> String: return "On" if Game.data.show_fps else "Off", func(_d: int) -> void: Game.data.show_fps = not Game.data.show_fps; fps.enable(Game.data.show_fps)))
	_list.add_child(_opt("Look", func() -> String: return Atmosphere.look_name(Game.data.picture), func(d: int) -> void: Game.data.picture = Atmosphere.step_look(Game.data.picture, d); atmo.set_look(Game.data.picture)))
	_list.add_child(_opt("Grain", func() -> String: return "%d" % roundi(Game.data.grain * 10), func(d: int) -> void: Game.data.grain = clampf(Game.data.grain + d * 0.1, 0, 1.5); atmo.set_grain(Game.data.grain)))
	_list.add_child(_opt("Cartoon", func() -> String: return "On" if Game.data.toon else "Off", func(_d: int) -> void: Game.data.toon = not Game.data.toon; comic.enable(Game.data.toon)))
	_list.add_child(_opt("Graffiti trails", func() -> String: return "On" if Game.data.graffiti else "Off", func(_d: int) -> void: Game.data.graffiti = not Game.data.graffiti; graffiti.enable(Game.data.graffiti)))
	_list.add_child(_opt("Other riders", func() -> String: return "On" if Game.data.riders else "Off", func(_d: int) -> void: Game.data.riders = not Game.data.riders; rivals.enable(Game.data.riders)))
	_list.add_child(_opt("Trash talk", func() -> String: return "On" if Game.data.trash_talk else "Off", func(_d: int) -> void: Game.data.trash_talk = not Game.data.trash_talk))
	_list.add_child(_opt("Fullscreen", func() -> String: return "On" if Game.data.fullscreen else "Off", func(_d: int) -> void: Game.data.fullscreen = not Game.data.fullscreen; Game.apply_window()))
	_list.add_child(_opt("Ghost run", func() -> String: return "On" if Game.data.ghost else "Off", func(_d: int) -> void: Game.data.ghost = not Game.data.ghost; ghost.enable(Game.data.ghost)))
	_list.add_child(_opt("Radio", func() -> String: return "%d" % roundi(Game.data.radio * 10) if Game.data.radio > 0.05 else "Off", func(d: int) -> void: Game.data.radio = clampf(Game.data.radio + d * 0.1, 0, 1); sound.apply_volumes(); sound.radio.taste()))
	_list.add_child(_opt("Radio language", func() -> String: return Radio.LANGS[Game.data.radio_lang], func(d: int) -> void: Game.data.radio_lang = Radio.step_lang(d); sound.radio.taste(true)))
	_list.add_child(_opt("Juice", func() -> String: return CameraJuice.LEVELS[Game.data.juice], func(d: int) -> void: Game.data.juice = posmod(Game.data.juice + d, 3)))
	_list.add_child(_btn("Next song", func() -> void: sound.next_song(); _songs(), 36))
	_list.add_child(_btn("Songs and credits", _songs, 36))
	_list.add_child(_btn("Done", _back, 36))
	(_list.get_child(0) as Control).grab_focus()
	_fit()


## Långa listor flyttas upp så att sista raden syns
func _fit() -> void:
	_list.add_theme_constant_override("separation", 6)
	var over := _list.get_combined_minimum_size().y - (_root.size.y - 72.0 - 176.0) # för lång: raderna går tätare
	if over > 0.0: _list.add_theme_constant_override("separation", maxi(0, 6 - ceili(over / maxi(_list.get_child_count() - 1, 1))))
	_list.reset_size()
	var h := _list.get_combined_minimum_size().y; var room := _root.size.y - 72.0 - 176.0
	_list.scale = Vector2.ONE * minf(1.0, room / h) # fler rader än som får plats krymper lite
	_list.position = Vector2(120, clampf(_root.size.y - 72.0 - h, 176.0, 270.0))


## Låtlistan med upphov och licens. Den som spelas nu är röd.
func _songs() -> void:
	_page.fresh("Songs", "", 860)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 2)
	_page.body.add_child(g)
	var own := 0
	for s: Dictionary in sound.music.songs:
		if s.has("own") and s != sound.music.now:
			own += 1
			continue
		var on: bool = s == sound.music.now
		g.add_child(Style.label(s.title, 34, Style.RED if on else Style.INK))
		g.add_child(Style.label(s.artist, 21, Style.RED if on else Style.INK, Style.pen()))
		g.add_child(Style.label(s.license, 21, Style.TEAL, Style.pen()))
	if Boombox.is_on(): _page.note("Now on the boombox: %s" % sound.boombox.now.get("title", ""), 24, Style.RED)
	if own: _page.note("+ %d of your own songs" % own, 24)
	_page.note("Sources and licence links are in CREDITS.md next to the game.", 21)
	_page.note("D-pad right (N) skips to the next song while you ride.", 21)
	_lay()


## Namn till vänster och värde till höger, på samma sorts rad som i garderoben
func _opt(t: String, get_: Callable, change: Callable) -> Button:
	var b := _btn("", func() -> void: pass, 32)
	b.custom_minimum_size.x = 560
	for st: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Style.box(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 0, 8, 4))
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_outline_color"]: b.add_theme_color_override(c, Color.TRANSPARENT)
	var l := Style.label(t, 32, Style.PAPER); var val := Style.label("", 32, Style.PAPER)
	for x: Label in [l, val]:
		x.add_theme_color_override("font_outline_color", Tagg.NAVY); x.add_theme_constant_override("outline_size", 12); b.add_child(x)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); l.offset_left = 14; l.offset_right = 14
	val.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT); val.grow_horizontal = Control.GROW_DIRECTION_BEGIN; val.offset_right = -18; val.offset_left = -18
	for x: Label in [l, val]: x.offset_top -= 4; x.offset_bottom -= 4 # Impact står lågt på raden
	var up := func() -> void:
		val.text = "<  %s  >" % get_.call()
		b.text = "%s   %s" % [t, val.text]
	up.call()
	var step := func(d: int) -> void: change.call(d); up.call(); sound.play("tick", 0.7)
	b.set_meta("step", step)
	if get_.call() in ["On", "Off", "Regular", "Goofy"]:
		b.set_meta("toggle", true)
	b.pressed.connect(func() -> void: change.call(1); up.call())
	b.gui_input.connect(func(e: InputEvent) -> void:
		for a: Array in [["ui_left", -1], ["ui_right", 1]]:
			if e.is_action_pressed(a[0]):
				step.call(a[1])
				b.accept_event())
	return b


# ------------------------------------------------------------------ resultat

func _show_result(r: Dictionary) -> void:
	await get_tree().create_timer(1.6).timeout
	if not session.done:
		return
	_last = r
	if front.busy or _sub != "": return # redan inne i garderoben eller inställningarna, tavlan väntar i pausen
	open_pause()
	_page.reveal(0.10)
	if r.record:
		_result.slap.call_deferred(-7)
		sound.play("slap"); sound.play("complete", 0.6)


func _result_page(r: Dictionary) -> void:
	_low = false
	_page.fresh(Course.LIST[session.course.id].end, "%d:%04.1f" % [int(r.time) / 60, fmod(r.time, 60.0)], 850)
	_page.line("Score", Hud.num(r.score), true)
	_page.line("Bails", str(r.bails))
	_page.line("Best combo", Hud.num(r.best_combo))
	_page.line("Best trick", "%s  +%s" % [r.best_trick.name, Hud.num(r.best_trick.points)] if r.best_trick else "None, just cruising")
	_page.line("Best run", Hud.num(session.best("best_score")))
	if not r.from_top:
		_page.note("Started from the marker, so this one doesn't count as a full run.")
	for c in _fresh:
		_page.note("%s done" % c.name, 28, Style.TEAL)
	if r.record:
		_result = Sticker.new(Tagg.HOT, 64, 24)
		_root.add_child(_result)
		_result.title.uppercase = true; _result.put("New best"); _result.rotation_degrees = -7
		_result.position = Vector2(minf(front._title.position.x + front._title.size.x + 24.0, _root.size.x - 70.0 - 850.0 - 40.0 - _result.get_combined_minimum_size().x), 116)
