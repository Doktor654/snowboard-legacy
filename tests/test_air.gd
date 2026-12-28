extends TestHarness

var last_q := -1
var last_imp := 0.0

func run() -> void:
	rider.landed.connect(func(q: int, i: float) -> void: last_q = q; last_imp = i)
	if runs("a"): await _jumps()
	if runs("b"): await _rotations()
	neutral()


func _jumps() -> void:
	# ollie: längre håll = högre
	var hs: Array[float] = []
	for hold: float in [0.05, 0.6]:
		await at(300, -15, 8.0)
		button(JOY_BUTTON_A, true); await secs(hold); button(JOY_BUTTON_A, false)
		var top := 0.0
		await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.2)
		while rider.state == RiderBody.State.AIR:
			top = maxf(top, rider.global_position.y - rider.field.height(rider.global_position.x, rider.global_position.z))
			await ticks(1)
		hs.append(top)
	print("  ollie kort %.2f m, lång %.2f m" % hs)
	check(hs[1] > hs[0] * 1.6 and hs[1] > 1.0, "längre håll ger högre hopp")
	# lilla hoppet rakt fram
	last_q = -1
	await at(95, -8, 11.0)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 8)
	var s0 := -rider.global_position.z
	await until(func() -> bool: return last_q >= 0, 5)
	print("  litet hopp: lämnar s=%.1f, luft %.2f s, landar s=%.1f, impact %.1f" % [s0, rider.air_time, -rider.global_position.z, last_imp])
	check(absf(s0 - 139.0) < 0.6, "släpper exakt vid läppen")
	check(last_q == 0, "rak landning är ren")
	# stora hoppet med laddad pop
	last_q = -1
	await at(150, 0, 14.0)
	left(0, -1)
	await until(func() -> bool: return -rider.global_position.z > 232, 9)
	left(0); button(JOY_BUTTON_A, true)
	await until(func() -> bool: return -rider.global_position.z > 242.5, 9)
	var v := rider.speed()
	button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 3)
	var top := 0.0
	while last_q < 0 and rider.state == RiderBody.State.AIR:
		top = maxf(top, rider.global_position.y - rider.field.height(rider.global_position.x, rider.global_position.z))
		await ticks(1)
	print("  stort hopp: in %.1f m/s, luft %.2f s, högst %.1f m, landar s=%.1f, impact %.1f" % [v, rider.air_time, top, -rider.global_position.z, last_imp])
	check(rider.air_time > 1.8, "mycket airtime")
	# buffer: släpp A strax före landning
	await at(300, -15, 8.0)
	button(JOY_BUTTON_A, true); await secs(0.5); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.3)
	button(JOY_BUTTON_A, true)
	await until(func() -> bool: return rider.land_eta < 0.06 and rider.air_time > 0.3, 3)
	button(JOY_BUTTON_A, false)
	await ticks(16)
	check(rider.state == RiderBody.State.AIR and rider.air_time < 0.14, "hopp släppt strax före landning buffras")
	# coyote: släpp A strax efter kanten
	await at(95, -8, 11.0)
	button(JOY_BUTTON_A, true)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 8)
	var vy := rider.velocity.y
	await ticks(8); button(JOY_BUTTON_A, false); await ticks(3)
	check(rider.velocity.y > vy + 2.0, "coyote time ger pop efter kanten")
	# bail -> igång inom 2 s
	var worst := 0; var each := []
	for p: Vector2 in [Vector2(300, -15), Vector2(250, -15), Vector2(420, -15), Vector2(640, 0)]:
		await at(p.x, p.y, 12.0)
		await ticks(12) # kroppen kraschar där den ritades sist: låt den hinna hit först
		var ground := rider.state == RiderBody.State.GROUND
		rider.do_bail("test")
		var t0 := 0
		while not (rider.state == RiderBody.State.GROUND and rider.recover <= 0.0) and t0 < 600:
			t0 += 1
			await ticks(1)
		each.append("%.2f%s" % [t0 / 120.0, "" if ground else " (luft)"])
		if ground: worst = maxi(worst, t0)
	print("  bail till full kontroll: %s s" % [each])
	check(worst > 0 and worst < 240, "igång inom 2 sekunder")


func _rotations() -> void:
	# spins och flips med spaken hållen olika länge
	for c: Array in [["360", 1, 0, 0.55], ["720", 1, 0, 0.95], ["-900", -1, 0, 1.4], ["backflip", 0, 1, 0.85], ["frontflip", 0, -1, 0.85], ["cork", 0.75, 0.75, 0.8]]:
		await _big(c[1], c[2], c[3])
		print("  %s: spin %.0f, flip %.0f, kvalitet %d, luft %.2f" % [c[0], rad_to_deg(rider.spin), rad_to_deg(rider.flip), last_q, rider.air_time])
		check(last_q == 0 or last_q == 1, c[0] + " går att landa")
	check(absf(rad_to_deg(rider.flip)) > 180, "diagonal ger off-axis")
	# landning i 180 blir switch
	await _big(0.5, 0, 0.12)
	check(rider.switch_stance and last_q == 0, "180 landar i switch (spin %.0f, q %d)" % [rad_to_deg(rider.spin), last_q])
	# håller man spinnet in i marken på 90 grader blir det bail
	var bails := 0
	for mag: float in [1.0, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7]:
		await _big(mag, 0, 99)
		bails += 1 if last_q == 2 else 0
	print("  bails av sju som aldrig släpper: ", bails)
	check(bails >= 1, "sned landning ger bail")


func _big(x: float, y: float, hold: float) -> void:
	last_q = -1
	await at(195, 0, 16.0)
	await until(func() -> bool: return -rider.global_position.z > 233, 9)
	button(JOY_BUTTON_A, true)
	await until(func() -> bool: return -rider.global_position.z > 242.6, 9)
	left(x, y)
	button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2)
	var n := 0
	while last_q < 0 and n < 700:
		n += 1
		if n == int(hold * 120):
			left(0)
		await ticks(1)
	neutral()
