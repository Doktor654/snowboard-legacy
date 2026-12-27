class_name Hud
extends CanvasLayer
## Liten fanzine-HUD: bara tricks, combo och poäng. Fart visas aldrig.

var session: Session
var rider: RiderBody
var sound: Sound
var _root: Control
var _score: Sticker
var _trick: Sticker
var _live: Label
var _combo: Label
var _timer: Control
var _msg: Sticker
var _big: Sticker
var _logo: Control
var _balance: Control
var _flash: ColorRect
var _shown := 0.0
var _colors: Array[Color] = [Style.RED, Style.GOLD, Style.TEAL, Style.PURPLE, Color("e8466e"), Color("3f7d3a")]
var _ci := 0
var _msg_left := 0.0
var _queue: Array[Dictionary] = []
var _song: Sticker
var _song_left := 0.0


func setup(s: Session, snd: Sound) -> void:
	session = s; rider = s.rider; sound = snd
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_score = Sticker.new(Style.PAPER, 46, 20)
	_place(_score, Vector2(1, 0), Vector2(-60, 44), true)
	_score.put("0", "score"); _score.rotation = deg_to_rad(3)
	_live = Style.label("", 40, Style.PAPER)
	_live.add_theme_color_override("font_outline_color", Style.INK)
	_live.add_theme_constant_override("outline_size", 12)
	_place(_live, Vector2(0, 1), Vector2(70, -318))
	_trick = Sticker.new(Style.RED, 58, 26)
	_place(_trick, Vector2(0, 1), Vector2(64, -254))
	_trick.visible = false
	_combo = Style.label("", 40, Style.PAPER)
	_combo.add_theme_color_override("font_outline_color", Style.INK)
	_combo.add_theme_constant_override("outline_size", 12)
	_place(_combo, Vector2(0, 1), Vector2(76, -96))
	_timer = Control.new()
	_place(_timer, Vector2(0, 1), Vector2(76, -34))
	_timer.draw.connect(_draw_timer)
	_balance = Control.new()
	_balance.set_anchors_preset(Control.PRESET_FULL_RECT)
	_balance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_balance)
	_balance.draw.connect(_draw_balance)
	_msg = Sticker.new(Style.PAPER, 34, 20)
	_place(_msg, Vector2(0.5, 0), Vector2(0, 90)); _msg.visible = false
	_big = Sticker.new(Style.GOLD, 76, 30)
	_place(_big, Vector2(0.5, 0), Vector2(0, 170)); _big.visible = false
	_song = Sticker.new(Style.INK, 32, 22)
	_song.title.add_theme_color_override("font_color", Style.GOLD)
	_place(_song, Vector2(1, 1), Vector2(-60, -140), true); _song.visible = false
	sound.music.started.connect(show_song)
	if sound.music.now: show_song(sound.music.now)
	sound.radio.on_air.connect(func(who: String) -> void: _song.put(Radio.station(), who); _song.slap(-2.0); _song_left = INF)
	sound.radio.off_air.connect(func() -> void: show_song(sound.music.now))
	sound.boombox.changed.connect(func() -> void: show_song(sound.music.now))
	sound.boombox.song.connect(show_song)
	_build_logo()
	_flash = ColorRect.new()
	_flash.color = Color(0.96, 0.94, 0.9, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)
	var tr := s.tracker
	tr.trick_landed.connect(_on_trick)
	tr.combo_banked.connect(func(sum: int, l: Array) -> void:
		_trick.peel(0.35); _live.text = ""
		if l.size() > 1: message("+%s combo" % num(sum))
		_score.slap(randf_range(-4, 5)); sound.play("slap", 0.7))
	tr.combo_lost.connect(func(t: int) -> void: _trick.peel(0.15); message("Lost %s" % num(t)))
	rider.bailed.connect(func(c: String) -> void: message(c))
	rider.landed.connect(func(q: RiderBody.Landing, _i: float) -> void:
		if q == RiderBody.Landing.SLOPPY: message("Sketchy"))
	s.message.connect(message)
	s.challenges.completed.connect(func(c: Dictionary) -> void: _queue.append(c))
	s.respawned.connect(func() -> void:
		_flash.color.a = 0.9
		_trick.visible = false; _live.text = "")
	s.marker_changed.connect(func(_p: Vector3, _o: bool) -> void: sound.play("marker"))


func add_contest(c: Contest) -> void:
	var h := ContestHud.new()
	_root.add_child(h)
	h.setup(c, sound)


func _place(c: Control, anchor: Vector2, off: Vector2, grow_left := false) -> void:
	_root.add_child(c)
	c.anchor_left = anchor.x; c.anchor_right = anchor.x
	c.anchor_top = anchor.y; c.anchor_bottom = anchor.y
	c.offset_left = off.x; c.offset_right = off.x
	c.offset_top = off.y; c.offset_bottom = off.y
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if grow_left else (Control.GROW_DIRECTION_BOTH if anchor.x == 0.5 else Control.GROW_DIRECTION_END)


