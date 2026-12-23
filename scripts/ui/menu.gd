class_name Menu
extends CanvasLayer
## Pausmeny, garderob, utmaningar, kontroller, inställningar och resultatlapp. Huvudmenyn ligger i front_menu.gd.

signal look_changed

var session: Session
var sound: Sound
var atmo: Atmosphere
var graffiti: Graffiti
var comic: Comic
var rivals: Rivals
var contest: Contest
var hud: Hud
var _fresh: Array[Dictionary] = [] ## klarade utmaningar under åket
var _root: Control
var _list: VBoxContainer
var _page: PanelContainer
var _result: Sticker
var _open := false
var _preview: SubViewport
var _model: RiderVisual
var _shade: ColorRect
var _sub := ""
var _tab := 0
var _refresh: Callable
var nav := MenuNav.new()
var _boards: Control
var _name: Sticker ## namnet på det valda, över förhandsvisningen
var _cam: Camera3D
var _seen := FULL ## kamerans läge just nu
var _frame := FULL ## vad kameran i garderoben siktar på: höjd, avstånd
var front: FrontMenu
var last_sub := "ride" ## raden i huvudmenyn som sidan öppnades från
var _last := {} ## senaste resultatet, visas igen när man backar ur en undersida

const FULL := Vector2(0.88, 3.75)
const HEAD := Vector2(1.44, 1.35)
const WAIST := Vector2(0.84, 2.0)
const CLOSE := {"boxers": WAIST, "face": HEAD, "skin": HEAD, "hair": HEAD, "haircol": HEAD, "beard": HEAD, "hat": HEAD, "hatcol": HEAD,
	"goggles": HEAD, "lens": HEAD, "buff": HEAD, "buffcol": HEAD}


func setup(s: Session, snd: Sound, a: Atmosphere) -> void:
	session = s; sound = snd; atmo = a
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	_shade = ColorRect.new()
	_shade.color = Color(0.10, 0.09, 0.10, 0.62)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_shade)
	front = FrontMenu.new()
	_root.add_child(front)
	_list = VBoxContainer.new()
	_list.position = Vector2(120, 270)
	_list.add_theme_constant_override("separation", 6)
	_root.add_child(_list)
	_page = PanelContainer.new()
	_page.add_theme_stylebox_override("panel", Style.sticker_box(Style.PAPER, 10, 34))
	_page.position = Vector2(690, 130)
	_page.custom_minimum_size = Vector2(1110, 0)
	_root.add_child(_page)
	front.setup(self)
	s.finished.connect(_show_result)
	s.challenges.completed.connect(func(c: Dictionary) -> void: _fresh.append(c))
	s.respawned.connect(func() -> void: _fresh.clear(); _last = {})
	nav.stepped.connect(_step)
	Input.joy_connection_changed.connect(func(device: int, on: bool) -> void:
		if not on: nav.forget(device))


## Styrkors och spak går genom MenuNav och når aldrig knapparna direkt. Tangentbord och mus går som vanligt.
func _input(e: InputEvent) -> void:
	var mine := nav.feed(e)
	if not _open:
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
	if _open and _sub == "locker" and front.on and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: # dra för att vrida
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
		if _open:
			close()
		else:
			open_pause()
	elif _open and e.is_action_pressed("ui_cancel") and (_sub != "" or not session.done):
		if _sub != "":
			_back()
		else:
			close()


## Ur garderob eller inställningar, till raden man kom från
func _back() -> void:
	if front.on:
		front.back()
		return
	if contest and contest.on():
		open_pause(2)
		return
	open_pause((3 if _sub == "locker" else 4) - (1 if session.done else 0))


func back() -> void:
	_back()


## Huvudmenyn visar en av sidorna här, eller döljer dem
func show_front(id: String) -> void:
	_show()
	_sub = id
	_clear(_list)
	_page.visible = false
	_shade.visible = id in ["settings", "challenges"]
	_list.visible = id in ["settings", "challenges", "locker"]
	if _name and is_instance_valid(_name): _name.queue_free(); _name = null
	if _list.visible: last_sub = id
	match id:
		"locker": _locker()
		"settings": _settings()
		"challenges":
			_list.add_child(_btn("Back", _back))
			_overview()
			(_list.get_child(0) as Control).grab_focus()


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
	if hud: hud.visible = true
	get_tree().paused = false
	sound.duck = 0.0
	session.rider.inp.swallow()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Game.save()


