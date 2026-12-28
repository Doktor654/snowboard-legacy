extends TestHarness
## Letar hack: tvära fartändringar, kantbyten, lutningar och ben som hoppar. 144 bilder/s.
const C := preload("res://tests/test_course.gd")
var _rot: Array[Quaternion] = []
var _speed := {} ## ben -> förra vinkelfarten
var _worst: Array = [] ## [grader/s-ändring, text]
var _bq := Quaternion.IDENTITY
var _bw := Vector3.ZERO
var _board: Array = []
var _v := -1.0
var _acc := 0.0
var _speeds: Array = []
var _st := -1
var _since := 0
var _skip := 6

func _process(dt: float) -> void:
	if main == null or rider == null or main.vis == null or dt <= 0.0: return
	var vis: RiderVisual = main.vis
	if rider.state != _st: _st = rider.state; _since = 0
	_since += 1
	if _skip > 0 or rider.state == RiderBody.State.BAIL or rider.recover > 0.0:
		_skip -= 1; _rot = vis._rot.duplicate(); _bq = vis.global_basis.get_rotation_quaternion(); _speed.clear(); _bw = Vector3.ZERO; return
	var where := "s%.0f %s+%d" % [-rider.global_position.z, RiderBody.State.keys()[_st], _since]
	for i in _rot.size():
		var d := _rot[i].inverse() * vis._rot[i]
		var w := rad_to_deg(wrapf(d.get_angle(), -PI, PI)) * d.get_axis().normalized() / dt if absf(d.w) < 0.999999 else Vector3.ZERO
		if _speed.has(i):
			_note(_worst, (w - (_speed[i] as Vector3)).length(), "%s %s" % [vis.skel.get_bone_name(i), where])
		_speed[i] = w
	_rot = vis._rot.duplicate()
	var q := vis.global_basis.get_rotation_quaternion()
	var bd := _bq.inverse() * q
	var bw := rad_to_deg(wrapf(bd.get_angle(), -PI, PI)) * bd.get_axis().normalized() / dt if absf(bd.w) < 0.999999 else Vector3.ZERO
	if _since > 8: # själva nedslaget får kännas
		_note(_board, (bw - _bw).length(), where)
	_bw = bw; _bq = q

func _physics_process(dt: float) -> void:
	if rider == null: return
	var s := rider.speed()
	if _v >= 0.0 and rider.state == RiderBody.State.GROUND and rider.time_in_state > 0.02 and rider.recover <= 0.0 and _skip <= 0:
		_note(_speeds, absf(s - _v) / dt, "s%.0f+%.2fs %.1f->%.1f" % [-rider.global_position.z, rider.time_in_state, _v, s])
	_v = s if rider.state == RiderBody.State.GROUND else -1.0

func _note(l: Array, v: float, t: String) -> void:
	if l.size() < 400 or v > l[-1][0]:
		l.append([v, t]); l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		if l.size() > 400: l.pop_back()

func top(l: Array, n: int) -> String:
	var o := PackedStringArray()
	var seen := {}
	for e: Array in l:
		var k: String = (e[1] as String).get_slice("+", 0)
		if seen.has(k): continue
		seen[k] = true; o.append("%s %.0f" % [e[1], e[0]])
		if o.size() >= n: break
	return ", ".join(o)

func run() -> void:
	rider.bailed.connect(func(c: String) -> void: print("  bail: %s s%.0f fart %.1f kvalitet %.2f" % [c, -rider.global_position.z, rider.bail_from.length(), rider.air_time]))
	rider.teleported.connect(func() -> void: _skip = 6; _v = -1.0)
	if runs("ride"):
		var bot := RideBot.new(self); bot.way.assign(C.LEFT)
		while -rider.global_position.z < 640.0: await bot.drive()
	if runs("edges"): # tvära kantbyten, broms, tuck, revert, ollie och grabs
		await at(60, 0, 14.0)
		for x: float in [1.0, -1.0, 1.0, -1.0, 0.0]: left(x); await secs(0.55)
		left(0, 1); await secs(0.5); left(0, -1); await secs(0.8); left(0)
		button(JOY_BUTTON_B, true); await ticks(8); button(JOY_BUTTON_B, false); await secs(0.6)
		for g: Vector2 in [Vector2(1, 0), Vector2(-0.7, -0.7)]:
			await at(stora.s0 - 30.0, stora.x, 17.0)
			button(JOY_BUTTON_A, true); left(0.25)
			await until(func() -> bool: return -rider.global_position.z > stora.s0 - 12.0, 4); left(0)
			await until(func() -> bool: return -rider.global_position.z > stora.lip - 0.6, 4); left(1); await ticks(2)
			button(JOY_BUTTON_A, false); await secs(0.3); right(g.x, g.y); await secs(0.8); left(0); right(0)
			await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 4); await secs(0.8)
	print("  ben, ändring i vridfart per bild (grader/s): ", top(_worst, 14))
	print("  bräda: ", top(_board, 10))
	print("  fart m/s²: ", top(_speeds, 8))
	check(_worst[0][0] < 700.0, "inga ben hoppar (värst %.0f)" % _worst[0][0])
	check(_board[0][0] < 360.0, "brädan hoppar inte (värst %.0f)" % _board[0][0])
	check(_speeds[0][0] < 14.0, "inga tvära fartändringar (värst %.1f)" % _speeds[0][0])
