extends TestHarness

const Course_ := preload("res://tests/test_course.gd")
var S: Session
var names: Array[String] = []
var got: Array[String] = []

func run() -> void:
	S = main.session
	S.tracker.trick_landed.connect(func(t: Dictionary) -> void: if t.name != "": names.append("%s=%d" % [t.name, t.points]))
	S.challenges.completed.connect(func(c: Dictionary) -> void: got.append(c.id))
	if runs("run"): await _run_part()
	if runs("jumps"): await _jump_part()
	if runs("chain"): await _chain_part()
	if runs("rules"): await _rules_part()
	neutral()


func _run_part() -> void:
	# First Tracks
	S.restart_top()
	var bot := RideBot.new(self)
	bot.way.assign(Course_.RIGHT)
	var n := 0
	while not S.done and n < 120 * 70:
		n += 1; await bot.drive()
	check("tracks" in got, "First Tracks: hela banan utan bail")
	check("rusty" in got, "Rusty: 50-50 hela första railet")
	print("  åkets poäng %d, tricks %s" % [S.tracker.total, names])
	names.clear()


func _jump_part() -> void:
	# Warmed Up
	await _air("small", Vector2(1, 0), 0.32, Vector2.ZERO, 0.0)
	check("warm" in got, "Warmed Up: ren 360 (%s)" % [names]); names.clear()
	# Send It
	await _air("big", Vector2(1, 0), 1.25, Vector2(1, 0), 0.0)
	check("send" in got, "Send It: 720 med grab (%s)" % [names]); names.clear()
	# Method Acting
	await _air("big", Vector2.ZERO, 0.0, Vector2(-0.7, -0.7), 1.0)
	check("method" in got, "Method Acting (%s)" % [names]); names.clear()


func _chain_part() -> void:
	# Sideways
	await _from(290, -9.5, 12.0)
	var bot := RideBot.new(self); bot.way = [Vector2(280, -9.5), Vector2(400, -9.5)]
	await _drive_until(bot, func() -> bool: return rider.state == RiderBody.State.GRIND, 5)
	trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
	await _drive_until(bot, func() -> bool: return rider.state == RiderBody.State.GROUND, 5)
	await secs(0.2)
	check("sideways" in got, "Sideways: boardslide på box (%s)" % [names]); names.clear()
	# Backwards Day: 180 på lilla hoppet, sedan ollie-180
	await _air("small", Vector2(0.6, 0), 0.1, Vector2.ZERO, 0.0, false)
	await secs(0.15)
	button(JOY_BUTTON_A, true); await secs(0.5); left(1); button(JOY_BUTTON_A, false)
	await secs(0.25); left(0)
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3)
	await secs(0.2)
	check("backwards" in got, "Backwards Day (%s)" % [names]); names.clear()
	# The Long Way: stora hoppet -> box -> box -> långa railet
	await _air("big", Vector2.ZERO, 0.0, Vector2(1, 0), 0.0, false)
	bot = RideBot.new(self); bot.way.assign(Course_.LEFT)
	var rev := false
	var n := 0
	while -rider.global_position.z < langa + 62.0 and n < 120 * 25:
		n += 1
		if S.tracker.combo_left < 0.35 and rider.state == RiderBody.State.GROUND and not rev:
			rev = true; button(JOY_BUTTON_B, true)
		elif rev and rider.state != RiderBody.State.GROUND:
			rev = false; button(JOY_BUTTON_B, false)
		await bot.drive()
	check("longway" in got, "The Long Way (%s)" % [names]); names.clear()


func _rules_part() -> void:
	# poängregler
	S.restart_top()
	S.tracker._add({"kind": "air", "name": "360", "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})
	S.tracker._add({"kind": "air", "name": "360", "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})
	check(S.tracker.combo_points == 700, "samma trick igen ger mindre (%d)" % S.tracker.combo_points)
	rider.do_bail("test")
	check(S.tracker.total == 0 and S.tracker.combo.is_empty(), "combo försvinner vid bail")
	# marker
	await _from(300, 0, 10.0)
	left(0.5); await secs(0.5); left(0)
	var p := rider.global_position
	button(JOY_BUTTON_BACK, true); await ticks(3); button(JOY_BUTTON_BACK, false)
	await secs(1.0)
	button(JOY_BUTTON_Y, true); await ticks(3); button(JOY_BUTTON_Y, false)
	await ticks(3)
	check(rider.global_position.distance_to(p) < 1.0 and rider.speed() < 0.1, "Y tar mig till markern, stillastående")
	# utanför banan
	rider.place(Vector3(38, 0, -300), 0.0)
	rider.waiting = false
	var back := await until(func() -> bool: # håll spaken utåt hela tiden
		left(0.0 if rider.velocity.x > 1.5 else 1.0)
		return rider.waiting or rider.field.off_piste(rider.global_position.x, rider.global_position.z) < 1.0, 8.0)
	left(0)
	check(back, "återställs utanför banan")


func _from(s: float, x: float, v: float) -> void:
	neutral(); await ticks(2)
	S.done = false; rider.inp.enabled = true
	await at(s, x, v)


func _drive_until(bot: RideBot, cond: Callable, max_s: float) -> void:
	for i in int(max_s * 120):
		if cond.call():
			return
		await bot.drive()


func _air(kick: String, stick: Vector2, hold: float, grab: Vector2, tw: float, settle := true) -> void:
	var k: SnowField.Kicker = main.course.kicker_by_id[kick]
	await _from(k.s0 - 22, k.x, 16.0)
	S.tracker.reset_run()
	await until(func() -> bool: return -rider.global_position.z > k.lip - 9.0, 6)
	button(JOY_BUTTON_A, true)
	await until(func() -> bool: return -rider.global_position.z > k.lip - 0.6, 6)
	left(stick.x, stick.y); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 1)
	await secs(0.08)
	right(grab.x, grab.y); trig(JOY_AXIS_TRIGGER_RIGHT, tw)
	var n := 0
	while rider.state == RiderBody.State.AIR and n < 600:
		n += 1
		if n == int(hold * 120): left(0)
		if rider.land_eta < 0.25: right(0, 0); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
		await ticks(1)
	left(0); right(0, 0); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
	if settle: await secs(0.3)