func set_contest(c: Contest) -> void:
	contest = c
	c.over.connect(func(r: Dictionary) -> void: front.finish(r))


func open_pause(focus := 0) -> void:
	if contest and contest.on():
		if contest.phase != Contest.Phase.OVER: _contest_pause(focus)
		return
	_sub = ""
	_shade.visible = true; _list.visible = true; _list.position = Vector2(120, 270); _list.modulate.a = 1.0
	_show()
	_clear(_list)
	var items: Array = [["Keep riding", close], ["Back to the top", func() -> void: close(); session.restart_top()],
		["Go to marker", func() -> void: close(); session.go_marker()], ["Locker", _locker], ["Settings", _settings],
		["To the hill" if session.course.id == "street" else "To Slaskköping", _switch], ["Main menu", to_front], ["Quit", _quit]]
	if session.done:
		items.pop_front()
	for i in items.size():
		var b := _btn(items[i][0], items[i][1])
		_list.add_child(b)
		if i == focus:
			b.grab_focus()
	if not session.done:
		_overview()
	elif _last:
		_result_page(_last)
	else: # nyss i mål, lappen kommer strax
		_page.visible = false


## Pausen i en tävling: klockan står still och ställningen syns
func _contest_pause(focus: int) -> void:
	_sub = ""
	_shade.visible = true; _list.visible = true; _list.position = Vector2(120, 270); _list.modulate.a = 1.0
	_show()
	_clear(_list)
	var items: Array = [["Keep riding", close], ["Restart contest", func() -> void: front.enter_contest()], ["Settings", _settings], ["Main menu", to_front], ["Quit", _quit]]
	for i in items.size():
		var b := _btn(items[i][0], items[i][1])
		_list.add_child(b)
		if i == focus: b.grab_focus()
	var v := _page_new("%s left" % Contest.clock(contest.left))
	var rows := rivals.standings()
	for i in rows.size():
		var me: bool = rows[i].rider == session.rider
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); v.add_child(h)
		var n := Style.label(str(i + 1), 36, Style.INK); n.custom_minimum_size.x = 50; h.add_child(n)
		var l := Style.label(rows[i].name, 36, Style.RED if me else Style.INK); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
		h.add_child(Style.label(Hud.num(rows[i].score), 36, Style.RED if me else Style.PURPLE))


## Byter bana direkt från pausen
func _switch() -> void:
	front.travel("hill" if session.course.id == "street" else "street")


func _quit() -> void:
	Game.quit()


func _page_new(t: String) -> VBoxContainer:
	_clear(_page)
	_page.visible = true
	_page.reset_size.call_deferred() # efter att innehållet lagts in, annars blir lappen kvar i fel storlek
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_page.add_child(v)
	var l := Style.label(t, 66, Tagg.HOT)
	l.add_theme_color_override("font_outline_color", Style.INK); l.add_theme_constant_override("outline_size", 16)
	v.add_child(l)
	return v


