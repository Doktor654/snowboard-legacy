class_name ContestHud
extends Control
## Under tävlingen: klockan och placeringen uppe till vänster, och nedräkningen mitt på skärmen.

var contest: Contest
var sound: Sound
var _clock: Sticker
var _place: Sticker
var _big: Tagg
var _rev: Sticker ## Vem som vill ha revansch, under nedräkningen
var _was := 0
var _sec := -1
var _hide := 0.0
var _tick := 0


func setup(c: Contest, s: Sound) -> void:
	contest = c; sound = s
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	_clock = Sticker.new(Style.INK, 64, 20); add_child(_clock)
	_clock.put("3:00"); _clock.position = Vector2(60, 44); _clock.title.add_theme_color_override("font_color", Tagg.YEL)
	_place = Sticker.new(Style.RED, 52, 22); add_child(_place)
	_place.position = Vector2(232, 54)
	_rev = Sticker.new(Tagg.HOT, 44, 24); add_child(_rev)
	_rev.position = Vector2(232, 54); _rev.visible = false
	_big = Tagg.new("3", 210, Tagg.YEL, 0.8); add_child(_big); _big.visible = false
	visible = false
	c.counted.connect(func(n: int) -> void:
		_shout("DROP!" if n == 0 else str(n), [Tagg.LIME, Tagg.HOT, Tagg.YEL, Tagg.CYAN][n])
		sound.play("slap", 1.0, 1.35 if n == 0 else 0.9)
		if n == 0: sound.play("complete", 0.5)
		Game.rumble(0.3, 0.3 if n == 0 else 0.0, 0.12))
	c.time_up.connect(func() -> void:
		_shout("TIME!", Tagg.HOT, 2.2); sound.play("slap", 1.0, 0.7); sound.play("complete", 0.7); Game.rumble(0.5, 0.5, 0.35))


func _shout(t: String, col: Color, time := 0.85) -> void:
	_big.fill = col; _big.put(t); _big.visible = true
	_big.position = Vector2(size.x * 0.5 - _big.size.x * 0.5, size.y * 0.19 - _big.size.y * 0.5); _big.rotation = deg_to_rad(-4)
	_big.slam(); _hide = time


func _process(dt: float) -> void:
	visible = contest.on()
	if not visible:
		_was = 0
		return
	if _hide > 0.0:
		_hide -= dt
		_big.modulate.a = clampf(_hide / 0.15, 0.0, 1.0)
		if _hide <= 0.0: _big.visible = false
	_clock.title.text = Contest.clock(contest.left)
	var s := ceili(contest.left)
	if s != _sec and contest.phase == Contest.Phase.RUN:
		if s <= 10 and s > 0:
			sound.play("tick", 1.0, 1.0 if s > 3 else 1.3)
			_clock.color(Style.RED if s % 2 == 0 else Style.INK); _clock.slap(-2.0)
	if s > 10 and _sec <= 10: _clock.color(Style.INK); _clock.title.add_theme_color_override("font_color", Tagg.YEL)
	_sec = s
	_tick += 1
	var angry := contest.rivals.hunter if contest.phase == Contest.Phase.COUNT else null
	if angry and not _rev.visible: _rev.put(angry.info.name, "wants revenge"); _rev.slap(3.0)
	elif not angry and _rev.visible: _rev.visible = false
	_place.visible = contest.phase in [Contest.Phase.RUN, Contest.Phase.LAST]
	if _place.visible and (_tick % 12 == 0 or _was == 0):
		var p := contest.place_now()
		if p != _was:
			_place.color(Style.GOLD if p == 1 else (Style.TEAL if p <= 3 else Style.RED))
			_place.put(Contest.nth(p)); _place.slap(4.0 if _was == 0 or p < _was else -4.0)
			if _was and p < _was: sound.play("slap", 0.5, 1.3)
			_was = p
