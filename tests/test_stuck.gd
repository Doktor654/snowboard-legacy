extends TestHarness
## Man får aldrig fastna: rakt in i skog, hinder och containrar från många håll.

func run() -> void:
	seed(3)
	var worst := 0.0
	for i in 12:
		var side := -1.0 if i % 2 == 0 else 1.0
		var s := 90.0 + i * 48.0
		await at(s, main.field.center(s) + side * 19.0, 0.0)
		rider.waiting = false
		var d := Vector3(side * 0.9, 0, -0.5).normalized()
		rider.velocity = d * randf_range(6.0, 13.0)
		rider.heading = RiderBody.dir_yaw(d)
		left(side * 0.4)
		var t := 0.0; var still := 0.0; var most := 0.0
		while t < 9.0:
			await ticks(1)
			t += 1.0 / 120.0
			if t > 2.0: left(-side)
			var moving := rider.speed() > 0.6 or rider.state == RiderBody.State.BAIL
			still = 0.0 if moving or rider.waiting else still + 1.0 / 120.0
			most = maxf(most, still)
			if rider.waiting: break
		worst = maxf(worst, most)
		var gap := rider.global_position.y - rider.field.height(rider.global_position.x, rider.global_position.z)
		if gap < -0.15: check(false, "under snön vid s=%.0f" % s)
	print("  längsta stillestånd %.1f s" % worst)
	check(worst < 1.8, "fastnar aldrig i skogen: styr man nedför från stillastående kommer man loss direkt (%.1f s)" % worst)
	await at(262, 17.5, 12.0) # containern på 282
	await secs(4.0)
	check(rider.speed() > 1.0 or rider.waiting, "kommer loss från container")