## Skylten vid starten: vilken bana man står på. Spelets namn står i huvudmenyn.
func _build_logo() -> void:
	_logo = Control.new()
	_place(_logo, Vector2(0, 0), Vector2(110, 120))
	var info: Array = Poster.INFO.get(session.course.id, [str(Course.LIST[session.course.id].name).to_upper(), "", Tagg.LIME, 0.0])
	var t := Tagg.new(info[0], 190, info[2], 0.9)
	t.rotation = deg_to_rad(-4); _logo.add_child(t)
	var c := Pad.label("Push the stick or press {A} to drop in", 34, Style.PAPER, Style.pen())
	c.add_theme_color_override("font_outline_color", Style.INK); c.add_theme_constant_override("outline_size", 12)
	c.position = Vector2(24, 262); c.rotation = deg_to_rad(-3); _logo.add_child(c)


static func num(n: int) -> String:
	var s := str(absi(n)); var o := ""
	while s.length() > 3:
		o = " " + s.right(3) + o
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + o


func message(t: String) -> void:
	_msg.put(t)
	_msg.slap(randf_range(-3, 3))
	_msg_left = 1.6


## Låtskylten nere till höger
func show_song(s: Dictionary) -> void:
	if Boombox.is_on(): _song.put(sound.boombox.now.get("title", "Boombox"), Boombox.byline(sound.boombox.now))
	elif s.is_empty(): return
	else: _song.put(s.title, s.artist)
	_song.slap(-2.0)
	_song_left = 4.5


func _on_trick(t: Dictionary) -> void:
	if t.name == "":
		return
	_ci = (_ci + 1) % _colors.size()
	_trick.color(_colors[_ci])
	var extra := "+%s" % num(t.points)
	if t.get("repeat", 0) > 0:
		extra += "   seen it x%d" % (t.repeat + 1)
	elif t.kind == "air" and t.get("quality", -1) == RiderBody.Landing.CLEAN and rider.state != RiderBody.State.GRIND:
		extra += "   clean"
	_trick.put(t.name, extra)
	_trick.slap(randf_range(-5, 2))
	sound.play("slap", 0.9)


func _process(dt: float) -> void:
	if rider == null:
		return
	var tr := session.tracker
	_shown = lerpf(_shown, float(tr.total), 1.0 - exp(-10.0 * dt))
	if absf(_shown - tr.total) < 2.0:
		_shown = tr.total
	_score.title.text = num(int(_shown))
	_live.text = tr.live_name
	_live.visible = tr.live_name != ""
	_combo.text = "%s  x %d" % [num(tr.combo_points), tr.multiplier()] if tr.combo.size() else ""
	_timer.queue_redraw(); _balance.queue_redraw()
	_flash.color.a = move_toward(_flash.color.a, 0.0, dt * 3.5)
	if _msg_left > 0.0:
		_msg_left -= dt
		if _msg_left <= 0.0:
			_msg.peel()
	if _song_left > 0.0:
		_song_left -= dt
		if _song_left <= 0.0:
			_song.peel()
	if visible and Input.is_action_just_pressed("next_song"):
		sound.next_song()
	_logo.modulate.a = move_toward(_logo.modulate.a, 1.0 if rider.waiting and session.from_top and session.contest == null else 0.0, dt * 3.0)
	_score.visible = _logo.modulate.a < 0.5
	if _queue.size() and not _big.visible and rider.state == RiderBody.State.GROUND:
		_show_challenge(_queue.pop_front())


func _show_challenge(c: Dictionary) -> void:
	_big.put(c.name, "Challenge done")
	_big.slap(-3)
	sound.play("slap"); sound.play("complete", 0.8)
	Game.rumble(0.4, 0.2, 0.3)
	await get_tree().create_timer(3.4).timeout
	_big.peel()


func _draw_timer() -> void:
	var tr := session.tracker
	if tr.combo.is_empty():
		return
	var f := clampf(tr.combo_left / TrickTracker.COMBO_WINDOW, 0.0, 1.0)
	_timer.draw_rect(Rect2(-3, -3, 266, 14), Style.INK)
	_timer.draw_rect(Rect2(0, 0, 260.0 * f, 8), Style.GOLD if f > 0.35 else Style.RED)


func _draw_balance() -> void:
	if rider.state != RiderBody.State.GRIND:
		return
	var cam := rider.get_viewport().get_camera_3d()
	if cam == null:
		return
	var vp := cam.get_viewport().get_visible_rect().size
	var p := cam.unproject_position(rider.global_position + Vector3.UP * 1.95)
	p = p.clamp(Vector2(200, 200), vp - Vector2(200, 200))
	var b := clampf(rider.grind.balance, -1, 1)
	var c := p + Vector2(0, 90)
	const R := 140.0
	_balance.draw_arc(c, R, deg_to_rad(-140), deg_to_rad(-40), 32, Style.INK, 20.0, true)
	_balance.draw_arc(c, R, deg_to_rad(-138), deg_to_rad(-42), 32, Style.PAPER, 12.0, true)
	_balance.draw_arc(c, R, deg_to_rad(-138), deg_to_rad(-122), 8, Style.RED, 12.0, true)
	_balance.draw_arc(c, R, deg_to_rad(-58), deg_to_rad(-42), 8, Style.RED, 12.0, true)
	var d := Vector2.from_angle(deg_to_rad(-90 + 48 * b))
	_balance.draw_line(c + d * (R - 22), c + d * (R + 24), Style.INK, 14, true)
	_balance.draw_line(c + d * (R - 18), c + d * (R + 20), Style.GOLD if absf(b) < 0.65 else Style.RED, 7, true)