## Pausens första sida: utmaningar och kontroller tillsammans
func _overview() -> void:
	var all := session.challenges.list
	var v := _page_new("Challenges  %d / %d" % [session.challenges.done_count(), all.size()] if all.size() else str(Course.LIST[session.course.id].name))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 26); g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	if all.is_empty():
		v.add_child(Style.label("Downtown after dark. Yellow means ride it.", 24, Style.INK, Style.pen()))
	for c in all:
		var done := session.challenges.is_done(c.id)
		var b := VBoxContainer.new()
		b.custom_minimum_size.x = 505
		b.add_theme_constant_override("separation", -6)
		b.add_child(Style.label(("DONE  " if done else "") + c.name, 34, Style.TEAL if done else Style.RED))
		b.add_child(Style.label(c.text, 20, Style.INK, Style.pen()))
		g.add_child(b)
	v.add_child(Style.label("Controls", 44))
	var cg := GridContainer.new()
	cg.columns = 4
	cg.add_theme_constant_override("h_separation", 22); cg.add_theme_constant_override("v_separation", 0)
	v.add_child(cg)
	for a: Array in [["Left stick", "Turn, spin, flip, balance"], ["{A}", "Hold and let go to ollie"], ["Stick up / down", "Tuck / brake"], ["{B}", "Revert to switch"],
			["Right stick in air", "Grab, let go to land"], ["{RT} / {LT} on snow", "Butter: nose / tail, stick spins"], ["{LT} / {RT}", "Tweak a grab, turn on a rail"], ["{Back}", "Set session marker"], ["{Y}", "Back to marker"],
			["Right stick on snow", "Look around"], ["{Start} / F1", "Pause / tuning panel"]]:
		cg.add_child(Pad.label(a[0], 21, Style.RED)); cg.add_child(Style.label(a[1], 17, Style.INK, Style.pen()))
	v.add_child(Style.label("Best run %s     Best combo %s" % [Hud.num(session.best("best_score")), Hud.num(session.best("best_combo"))], 28, Style.PURPLE))


# ------------------------------------------------------------------ garderob

