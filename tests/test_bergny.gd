extends TestHarness
## Bergets aktiva linje till vänster. bergny:hopp1-4 = varje kant i flera farter, med och utan avstamp: luft, smäll och ren landning.
## bergny:linje = hela linjen i naturlig fart: aldrig långt mellan grejerna. bergny:stock = stockarna går att åka. bergny:fritt = inget hårt där man landar.

func before() -> void: main.course_id = "berget"


func run() -> void:
	if part.begins_with("hopp"): await _jumps(int(part.trim_prefix("hopp")))
	elif part == "linje": await _line(false); await _line(true)
	elif part == "stock": await _logs()
	elif part == "fritt": await _free()


static func way(f: SnowField) -> Array[Vector2]:
	var w: Array[Vector2] = []
	for p in Mountain.left: w.append(Vector2(p.x, f.center(p.x) + p.y))
	return w


## Alla kanter: [namn, s, x, rampens längd]
func lips() -> Array:
	var f: SnowField = main.field; var out := []
	for o in f.shapes:
		if o is SnowField.Drift: out.append([o.id, o.s, f.center(o.s) + o.u, o.ramp])
	for id: String in main.course.kicker_by_id:
		var k: SnowField.Kicker = main.course.kicker_by_id[id]
		out.append([id, k.lip, k.x, k.ramp])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out


## Ett hopp: rakt fram i given fart från rampens fot. Svaret: [fart på kanten, luft, landning s, smäll, kvalitet, lutning där, högst över snön]
func leap(l: Array, v: float, pop: bool) -> Array:
	var f: SnowField = main.field; var out := []; var q := [-1, 0.0]; var bail := [""]
	var c := func(k: int, i: float) -> void: if rider.air_time > 0.3 and q[0] < 0: q[0] = k; q[1] = i; q.append(rider.air_time)
	var c2 := func(w: String) -> void: bail[0] = w
	rider.landed.connect(c); rider.bailed.connect(c2)
	await at(l[1] - l[3] - 4.0, l[2], v)
	var lip := 0.0; var top := 0.0
	for i in 120 * 7:
		var s := -rider.global_position.z
		if pop: button(JOY_BUTTON_A, s < l[1] - 0.07 * rider.speed() and s > l[1] - 0.6 * rider.speed())
		await ticks(1)
		if -rider.global_position.z < l[1]: lip = rider.speed()
		top = maxf(top, rider.global_position.y - f.height(rider.global_position.x, rider.global_position.z))
		if q[0] >= 0 or bail[0] != "" or i > 700: break
	button(JOY_BUTTON_A, false)
	rider.landed.disconnect(c); rider.bailed.disconnect(c2)
	var p := rider.global_position
	var deg := rad_to_deg(atan2(f.height(p.x, p.z + 1.5) - f.height(p.x, p.z - 1.5), 3.0))
	return [lip, q[2] if q.size() > 2 else 0.0, -p.z, q[1], q[0], deg, top, bail[0]]


func _jumps(part_: int) -> void:
	var all := lips(); var bad := []
	for i in all.size():
		if i % 4 != part_ - 1: continue
		var l: Array = all[i]
		for v: float in [10.0, 15.0, 20.0, 25.0]:
			for pop: bool in [false, true]:
				var r := await leap(l, v, pop)
				print("  %-12s s%4.0f in %2.0f %s: kant %4.1f m/s  luft %.2f s  högst %4.1f m  landar s%4.0f (+%2.0f m)  lutning %2.0f  smäll %4.1f  %s %s" % [l[0], l[1], v, "pop" if pop else "   ", r[0], r[1], r[6], r[2], r[2] - l[1], r[5], r[3], ["REN", "SLARVIG", "KRASCH", "ingen luft"][r[4]], r[7]])
				if r[7] != "" or r[4] == 2: bad.append("%s %.0f %s" % [l[0], v, r[7]])
	check(bad.is_empty(), "alla hopp går att landa i alla farter %s" % [bad])


