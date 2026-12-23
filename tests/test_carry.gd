extends TestHarness
## Riktning, brädans vinkel och pågående rotation ska följa med ut i luften, i alla vinklar.

var rows: Array[Dictionary] = []
var crossed: Array[float] = []

var _ly := 0.0
var _rates: Array[float] = []

## Brädans vridning steg för steg, mätt utifrån (inte spelets egen siffra)
func _physics_process(dt: float) -> void:
	if rider == null: return
	if rider.state == RiderBody.State.GROUND:
		_rates.append(angle_difference(_ly, byaw()) / dt)
		if _rates.size() > 3: _rates.pop_front()
	_ly = byaw()

func deg(a: float) -> float:
	return rad_to_deg(a)

func byaw() -> float:
	return RiderBody.dir_yaw(-Basis(rider.cur_q).z)

func start(s: float, x: float, yaw: float, v: float) -> void:
	await at(s, x, v)
	var d := RiderBody.yaw_dir(deg_to_rad(yaw)); var n := rider.ground_n
	rider.heading = deg_to_rad(yaw)
	rider.velocity = (d - n * d.dot(n)).normalized() * v

## Mäter sista ticket på snön mot första i luften
func watch(name_: String) -> void:
	var tr := 0.0; var by := 0.0; var rate := 0.0; var v := 0.0
	var n := 0
	while rider.state == RiderBody.State.GROUND and n < 1200:
		n += 1
		tr = RiderBody.dir_yaw(rider.velocity); by = byaw(); v = Vector2(rider.velocity.x, rider.velocity.z).length()
		await ticks(1)
	rate = _rates[-1] + (_rates[-1] - _rates[-2]) if _rates.size() > 1 else 0.0 # nästa steg med samma trend
	var r := {"n": name_, "tr0": tr, "by0": by, "r0": rate, "v0": v, "tr1": RiderBody.dir_yaw(rider.velocity), "by1": byaw(),
		"r1": rider.spin_rate, "v1": Vector2(rider.velocity.x, rider.velocity.z).length()}
	left(0)
	await secs(0.2)
	r.tr2 = RiderBody.dir_yaw(rider.velocity)
	var q := [-1]
	var cb := func(k: int, _i: float) -> void: q[0] = k
	rider.landed.connect(cb)
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 5)
	await ticks(2); rider.landed.disconnect(cb)
	r.q = q[0]
	rows.append(r)

func ollie(name_: String, yaw: float, sx: float, sy: float, release: bool, revert := false) -> void:
	await start(62, clampf(yaw * 0.15, -9, 9), yaw, 13.0)
	left(sx, sy); await secs(0.45)
	button(JOY_BUTTON_A, true); await secs(0.3)
	if revert:
		button(JOY_BUTTON_B, true); await ticks(12); button(JOY_BUTTON_B, false)
	if release: left(0); await ticks(14)
	button(JOY_BUTTON_A, false)
	await watch(name_)

