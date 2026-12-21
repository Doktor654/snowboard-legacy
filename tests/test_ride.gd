extends TestHarness

func run() -> void:
	# 1. rakt ner: jämn höjd mot snön, ingen sidledsglid, fart byggs
	await at(20, 0)
	left(0, -0.9)
	await ticks(10)
	left(0)
	var max_gap := 0.0
	var max_x := 0.0
	var jerk := 0.0
	var last_vy := 0.0
	for i in 120 * 8:
		await get_tree().physics_frame
		var p := rider.global_position
		if rider.state == RiderBody.State.GROUND and i > 5:
			max_gap = maxf(max_gap, absf(p.y - rider.field.height(p.x, p.z)))
			jerk = maxf(jerk, absf(rider.velocity.y - last_vy) * 120.0)
		last_vy = rider.velocity.y
		if -p.z < 125:
			max_x = maxf(max_x, absf(p.x))
	print("  fart efter 8 s: %.1f m/s, sidled %.2f, glapp %.3f, max vertikal acc %.0f, s=%.0f" % [rider.speed(), max_x, max_gap, jerk, -rider.global_position.z])
	check(rider.speed() > 10.0 and rider.speed() < 24.0, "farten byggs av lutningen")
	check(max_x < 1.2, "inget glid i sidled utan input")
	check(max_gap < 0.02, "brädan följer snön")
	# 2. carve håller farten bättre än broms
	await at(20, 0, 15.0)
	var s0 := rider.speed()
	for i in 6:
		left(0.7 if i % 2 == 0 else -0.7)
		await secs(0.8)
	var carve := rider.speed()
	print("  carve: %.1f -> %.1f m/s, slip %.0f°, lean %.0f°, x=%.1f" % [s0, carve, rad_to_deg(rider.slip), rad_to_deg(rider.lean), rider.global_position.x])
	check(carve > 11.0, "carve håller farten")
	await at(20, 0, 15.0)
	left(0, 1)
	await secs(2.0)
	check(rider.speed() < 4.0, "sladdbroms bromsar (%.1f)" % rider.speed())
	# 3. mer sladd i hård sväng i hög fart
	await at(20, 0, 9.0)
	left(0.5); await secs(0.4)
	var soft := absf(rider.slip)
	await at(20, 0, 22.0)
	left(1); await secs(0.4)
	print("  slip lugn %.1f°, hård %.1f°" % [rad_to_deg(soft), rad_to_deg(absf(rider.slip))])
	check(absf(rider.slip) > soft * 1.8, "mer sladd ju hårdare och fortare")
	# 4. revert och switch
	await at(20, 0, 12.0)
	button(JOY_BUTTON_B, true); await ticks(3); button(JOY_BUTTON_B, false)
	await secs(0.5)
	check(rider.switch_stance and rider.speed() > 11.0, "revert till switch utan att tappa fart")
	left(0.6); await secs(0.6)
	check(rider.heading < -0.2, "switch svänger åt rätt håll")
	# 5. fastnar inte: rakt in i låda med olika fart
	await at(38, -12, 5.0) # låda vid s=62? glid längs x=-12
	await secs(8.0)
	check(-rider.global_position.z > 70.0, "fastnar inte på lådan (s=%.0f, %s)" % [-rider.global_position.z, RiderBody.State.keys()[rider.state]])
	# 6. från stillastående på tvären kommer man igång
	await at(60, 3)
	rider.heading = PI * 0.5
	left(0, -1); await secs(4.0)
	check(rider.speed() > 5.0, "kommer igång från tvären (%.1f)" % rider.speed())
	neutral()