func _locker() -> void:
	_sub = "locker"
	nav.rearm()
	_clear(_list)
	if front.on:
		_front_locker()
		return
	var v := _page_new("Locker")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(640, 720)
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(svc)
	_preview = SubViewport.new()
	_preview.own_world_3d = true
	_preview.msaa_3d = Viewport.MSAA_4X
	svc.add_child(_preview)
	_stage(_preview)
	_name = Sticker.new(Style.GOLD, 54, 22)
	_name.position = Vector2(196, -98) # sitter över kanten bredvid rubriken, ur vägen för åkaren
	_name.rotation_degrees = -3
	svc.add_child(_name)
	var boards := HBoxContainer.new()
	boards.add_theme_constant_override("separation", 14)
	h.add_child(boards)
	_boards = boards
	for side: String in ["top", "base"]:
		var col := VBoxContainer.new()
		var t := TextureRect.new()
		t.name = side
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(168, 672)
		t.flip_h = side == "base"
		var clip := PanelContainer.new() # rundad brädform
		clip.add_theme_stylebox_override("panel", Style.box(Color.WHITE, Color.WHITE, 0, 83, 0))
		clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		clip.add_child(t)
		col.add_child(clip)
		var l := Style.label("Top" if side == "top" else "Base", 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		boards.add_child(col)
	var tops := boards.find_children("*", "TextureRect", true, false)
	var refresh := func() -> void:
		_model.apply_look(Game.data.look)
		tops[0].texture = load("res://assets/textures/board_%d_top.png" % Looks.current("board"))
		tops[1].texture = load("res://assets/textures/board_%d_base.png" % Looks.current("board"))
		look_changed.emit()
	refresh.call()
	_refresh = refresh
	_locker_tab(0)


## Garderoben från huvudmenyn: åkaren står redan där, så det är hen som byter kläder
func _front_locker() -> void:
	_model = front.stage.rider
	_boards = Control.new(); _list.add_child(_boards) # brädan syns i handen
	_name = Sticker.new(Tagg.YEL, 54, 22)
	_name.position = Vector2(740, 880); _name.rotation_degrees = -3
	_root.add_child(_name)
	var board := [Looks.current("board")]
	_refresh = func() -> void:
		_model.apply_look(Game.data.look)
		(_model as MenuRider).hop()
		if board[0] != Looks.current("board"): (_model as MenuRider).flip = 1.0
		board[0] = Looks.current("board")
		look_changed.emit()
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
	if not front.on: _boards.visible = "board" in Looks.TABS[_tab][1]
	for c: String in Looks.TABS[_tab][1]:
		var ch := Chooser.new(self, c, _refresh)
		ch.shown.connect(_show_item)
		_list.add_child(ch)
	_list.add_child(_btn("Done", _back))
	(_list.get_child(1) as Control).grab_focus()
	_fit()


## Namn och närbild för raden som är vald
func _show_item(ch: Chooser) -> void:
	_name.put(ch.item_name(), Looks.TITLES[ch.cat])
	_name.pivot_offset = Vector2.ZERO # vänsterkanten ligger still när namnet byter längd
	if front.on: _name.position = Vector2(clampf(_root.size.x * 0.5 + 180.0 - _name.get_combined_minimum_size().x, 655.0, 740.0), _root.size.y - 200.0) # håller sig till vänster om åkaren
	_frame = CLOSE.get(ch.cat, FULL)
	if front.on: front.stage.frame = "head" if _frame == HEAD else ("waist" if _frame == WAIST else ("board" if ch.cat == "board" else "full"))


func _stage(vp: SubViewport) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("b9b19c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.8
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 58, 0); sun.light_color = Color("ffe0b0"); sun.light_energy = 1.5; sun.shadow_enabled = true
	vp.add_child(sun)
	_model = RiderVisual.new()
	_model.force_pose = "idle"
	vp.add_child(_model)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(8, 8)
	floor_.mesh = pm
	var m := StandardMaterial3D.new(); m.albedo_color = Color("d8d3c4")
	floor_.material_override = m
	vp.add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 32
	vp.add_child(cam)
	cam.make_current()
	_cam = cam
	_frame = FULL
	_aim(_frame)


func _aim(f: Vector2) -> void:
	_seen = f
	var to := Vector3(0, f.x, 0)
	_cam.look_at_from_position(to + Vector3(0.89, 0.127, -0.432).normalized() * f.y, to)


func _process(dt: float) -> void:
	nav.tick(dt)
	if _sub == "locker" and is_instance_valid(_model):
		var x := RiderInput.raw_right().x
		if front.on:
			if absf(x) > 0.2: front.stage.turn(x, dt)
			return
		_model.rotate_y((x * 2.6 if absf(x) > 0.2 else 0.25) * dt)
		_aim(_seen.lerp(_frame, 1.0 - exp(-9.0 * dt)))


# ------------------------------------------------------------------ inställningar

func _settings() -> void:
	_sub = "settings"
	nav.rearm()
	_clear(_list)
	var v := _page_new("Good to know")
	v.add_child(Style.label("Your own songs go in this folder (mp3, ogg, wav):", 24, Style.INK, Style.pen()))
	v.add_child(Style.label(Sound.music_dir(), 20, Style.TEAL, Style.pen()))
	v.add_child(Style.label("F1 opens the tuning panel with every feel value.", 24, Style.INK, Style.pen()))
	_list.add_child(_opt("Stance", func() -> String: return "Goofy" if Game.data.goofy else "Regular", func(_d: int) -> void: Game.data.goofy = not Game.data.goofy))
	_list.add_child(_opt("Music", func() -> String: return "%d" % roundi(Game.data.music * 10), func(d: int) -> void: Game.data.music = clampf(Game.data.music + d * 0.1, 0, 1); sound.apply_volumes()))
	_list.add_child(_opt("Sounds", func() -> String: return "%d" % roundi(Game.data.sfx * 10), func(d: int) -> void: Game.data.sfx = clampf(Game.data.sfx + d * 0.1, 0, 1); sound.apply_volumes()))
	_list.add_child(_opt("Rumble", func() -> String: return "On" if Game.data.rumble else "Off", func(_d: int) -> void: Game.data.rumble = not Game.data.rumble; Game.rumble(0.5, 0.5, 0.2)))
	_list.add_child(_opt("Look", func() -> String: return Atmosphere.look_name(Game.data.picture), func(d: int) -> void: Game.data.picture = Atmosphere.step_look(Game.data.picture, d); atmo.set_look(Game.data.picture)))
	_list.add_child(_opt("Grain", func() -> String: return "%d" % roundi(Game.data.grain * 10), func(d: int) -> void: Game.data.grain = clampf(Game.data.grain + d * 0.1, 0, 1.5); atmo.set_grain(Game.data.grain)))
	_list.add_child(_opt("Cartoon", func() -> String: return "On" if Game.data.toon else "Off", func(_d: int) -> void: Game.data.toon = not Game.data.toon; comic.enable(Game.data.toon)))
	_list.add_child(_opt("Graffiti trails", func() -> String: return "On" if Game.data.graffiti else "Off", func(_d: int) -> void: Game.data.graffiti = not Game.data.graffiti; graffiti.enable(Game.data.graffiti)))
	_list.add_child(_opt("Other riders", func() -> String: return "On" if Game.data.riders else "Off", func(_d: int) -> void: Game.data.riders = not Game.data.riders; rivals.enable(Game.data.riders)))
	_list.add_child(_opt("Fullscreen", func() -> String: return "On" if Game.data.fullscreen else "Off", func(_d: int) -> void: Game.data.fullscreen = not Game.data.fullscreen; Game.apply_window()))
	_list.add_child(_btn("Next song", func() -> void: sound.music.next(); _songs(), 36))
	_list.add_child(_btn("Songs and credits", _songs, 36))
	_list.add_child(_btn("Done", _back, 36))
	(_list.get_child(0) as Control).grab_focus()
	_fit()


## Långa listor flyttas upp så att sista raden syns
func _fit() -> void:
	_list.reset_size()
	_list.position.y = clampf(_root.size.y - 72.0 - _list.get_combined_minimum_size().y, 176.0, 270.0)


## Låtlistan med upphov och licens. Den som spelas nu är röd.
func _songs() -> void:
	var v := _page_new("Songs")
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 2)
	v.add_child(g)
	var own := 0
	for s: Dictionary in sound.music.songs:
		if s.has("own") and s != sound.music.now:
			own += 1
			continue
		var on: bool = s == sound.music.now
		g.add_child(Style.label(s.title, 30, Style.RED if on else Style.INK))
		g.add_child(Style.label(s.artist, 21, Style.RED if on else Style.INK, Style.pen()))
		g.add_child(Style.label(s.license, 21, Style.TEAL, Style.pen()))
	if own:
		v.add_child(Style.label("+ %d of your own songs" % own, 24, Style.INK, Style.pen()))
	v.add_child(Style.label("Sources and licence links are in CREDITS.md next to the game.", 21, Style.INK, Style.pen()))
	v.add_child(Style.label("D-pad right (N) skips to the next song while you ride.", 21, Style.INK, Style.pen()))


