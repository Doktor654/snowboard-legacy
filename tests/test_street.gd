extends TestHarness
## Alla tre linjerna genom Slaskköping, plus kanter, trappor och bygget av banan

const LINES := {
	"hard": [[[0, 0], [34, -4], [52, -3], [76, 1.2], [124, 1.5], [153, -11], [222, -11], [262, -8], [292, -7], [330, -7], [368, -11.5], [434, -11.5], [453, -2.9], [600, -2.5]], [97.0, 161.0, 193.0, 302.0, 394.4, 463.5]],
	"mid": [[[0, 0], [52, 0], [96, 7], [130, 7], [166, -5], [262, -5], [296, 2], [340, 2], [380, -8], [440, -2], [466, 3], [600, 3]], [109.8, 202.7, 240.5, 313.7, 394.7, 478.7]],
	"easy": [[[0, 0], [20, 8], [52, 7], [98, 12.5], [120, 12.5], [165, 1], [238, 1], [298, 11], [330, 11], [380, 2], [408, 0], [436, 0], [468, 8.5], [500, 8.5], [600, 4]], []],
}

func run() -> void:
	if runs("form"): _form()
	if runs("wall"): await _wall()
	for i in 5:
		if runs("wild%d" % i): await _wild(i)
	for k: String in LINES:
		if runs(k): await _line(k)
	neutral()


func _form() -> void:
	var f: SnowField = main.field
	check(main.course.id == "street" and main.course.rails.size() == 13, "gatan är byggd")
	check(f.ground(0, 33.99) - f.ground(0, 34.02) > 2.9, "taket slutar tvärt")
	check(f.ground(9, 33.99) - f.ground(9, 34.02) < 0.05, "till höger finns en ramp ner")
	var low := INF
	for r in main.rails:
		for i in 40:
			var p: Vector3 = r.at(r.length * i / 39.0)
			low = minf(low, p.y - f.ground(p.x, -p.z))
	var st: float = preload("res://tests/test_course.gd").steps(f)
	check(st < 0.03, "inga trappsteg på hoppens sidor (%.2f m)" % st)
	check(low > 0.2, "inget räcke går ner i marken (lägst %.2f)" % low)
	for id: String in Course.LIST: # marken byggs radvis och ska bli exakt samma som den fysiken läser
		var c := Course.new(); c.id = id
		var g := c.load_field(); var xs := PackedFloat32Array(range(-60, 61)); var worst := 0.0
		for s: float in [-20.0, 20.0, 34.002, 60.3, 113.7, 200.1, 214.6, 310.2, 394.99, 395.01, 402.3, 484.2, 540.0]:
			var row := g.heights(xs, s)
			for i in xs.size(): worst = maxf(worst, absf(row[i] - g.height(xs[i], -s)))
		check(worst < 0.001, "%s: rad och punkt ger samma höjd (%.5f)" % [id, worst])
		c.free()
	check(main.session.challenges.list.is_empty() and main.session._key("best_score") == "best_score_street", "egna rekord, backens utmaningar är inte med")


## Krascher in i husväggen, rakt och snett: kroppen ska studsa och falla ihop, inte skjutas iväg
func _wall() -> void:
	var f: SnowField = main.field
	var peak := 0.0; var out := 0.0; var crashes := 0; var bad: Array = []
	for i in 24:
		var side := -1.0 if i % 2 else 1.0
		var s := 60.0 + (i * 37) % 440
		await at(s, f.center(s) + side * (f.half(s) - 3.5), 0.0)
		rider.waiting = false
		var d := Vector3(side, 0, -0.05 - 0.25 * (i % 4)).normalized()
		rider.velocity = d * (10.0 + i % 5 * 2.0); rider.heading = RiderBody.dir_yaw(d)
		if i % 3 == 0: rider.velocity.y = 4.0; rider._take_off(rider.velocity)
		var top := 0.0; var fell := false; var y0 := rider.global_position.y # mätt från starten: marken kan falla undan
		for n in 300:
			await get_tree().physics_frame
			var p := rider.global_position
			fell = fell or rider.state == RiderBody.State.BAIL
			top = maxf(top, p.y - y0); out = maxf(out, absf(p.x - f.center(-p.z)) - f.half(-p.z))
		peak = maxf(peak, top); crashes += int(fell)
		if top > 3.0: bad.append("s%.0f typ%d %.1f m" % [s, i % 12, top])
	print("  vägg: %d krascher, högst %.1f m, längst in %.2f m, %s" % [crashes, peak, out, bad])
	check(crashes > 12 and peak < 3.5 and out < 2.6, "krasch i vägg: kroppen studsar och faller ihop")


