extends TestHarness

var last_q := -1
var got: Array[int] = []

func run() -> void:
	rider.landed.connect(func(q: int, _i: float) -> void: last_q = q)
	rider.grab_started.connect(func(g: int) -> void: got.append(g))
	var dirs := {"Nose": Vector2(0, -1), "Tail": Vector2(0, 1), "Melon": Vector2(-1, 0), "Indy": Vector2(1, 0),
		"Method": Vector2(-0.7, -0.7), "Mute": Vector2(0.7, -0.7), "Stalefish": Vector2(-0.7, 0.7), "Seatbelt": Vector2(0.7, 0.7)}
	for n: String in dirs:
		await _air_up()
		var d: Vector2 = dirs[n]
		for k in 6: # spaken förs ut gradvis med lite darr, som en riktig tumme
			var f := (k + 1) / 6.0
			right(d.x * f + 0.06 * sin(k * 2.0), d.y * f + 0.05 * cos(k * 3.0))
			await ticks(2)
		trig(JOY_AXIS_TRIGGER_LEFT if n < "N" else JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await secs(0.6)
		var held := rider.grab_time
		var tw := rider.tweak
		right(0, 0)
		await until(func() -> bool: return last_q >= 0, 4)
		check(got.size() == 1 and RiderInput.GRAB_NAMES[got[0]] == n and held > 0.4 and absf(tw) > 0.8 and last_q == 0,
			"%s: %s hållen %.2f tweak %.1f landning %d" % [n, got, held, tw, last_q])
	# fel grab triggas aldrig: gränsen mellan zoner och små utslag
	await _air_up()
	right(0.35, 0.0); await secs(0.3)
	right(0.924, 0.383); await secs(0.3)
	check(got.is_empty(), "ingen grab i dödzon eller mellan zoner")
	# svep längs kanten byter inte grab
	await _air_up()
	for a in range(0, 91, 3):
		right(cos(deg_to_rad(a)), -sin(deg_to_rad(a))); await ticks(1)
	check(got.size() <= 1, "svep ger högst en grab (%s)" % [got])
	# hållen grab i landningen = bail
	await _air_up()
	right(1, 0)
	await until(func() -> bool: return last_q >= 0, 4)
	check(last_q == 2, "grab som inte släpps ger bail")
	neutral()


func _air_up() -> void:
	last_q = -1
	await at(195, 0, 16.0)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 9)
	await secs(0.15)
	got.clear()
