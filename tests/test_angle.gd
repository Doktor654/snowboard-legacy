extends "res://tests/test_carry.gd"
## Hoppar man med brädan vriden ska den hålla vinkeln i luften och landa i den, inte rätas upp.

func hop(name_: String, v: float, sx: float, sy: float, keep: bool, yaw := 0.0, sw := false) -> Dictionary:
	await start(62, 0, yaw, v)
	if sw: rider.switch_stance = true
	left(sx, sy); await secs(0.5)
	button(JOY_BUTTON_A, true); await secs(0.35)
	button(JOY_BUTTON_A, false)
	if not keep: left(0)
	var g0 := byaw(); var n := 0
	while rider.state == RiderBody.State.GROUND and n < 60:
		g0 = byaw(); n += 1; await ticks(1)
	if keep: left(0)
	var tr := RiderBody.dir_yaw(rider.velocity); var line := ""; var worst := 0.0; var last := g0; var r0 := rider.spin_rate; n = 0
	var back := 0.0; var sg := signf(r0) # vrider sig tillbaka mot rakt
	var q := [-1]; var cb := func(k: int, _i: float) -> void: q[0] = k
	rider.landed.connect(cb)
	while rider.state == RiderBody.State.AIR and n < 400:
		if n % 10 == 0: line += " %.0f" % deg(angle_difference(tr, byaw()))
		if absf(r0) > 0.2: back = maxf(back, -sg * deg(angle_difference(last, byaw())) * 120.0)
		last = byaw(); n += 1; await ticks(1)
	worst = absf(deg(angle_difference(g0, last)))
	var step := absf(deg(angle_difference(last, byaw()))); line += " |"
	for i in 40:
		if i % 8 == 0: line += " %.0f" % deg(angle_difference(tr, byaw()))
		await ticks(1)
	rider.landed.disconnect(cb)
	print("  %-26s avstamp %4.0f mot färden, rot %4.0f/s, tappar %4.0f, nedslag %3.0f, landar %d:%s" % [name_, deg(angle_difference(tr, g0)), deg(r0), worst, step, q[0], line])
	return {"off": deg(angle_difference(tr, g0)), "lost": worst, "step": step, "q": q[0], "r0": deg(r0), "back": back, "n": name_}

func run() -> void:
	var rows_: Array = []
	for sw: bool in [false, true]:
		for v: float in [4.0, 8.0, 14.0]:
			rows_.append(await hop("tvär %s%.0f" % ["switch " if sw else "", v], v, 0.4, 1.0, true, 0, sw))
	rows_.append(await hop("tvär vänster 10", 10, -0.4, 1.0, true))
	rows_.append(await hop("halvsladd 10", 10, 0.4, 0.6, true))
	rows_.append(await hop("sladd, släppt spak 10", 10, 0.4, 1.0, false))
	for sx: float in [-1.0, 0.5, 1.0]: rows_.append(await hop("carve %.1f" % sx, 12, sx, 0, true))
	var still: Array = [await hop("stilla, åt höger", 0.0, 0, 0, true, -80), await hop("stilla, åt vänster", 0.0, 0, 0, true, 80)]
	for sd: float in [1.0, -1.0]: # på tvären utan att vrida: ska hänga kvar exakt
		await start(62, 0, 0, 10); rider.brake_side = sd
		left(0, 1.0); await secs(0.6)
		still.append(await hop("på tvären %.0f" % sd, 10, 0, 1.0, true))
	var hits := 0.0; var bails := 0; var rev := 0.0; var lost := 0.0; var least := 90.0
	for r: Dictionary in rows_ + still:
		hits = maxf(hits, r.step); rev = maxf(rev, r.back); bails += 1 if r.q == 2 else 0
	for r: Dictionary in still:
		lost = maxf(lost, r.lost); least = minf(least, absf(r.off))
	check(least > 40.0, "brädan stod vriden vid avstampet (minst %.0f grader)" % least)
	check(lost < 5.0, "vriden bräda hålls genom hela hoppet (tappar högst %.1f grader)" % lost)
	check(rev < 6.0, "rotationen vänder aldrig tillbaka i luften (värst %.0f grader/s)" % rev)
	check(hits < 6.0, "nedslaget vrider inte brädan (värst %.1f grader)" % hits)
	check(bails == 0, "vriden landning blir sladd, inte krasch (%d)" % bails)
