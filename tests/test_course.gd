extends TestHarness

const LEFT: Array[Vector2] = [Vector2(0, 0), Vector2(42, 0), Vector2(88, 11), Vector2(142, -9), Vector2(186, -8), Vector2(246, -8), Vector2(256, -10), Vector2(284, -10), Vector2(296, -9.5), Vector2(316, -9.5), Vector2(334, -9), Vector2(385, -8), Vector2(470, -8), Vector2(484, -7), Vector2(502, -7), Vector2(519, -4), Vector2(540, -4), Vector2(558, 0), Vector2(600, 0), Vector2(622, -9), Vector2(706, -4), Vector2(800, 0)]
const RIGHT: Array[Vector2] = [Vector2(0, 0), Vector2(42, 0), Vector2(88, 11), Vector2(142, -3), Vector2(186, 6), Vector2(206, 8), Vector2(226, 8), Vector2(250, 7), Vector2(274, 7), Vector2(293, 8.5), Vector2(318, 8.5), Vector2(338, 6), Vector2(360, 6), Vector2(388, 9), Vector2(445, 9), Vector2(486, 8), Vector2(508, 8), Vector2(529, 9), Vector2(546, 9), Vector2(561, 0.0), Vector2(600, 0), Vector2(624, 9), Vector2(706, 4), Vector2(800, 0)]

func run() -> void:
	for line: Array in [["vänster", LEFT, "left"], ["höger", RIGHT, "right"]]:
		if not runs(line[2]): continue
		var bails: Array = []; var grinds: Array = []; var airs: Array = []
		var c1 := func(c: String) -> void: bails.append("%s s=%.0f" % [c, -rider.global_position.z])
		var c2 := func(r: GrindRail) -> void: grinds.append(r.id)
		var c3 := func(q: int, i: float) -> void: if rider.air_time > 0.4: airs.append("%.0f:%.1fs/q%d/i%.0f" % [-rider.global_position.z, rider.air_time, q, i])
		rider.bailed.connect(c1); rider.grind_started.connect(c2); rider.landed.connect(c3)
		rider.place(main.course.start_pos(), 0.0)
		var bot := RideBot.new(self)
		bot.way.assign(line[1])
		var n := 0; var top := 0.0; var marks: Array = []
		while -rider.global_position.z < 706 and n < 120 * 90:
			n += 1
			await bot.drive()
			top = maxf(top, rider.speed())
			if n % 600 == 0:
				marks.append("%.0f@%.0f" % [-rider.global_position.z, rider.speed()])
		print("  linje %s: %.1f s, toppfart %.1f, s@v per 5 s: %s" % [line[0], n / 120.0, top, marks])
		print("    luft: %s\n    grinds: %s\n    bails: %s" % [airs, grinds, bails])
		check(n < 120 * 65 and n > 120 * 38, "%s linje tar lagom tid" % line[0])
		check(bails.is_empty(), "%s linje utan bail" % line[0])
		check(grinds.size() >= 4, "%s linje träffar sina rails" % line[0])
		rider.bailed.disconnect(c1); rider.grind_started.disconnect(c2); rider.landed.disconnect(c3)
	neutral()
