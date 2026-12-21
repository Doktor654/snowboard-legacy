extends TestHarness

var ended: Array = []
var bail := false
var last_q := -1

func run() -> void:
	rider.grind_ended.connect(func(_r: GrindRail, fell: bool) -> void: ended.append(fell))
	rider.bailed.connect(func(_c: String) -> void: bail = true)
	rider.landed.connect(func(q: int, _i: float) -> void: last_q = q)
	# 50-50 hela vägen med balans
	await _onto(300, 6.0, 0.35)
	check(rider.state == RiderBody.State.GRIND, "magnetism fångar railet 35 cm fel")
	check(not rider.grind.is_slide(), "rak bräda ger 50-50")
	var v0 := rider.speed()
	await _balance()
	print("  50-50: in %.1f ut %.1f m/s, slut %s" % [v0, rider.speed(), ended])
	check(ended == [false], "50-50 genom hela railet")
	check(rider.speed() > v0 * 0.95, "farten bevaras")
	await until(func() -> bool: return last_q >= 0, 3)
	check(last_q == 0 and not bail, "ren landning efter railet")
	# boardslide via RT och ut
	await _onto(300, 6.0, 0.0)
	trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
	check(rider.grind.is_slide(), "RT vrider till boardslide")
	await _balance()
	await until(func() -> bool: return last_q >= 0 or bail, 3)
	check(last_q == 0 or last_q == 1, "boardslide landar (q %d)" % last_q)
	# boardslide direkt ur 90 graders spin
	await _onto(300, 6.0, 0.0, 0.7)
	check(rider.state == RiderBody.State.GRIND, "in med spin")
	print("  vinkel in %.0f°, slide %s" % [rad_to_deg(rider.grind.turn_to), rider.grind.is_slide()])
	# hopp av mitt på
	await _onto(300, 6.0, 0.0)
	button(JOY_BUTTON_A, true); await secs(0.25); left(1, 0)
	var vy := rider.velocity.y
	button(JOY_BUTTON_A, false)
	await ticks(4)
	check(rider.state == RiderBody.State.AIR and rider.velocity.y > vy + 2.0 and rider.spin_rate < -1.0, "A hoppar av med spin")
	left(0)
	await until(func() -> bool: return last_q >= 0 or bail, 3)
	# utan balans faller man, men oftast utan bail
	var fell := 0; var bails := 0; var secs_on: Array[String] = []
	for i in 8:
		await _onto(300, 6.0, 0.0)
		await until(func() -> bool: return rider.state != RiderBody.State.GRIND, 5)
		secs_on.append("%.1f" % rider.grind.time)
		fell += 1 if ended.has(true) else 0
		bails += 1 if bail else 0
	print("  utan input: %d/8 föll, %d bail, tider %s" % [fell, bails, secs_on])
	check(bails < 8, "liten snedhet glider av utan bail")
	# full spak åt sidan = bail
	var hard_fell := 0; var hard_bail := 0
	for i in 8:
		await _onto(300, 6.0, 0.0)
		left(1)
		await until(func() -> bool: return rider.state != RiderBody.State.GRIND, 5)
		hard_fell += 1 if bail or ended.has(true) else 0
		hard_bail += 1 if bail else 0
	print("  full spak: %d/8 föll, %d bail" % [hard_fell, hard_bail])
	check(hard_fell >= 4 and hard_bail >= hard_fell - 1, "rejält sned ger bail")
	# box
	await _onto(340, -6.0, 0.2)
	check(rider.state == RiderBody.State.GRIND, "boxen fångar")
	await _balance()
	check(ended == [false], "50-50 över boxen")
	neutral()


func _onto(s: float, x: float, off: float, spin := 0.0) -> void:
	await at(s - 7.0, x + off, 13.0)
	ended.clear(); bail = false; last_q = -1
	button(JOY_BUTTON_A, true); await secs(0.12)
	left(spin); button(JOY_BUTTON_A, false)
	await secs(0.12)
	if spin == 0.0:
		left(0)
	await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 1.5)
	left(0)


func _balance() -> void:
	var n := 0
	while rider.state == RiderBody.State.GRIND and n < 900:
		n += 1
		var g := rider.grind
		left(clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1, 1))
		await ticks(1)
	left(0)
