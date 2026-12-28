extends TestHarness

## vänster = stora hoppet, långa räcket, båda megahoppen och Ormen. höger = räckena och Trossen. utanfor = runt megahoppen på vänster sida
const LEFT: Array[Vector2] = [Vector2(0, 0), Vector2(42, 0), Vector2(88, 11), Vector2(142, -9), Vector2(186, -8), Vector2(236, -8), Vector2(256, -9.4), Vector2(280, -9.5), Vector2(300, -9.5), Vector2(325, -9.5), Vector2(338, -9), Vector2(394, -9), Vector2(478, -8.5), Vector2(492, -7), Vector2(514, -7), Vector2(530, -4), Vector2(550, -4), Vector2(578, -0.2), Vector2(588, 0), Vector2(652, 1.6), Vector2(698, 0), Vector2(870, 0), Vector2(894, 0), Vector2(960, 0), Vector2(988, 0), Vector2(1225, 0), Vector2(1340, 0)]
const RIGHT: Array[Vector2] = [Vector2(0, 0), Vector2(42, 0), Vector2(88, 11), Vector2(142, -3), Vector2(186, 6), Vector2(206, 8), Vector2(226, 8), Vector2(250, 7), Vector2(274, 7), Vector2(291, 8.5), Vector2(321, 8.5), Vector2(336, 6), Vector2(362, 6), Vector2(388, 10), Vector2(470, 10), Vector2(496, 8), Vector2(526, 8), Vector2(540, 9), Vector2(560, 9), Vector2(600, 11), Vector2(660, 12), Vector2(702, 16), Vector2(800, 16), Vector2(880, 12), Vector2(896, 11), Vector2(983, 11), Vector2(993, 16.5), Vector2(1020, 17.5), Vector2(1160, 16), Vector2(1225, 3), Vector2(1340, 0)]
const SIDE: Array[Vector2] = [Vector2(0, 0), Vector2(42, 0), Vector2(88, 11), Vector2(142, -9), Vector2(186, -3), Vector2(240, -1.5), Vector2(276, -1), Vector2(324, -1), Vector2(350, -3), Vector2(394, -9), Vector2(480, -9), Vector2(520, -9.5), Vector2(596, -12), Vector2(655, -13), Vector2(690, -16.5), Vector2(714, -16.5), Vector2(860, -14), Vector2(894, -11), Vector2(982, -11), Vector2(1018, -17.5), Vector2(1098, -17.5), Vector2(1165, -14), Vector2(1225, -3), Vector2(1340, 0)]

func run() -> void:
	check(steps(main.field) < 0.03, "inga trappsteg på hoppens sidor (%.2f m)" % steps(main.field))
	for line: Array in [["vänster", LEFT, "left"], ["höger", RIGHT, "right"], ["utanför", SIDE, "side"]]:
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
		while -rider.global_position.z < main.course.finish_s and n < 120 * 90:
			n += 1
			await bot.drive()
			top = maxf(top, rider.speed())
			if n % 600 == 0:
				marks.append("%.0f@%.0f" % [-rider.global_position.z, rider.speed()])
		print("  linje %s: %.1f s, toppfart %.1f, s@v per 5 s: %s" % [line[0], n / 120.0, top, marks])
		print("    luft: %s\n    grinds: %s\n    bails: %s" % [airs, grinds, bails])
		check(n < 120 * 65 and n > 120 * 28, "%s linje tar lagom tid" % line[0])
		check(bails.is_empty(), "%s linje utan bail" % line[0])
		check(grinds.size() >= 4, "%s linje träffar sina rails" % line[0])
		rider.bailed.disconnect(c1); rider.grind_started.disconnect(c2); rider.landed.disconnect(c3)
	neutral()


## Ingen kant på ett hopp får vara ett trappsteg uppåt: då skjuts man rakt upp i hög fart
static func steps(f: SnowField) -> float:
	var worst := 0.0
	for k in f.kickers:
		for i in 61:
			var x := k.x + lerpf(-k.reach, k.reach, i / 60.0)
			worst = maxf(worst, f.height(x, -(k.lip + 0.01)) - f.height(x, -(k.lip - 0.01)))
	return worst