func run() -> void:
	if runs("flat"):
		for y: int in [-60, -30, 0, 30, 60]:
			await ollie("rakt %d grader" % y, y, 0, 0, true)
		for sx: float in [-1.0, -0.5, 0.5, 1.0]:
			await ollie("carve %.1f, släppt spak" % sx, 0, sx, 0, true)
		for sx: float in [-0.4, 0.4]:
			await ollie("sladd %.1f" % sx, 0, sx, 1.0, true)
		await ollie("mitt i en revert", 0, 0, 0, true, true)
	if runs("spin"):
		await _spin_part()
	if runs("kick"): # rullar av de byggda hoppen snett, utan pop
		for k: Array in [["small", 11.0], ["big", 16.0]]:
			var kk: SnowField.Kicker = main.course.kicker_by_id.get(k[0])
			if kk == null:
				kk = main.course.field.kickers[0]
			for y: int in [-20, -10, 0, 10, 20]:
				var back := kk.ramp + 4.0
				await start(kk.lip - back, kk.x + tan(deg_to_rad(y)) * back * 0.9, y, k[1])
				await watch("%s snett %d" % [k[0], y])
	if runs("rail"): # korsar rails och boxar på snedden, lågt över dem
		for id: String in ["side_box", "rust2", "plaza_box", "wide_box", "rust"]:
			for y: int in [-30, -18, 18, 30]:
				var rl: GrindRail = main.course.rail_by_id[id]
				var c := rl.at(rl.length * 0.5)
				var back := 7.0
				await start(-c.z - back * cos(deg_to_rad(y)), c.x + back * sin(deg_to_rad(y)) + signf(y) * 1.1, y, 13.0)
				rider.global_position.y = c.y + 1.9; rider.velocity.y = 1.9 # lika lång tid över räcket som när tyngdkraften var lägre
				rider._take_off(rider.velocity)
				var tr := RiderBody.dir_yaw(rider.velocity)
				var worst := 0.0
				while rider.state == RiderBody.State.AIR and rider.air_time < 0.55:
					worst = maxf(worst, absf(deg(angle_difference(tr, RiderBody.dir_yaw(rider.velocity)))))
					await ticks(1)
				crossed.append(worst)
				print("  över %-10s %4d grader: böjs högst %.1f, sedan %s" % [id, y, worst, RiderBody.State.keys()[rider.state]])
		check(crossed.max() < 3.0, "rails böjer inte av den som korsar snett (värst %.1f)" % crossed.max())
	for r in rows:
		print("  %-24s färd %6.1f -> %6.1f -> %6.1f | bräda %6.1f -> %6.1f | rot %5.0f -> %5.0f | fart %.1f -> %.1f | landar %d" % [r.n, deg(r.tr0), deg(r.tr1), deg(r.tr2),
			deg(r.by0), deg(r.by1), deg(r.r0), deg(r.r1), r.v0, r.v1, r.q])
	if rows.is_empty(): return
	var wt := 0.0; var wb := 0.0; var wr := 0.0; var bails := 0
	for r in rows:
		wt = maxf(wt, maxf(absf(deg(angle_difference(r.tr0, r.tr1))), absf(deg(angle_difference(r.tr0, r.tr2)))))
		wb = maxf(wb, absf(deg(angle_difference(r.by0, r.by1))))
		wr = maxf(wr, absf(deg(r.r0 - r.r1)) - absf(deg(r.r0)) * 0.12)
		bails += 1 if r.q == 2 else 0
	check(wt < 2.5, "färdriktningen bevaras (värst %.1f grader)" % wt)
	check(wb < 5.0, "brädans vinkel bevaras (värst %.1f grader)" % wb)
	check(wr < 12.0, "rotationen följer med (värst %.0f grader/s fel)" % wr)
	check(bails == 0, "landningshjälpen räddar alla (%d bail)" % bails)


## Varv i luften från stora hoppet: uppvridning och fart ska märkas
func _spin_part() -> void:
	var k: SnowField.Kicker = main.course.kicker_by_id["big"]
	var res := {}
	for c: Array in [["utan uppvridning", 17.0, 0.0], ["kort uppvridning", 17.0, 0.15], ["full uppvridning", 17.0, 0.5], ["låg fart", 9.0, 0.5], ["hög fart", 20.0, 0.5]]:
		await start(k.lip - 16.0, k.x, 0, c[1])
		if c[1] < 10.0: # låg fart: ollie på plan mark
			await start(62, 0, 0, 7.0)
		button(JOY_BUTTON_A, true)
		var go := func() -> bool: return -rider.global_position.z > (k.lip - 0.4 if c[1] > 10.0 else 70.0)
		var lead: float = c[2]
		await until(func() -> bool: return go.call() or -rider.global_position.z > (k.lip if c[1] > 10.0 else 70.4) - rider.speed() * lead - 0.4, 5)
		left(1); await until(go, 3)
		button(JOY_BUTTON_A, false)
		await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.5)
		var first := absf(rider.spin_rate)
		var peak := 0.0
		for i in 40:
			await ticks(1); peak = maxf(peak, absf(rider.spin_rate))
		res[c[0]] = [first, peak, rider.spin_gain]
		print("  %-18s start %4.0f grader/s, topp %4.0f grader/s, fartfaktor %.2f" % [c[0], deg(first), deg(peak), rider.spin_gain])
		left(0); await secs(0.3)
	check(res["full uppvridning"][0] > res["utan uppvridning"][0] * 1.4, "uppvridning ger snabbare spin")
	check(res["kort uppvridning"][0] > res["utan uppvridning"][0] and res["kort uppvridning"][0] < res["full uppvridning"][0], "längre uppvridning ger mer")
	check(res["hög fart"][1] > res["låg fart"][1] * 1.1, "mer fart ger snabbare spin")