func _opt(t: String, get_: Callable, change: Callable) -> Button:
	var b := _btn("", func() -> void: pass, 34)
	var up := func() -> void: b.text = "%s   <  %s  >" % [t, get_.call()]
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
	open_pause()
	if r.record:
		_result.slap.call_deferred(-4)
		sound.play("slap")


func _result_page(r: Dictionary) -> void:
	var v := _page_new(Course.LIST[session.course.id].end)
	var rows: Array = [["Score", Hud.num(r.score)], ["Time", "%d:%04.1f" % [int(r.time) / 60, fmod(r.time, 60.0)]], ["Bails", str(r.bails)],
		["Best combo", Hud.num(r.best_combo)], ["Best trick", "%s  +%s" % [r.best_trick.name, Hud.num(r.best_trick.points)] if r.best_trick else "None, just cruising"]]
	for a: Array in rows:
		var h := HBoxContainer.new()
		var l := Style.label(a[0], 34, Style.INK, Style.pen()); l.custom_minimum_size.x = 320
		h.add_child(l); h.add_child(Style.label(a[1], 54, Style.RED))
		v.add_child(h)
	if not r.from_top:
		v.add_child(Style.label("Started from the marker, so this one doesn't count as a full run.", 22, Style.INK, Style.pen()))
	v.add_child(Style.label("Best run  %s" % Hud.num(session.best("best_score")), 40, Style.PURPLE))
	for c in _fresh:
		v.add_child(Style.label("%s done" % c.name, 28, Style.TEAL, Style.pen()))
	if r.record:
		_result = Sticker.new(Style.GOLD, 80, 28)
		_page.get_child(0).add_child(_result)
		_result.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_result.put("New best")