func _line(pop: bool) -> void:
	var f: SnowField = main.field; var bails := []; var hits := []; var n := [0]
	var c := func(q: int, i: float) -> void: if rider.air_time > 0.4: hits.append([n[0] / 120.0, "luft", -rider.global_position.z, rider.air_time, i, q])
	var c2 := func(w: String) -> void: bails.append("%s s%.0f u%.1f" % [w, -rider.global_position.z, rider.global_position.x - f.center(-rider.global_position.z)])
	var c3 := func(g: GrindRail, _fell: bool) -> void: hits.append([n[0] / 120.0, g.id, -rider.global_position.z, 0.0, 0.0, 0])
	rider.landed.connect(c); rider.bailed.connect(c2); rider.grind_ended.connect(c3)
	rider.place(main.course.start_pos(), 0.0)
	var bot := RideBot.new(self); bot.way = way(f); bot.tuck = true; bot.calm = true
	if pop: for l: Array in lips(): if l[0] not in ["klippan", "stugan"]: bot.jumps.append(l[1] - 1.2)
	var speeds := []
	while -rider.global_position.z < main.course.finish_s - 2.0 and n[0] < 120 * 110:
		n[0] += 1; await bot.drive()
		if n[0] % 240 == 0: speeds.append("%.0f@%.0f" % [-rider.global_position.z, rider.speed()])
	var gap := 0.0; var where := ""; var last := 0.0; var ls := 0.0
	for h: Array in hits + [[n[0] / 120.0, "mål", main.course.finish_s, 0.0, 0.0, 0]]:
		var g: float = h[0] - h[3] - last
		if ls > 0.0 and g > gap: gap = g; where = "s%.0f-%.0f" % [ls, h[2]]
		last = h[0]; ls = h[2]
	print("  %s: %.1f s, luft %.1f s, längst utan något %.1f s (%s)\n    %s\n    %s\n    bails %s" % ["med avstamp" if pop else "utan", n[0] / 120.0, hits.reduce(func(a: float, h: Array) -> float: return a + h[3], 0.0), gap, where,
		" ".join(hits.map(func(h: Array) -> String: return "[%s %.0f %.1fs i%.0f q%d]" % [h[1], h[2], h[3], h[4], h[5]])), speeds, bails])
	rider.landed.disconnect(c); rider.bailed.disconnect(c2); rider.grind_ended.disconnect(c3); neutral()
	check(-rider.global_position.z > main.course.finish_s - 3.0, "linjen når sjön")
	check(bails.is_empty(), "utan att ramla")
	check(gap < 5.0, "aldrig mer än fem sekunder utan något (%.1f s)" % gap)


## Stockarna: rakt på i olika farter, upp, hela vägen och av utan att ramla
func _logs() -> void:
	for r: GrindRail in main.course.rails:
		for v: float in [12.0, 18.0, 24.0]:
			var got := [0]; var bail := []
			var c := func(_g: GrindRail) -> void: got[0] += 1
			var c2 := func(w: String) -> void: bail.append(w)
			rider.grind_started.connect(c); rider.bailed.connect(c2)
			var a := r.points[0]; var b := r.points[-1]; var bot := RideBot.new(self)
			for k in [-60.0, -10.0, 0.0, 200.0]: bot.way.append(Vector2(-a.z + k, a.x))
			await at(-a.z - 22.0, a.x, v)
			var n := 0; var on := 0
			while -rider.global_position.z < -b.z + 20.0 and n < 120 * 8:
				n += 1; await bot.drive(); on += int(rider.state == RiderBody.State.GRIND)
			rider.grind_started.disconnect(c); rider.bailed.disconnect(c2); neutral()
			check(got[0] > 0 and bail.is_empty() and on > 20, "%s i %.0f m/s: åker %.1f s på den %s" % [r.id, v, on / 120.0, bail])


## Där man landar från en kant får inget hårt stå, så långt man hinner flyga
func _free() -> void:
	await secs(0.2)
	var f: SnowField = main.field; var space := get_viewport().world_3d.direct_space_state; var hits := []
	var ball := SphereShape3D.new(); ball.radius = 1.6
	for l: Array in lips():
		if l[0] == "stugan": continue # där står stugan, det är meningen
		var d := 9.0
		while d < 62.0 and l[1] + d < main.course.finish_s - 6.0:
			var wide: bool = l[1] < 900.0 and f.shapes.any(func(o: SnowField.Shape) -> bool: return o is SnowField.Drift and o.id == l[0] and o.l > 20.0) # bred kant: folk hoppar var som helst längs den
			for k in range(0, 13):
				var e := lerpf(-38.0 - (l[2] - f.center(l[1])) if wide and d < 50.0 else -2.6, 2.6, k / 12.0) # längst flygtur från en bred kant: 47 m
				var p := Vector3(l[2] + e, 0, -(l[1] + d)); p.y = f.height(p.x, p.z) + 2.2
				var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.transform.origin = p; q.collision_mask = 2
				if space.intersect_shape(q, 1).size(): hits.append("%s +%.0f u%.0f" % [l[0], d, e])
			d += 1.5
	check(hits.is_empty(), "inget hårt i landningarna %s" % [hits])