## Kör som en galning: slumpad styrning, hopp och butters. Ingen ska hamna utanför gatan eller fastna.
func _wild(i: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11 + i
	var f: SnowField = main.field
	var worst := 0.0; var deep := 0.0; var still := 0; var top := 0; var runs_ := 0
	main.session.restart_top()
	for n in 120 * 100:
		if n % 40 == 0:
			left(rng.randf_range(-1, 1), rng.randf_range(-1.0, 0.4)); button(JOY_BUTTON_A, rng.randf() < 0.45)
			trig(JOY_AXIS_TRIGGER_RIGHT, 1.0 if rng.randf() < 0.1 else 0.0)
		await get_tree().physics_frame
		var p := rider.global_position; var s := -p.z
		var out := absf(p.x - f.center(s)) - f.half(s)
		if out > 2.0 and worst <= 2.0: print("  ute: s=%.1f x=%.1f ut=%.2f läge=%s tid=%.2f fart=%s var=%s" % [s, p.x, out, RiderBody.State.keys()[rider.state], rider.time_in_state, rider.velocity, rider.prev_pos])
		worst = maxf(worst, out)
		deep = maxf(deep, f.height(p.x, p.z) - p.y)
		still = still + 1 if rider.velocity.length() < 0.6 and rider.state != RiderBody.State.BAIL else 0
		top = maxi(top, still)
		if main.session.done or s > 540.0: runs_ += 1; main.session.restart_top()
	var far := runs_ * 534.0 - rider.global_position.z
	print("  vild %d: %d hela åk (%.0f m), längst ut %.1f m från kanten, stilla som mest %.1f s" % [i, runs_, far, worst, top / 120.0])
	check(worst < 2.6 and deep < 1.0, "vild %d: stannar på gatan (%.2f, %.2f)" % [i, worst, deep])
	check(top < 120 * 5 and far > 250.0, "vild %d: fastnar inte" % i)


func _line(k: String) -> void:
	var bails: Array = []; var grinds: Array = []; var airs: Array = []; var stuck := 0
	var c1 := func(c: String) -> void: bails.append("%s s=%.0f x=%.1f" % [c, -rider.global_position.z, rider.global_position.x])
	var c2 := func(r: GrindRail) -> void: grinds.append(r.id)
	var c3 := func(q: int, i: float) -> void: if rider.air_time > 0.35: airs.append("%.0f:%.1fs/q%d/i%.0f" % [-rider.global_position.z, rider.air_time, q, i])
	rider.bailed.connect(c1); rider.grind_started.connect(c2); rider.landed.connect(c3)
	main.session.restart_top()
	var bot := RideBot.new(self)
	for p: Array in LINES[k][0]: bot.way.append(Vector2(p[0], p[1]))
	bot.jumps.assign(LINES[k][1])
	var n := 0; var marks: Array = []
	while not main.session.done and n < 120 * 90:
		n += 1
		await bot.drive()
		if n % 240 == 0: marks.append("%.0f@%.0f" % [-rider.global_position.z, rider.speed()])
		stuck = stuck + 1 if rider.speed() < 1.0 and rider.state == RiderBody.State.GROUND else 0
		if stuck > 600: break
	print("  linje %s: %.1f s, poäng %d, s@v: %s" % [k, n / 120.0, main.session.tracker.total, marks])
	print("    luft: %s\n    grinds: %s\n    bails: %s" % [airs, grinds, bails])
	check(main.session.done and n > 120 * 27 and n < 120 * 70, "%s: i mål på lagom tid" % k)
	check(bails.is_empty(), "%s: utan bail" % k)
	check(grinds.size() >= {"hard": 4, "mid": 1, "easy": 5}[k], "%s: träffar sina räcken (%d)" % [k, grinds.size()])
	rider.bailed.disconnect(c1); rider.grind_started.disconnect(c2); rider.landed.disconnect(c3)
