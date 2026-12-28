extends TestHarness
## Hoppar man lite vriden eller lutad ska bilden visa samma åkare ut i luften: ingen del får rycka mot rakt.
## Mäter det som ritas, bild för bild: brädan, hela kroppens lutning, höft, bröst, huvud och kameran.

const KEYS := ["yaw", "roll", "lut", "höft", "bröst", "huvud", "kam", "pitch"]
var log_: Array[Dictionary] = []
var _on := false
var _t := 0.0
var _y := {}
var sums: Array[Dictionary] = []


func _ready() -> void:
	process_priority = 1000 # efter åkaren och kameran


func before() -> void:
	if part.begins_with("berget"): main.course_id = "berget"


static func side(v: Vector3, tr: Vector3) -> float: # lutning i sidled mot färden, positivt = höger
	return rad_to_deg(atan2(v.dot(tr.cross(Vector3.UP)), v.y))


func sample() -> Dictionary:
	var vis: RiderVisual = main.vis
	var b := vis.global_basis.orthonormalized(); var g: bool = Game.data.goofy
	var v := rider.velocity; var ty := RiderBody.dir_yaw(v) if Vector2(v.x, v.z).length() > 0.5 else rider.heading
	var tr := RiderBody.yaw_dir(ty)
	var o := {"st": rider.state, "tr": rad_to_deg(ty), "eta": rider.land_eta}
	var nose := b.z if g else -b.z
	o.yaw = rad_to_deg(RiderBody.dir_yaw(nose)); o.roll = side(b.y, tr); o.pitch = rad_to_deg(atan2(-b.y.dot(tr), b.y.y))
	o.lut = side(b * (vis._global(vis._b["head"]).origin), tr)
	var q := vis.body_rotations()
	for k: Array in [["höft", "hips"], ["bröst", "chest"], ["huvud", "head"]]:
		var rest := vis.skel.get_bone_global_rest(vis._b[k[1]]).basis.get_rotation_quaternion()
		var r := b * Basis((q[k[1]] as Quaternion) * rest.inverse())
		o[k[0]] = rad_to_deg(RiderBody.dir_yaw(r.z)); o[k[0] + "_q"] = r.get_rotation_quaternion()
	o.kam = rad_to_deg(main.cam.yaw); o.bq = b.get_rotation_quaternion(); o.phys = rad_to_deg(RiderBody.dir_yaw(-Basis(rider.cur_q).z))
	return o


## De andra åkarna: hur mycket ändras lutningen på en bild när de lämnar snön
var _others := {}
var _jump := [0.0, ""]
var _hops := 0
func _watch_others(dt: float) -> void:
	for r: Rival in main.rivals.list:
		r.vis.show_me = true; r.vis._acc = dt; r.vis.refresh()
		var b := r.vis.global_basis.orthonormalized(); var v := r.velocity; v.y = 0.0
		var a := side(b.y, v.normalized() if v.length() > 2.0 else RiderBody.yaw_dir(r.heading))
		if _others.has(r) and _others[r][0] == RiderBody.State.GROUND and r.state == RiderBody.State.AIR and absf(r._lean0) > 0.15:
			_hops += 1
			if absf(a - _others[r][1]) > _jump[0]: _jump = [absf(a - _others[r][1]), r.info.name]
		_others[r] = [r.state, a]


func _process(dt: float) -> void:
	if main and part == "andra" and main.rivals.list.size() > 0: _watch_others(dt); return
	if not _on or main == null or main.vis == null: return
	_t += dt
	var o := sample(); o.t = _t; o.dt = dt
	for k: String in ["yaw", "höft", "bröst", "huvud", "kam", "tr", "phys"]: # sammanhängande vinklar
		if _y.has(k): o[k] = _y[k] + rad_to_deg(angle_difference(deg_to_rad(_y[k]), deg_to_rad(o[k])))
		_y[k] = o[k]
	log_.append(o)


func hop(n: String, c: Dictionary) -> Dictionary:
	Game.data.goofy = c.get("goofy", true)
	await at(c.get("s", 62.0), c.get("x", 0.0), c.v, c.get("sw", false))
	var x: float = c.get("x0", 0.0); var y: float = c.get("y0", 0.0)
	if c.has("side"): rider.brake_side = c.side
	left(x, y); if c.get("lay", false): button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await secs(c.get("before", 0.5))
	log_.clear(); _y.clear(); _t = 0.0; _on = true
	if not c.get("nopop", false):
		if c.get("lay", false): button(JOY_BUTTON_RIGHT_SHOULDER, false)
		if c.get("revert", false): button(JOY_BUTTON_B, true); await ticks(6); button(JOY_BUTTON_B, false)
		button(JOY_BUTTON_A, true); await secs(c.get("hold", 0.12))
		if c.get("rel", "vid") == "före": left(0); await ticks(8)
		button(JOY_BUTTON_A, false)
	var i := 0
	while rider.state == RiderBody.State.GROUND and i < 900: i += 1; await ticks(1)
	if c.get("rel", "vid") == "vid": left(0)
	var q := [-1]; var cb := func(k: int, _i: float) -> void: q[0] = k
	rider.landed.connect(cb); i = 0
	while rider.state == RiderBody.State.AIR and i < 600: i += 1; await ticks(1)
	left(0); await secs(0.45); rider.landed.disconnect(cb); _on = false
	button(JOY_BUTTON_RIGHT_SHOULDER, false)
	return report(n, c, q[0])


func report(n: String, _c: Dictionary, q: int) -> Dictionary:
	var a := 0
	while a < log_.size() and log_[a].st == RiderBody.State.GROUND: a += 1
	var e := a
	while e < log_.size() and log_[e].st == RiderBody.State.AIR: e += 1
	a = clampi(a, 1, log_.size() - 1); e = clampi(e, a, log_.size() - 1)
	var z: Dictionary = log_[a - 1]
	var marks: Array[int] = [a - 12, a - 1]
	for ms: float in [0.03, 0.07, 0.1, 0.15, 0.25, 0.4]: marks.append(mini(a - 1 + int(ms * 120), e - 1))
	marks.append_array([e - 1, mini(e + 4, log_.size() - 1), mini(e + 12, log_.size() - 1), mini(e + 40, log_.size() - 1)] as Array[int])
	if part not in ["svep", ""]: print("  %s | luft %.2f s, landar %d, bild vid -0.1 0 | .03 .07 .1 .15 .25 .4 slut | +.03 +.1 +.33" % [n, (e - a) / 120.0, q])
	for k: String in KEYS:
		var line := "     %-6s" % k
		for m in marks:
			var o: Dictionary = log_[clampi(m, 0, log_.size() - 1)]
			line += " %5.0f" % (o[k] - (z.tr if k in ["yaw", "höft", "bröst", "huvud", "kam"] else 0.0))
			if m == a - 1 or m == e - 1: line += " |"
		if part not in ["svep", ""]: print(line)
	# värsta vinkelfarten i de första 0,15 s jämfört med den på snön strax före
	var r := {"n": n, "q": q, "air": (e - a) / 120.0, "yaw0": z.yaw - z.tr, "roll0": z.roll, "lut0": z.lut}
	for k: String in ["yaw", "roll", "lut", "höft", "bröst", "huvud", "kam"]:
		var pre: float = (z[k] - log_[maxi(a - 7, 0)][k]) / (mini(a - 1, 6) / 120.0) if a > 1 else 0.0
		var w := 0.0; var d := 0.0
		for i in range(a, mini(a + 18, e)):
			w = maxf(w, absf((log_[i][k] - log_[i - 1][k]) * 120.0 - pre))
		d = log_[mini(a + 11, e - 1)][k] - z[k]
		r[k + "_w"] = w; r[k + "_d"] = d; r[k + "_p"] = pre
	r.land_w = 0.0; r.land_roll = 0.0
	for i in range(e + 1, mini(e + 40, log_.size())):
		r.land_w = maxf(r.land_w, absf(log_[i].yaw - log_[i - 1].yaw) * 120.0); r.land_roll = maxf(r.land_roll, absf(log_[i].roll - log_[i - 1].roll) * 120.0)
	r.turn = log_[e - 1].phys - z.phys # vridningen genom luften, och hur mycket som gick tillbaka
	var back := 0.0; var top := 0.0; var sg := signf(z.phys - log_[maxi(a - 7, 0)].phys)
	for i in range(a, e): top = maxf(top, sg * (log_[i].phys - z.phys)); back = maxf(back, top - sg * (log_[i].phys - z.phys))
	r.back = back if absf(r.turn) + top > 0.5 else 0.0
	if part == "": print("  %-34s kvar av kanten %3.0f/%3.0f  lutning %4.0f/s  vridning %4.0f/s  tillbaka %4.1f  landning %3.0f/s %3.0f/s  q%d" % [n, z.roll + r.roll_d, z.roll, maxf(r.roll_w, r.lut_w), maxf(r.yaw_w, maxf(r["höft_w"], maxf(r["bröst_w"], r.huvud_w))), r.back, r.land_w, r.land_roll, q])
	elif part != "svep": print("     efter 0,1 s / toppfart utöver snön: " + "  ".join(["yaw", "roll", "lut", "höft", "bröst", "huvud", "kam"].map(func(k: String) -> String: return "%s %.0f°/%.0f" % [k, r[k + "_d"], r[k + "_w"]])))
	sums.append(r)
	return r


## Fyra sätt att stå (regular och goofy, vanligt och switch) gånger allt man kan göra strax före ett hopp
func demands() -> void:
	for g: bool in [true, false]: for sw: bool in [false, true]:
		var who := ("goofy" if g else "regular") + (" switch" if sw else "")
		for c: Dictionary in [{"n": "rakt"}, {"n": "carve 0.3", "x0": 0.3}, {"n": "carve 0.6", "x0": 0.6}, {"n": "carve -0.6", "x0": -0.6}, {"n": "carve 0.6, släppt före", "x0": 0.6, "rel": "före"},
				{"n": "carve 1 i 20", "x0": 1.0, "v": 20.0}, {"n": "lite broms", "y0": 0.5, "side": 1.0, "rel": "håll"}, {"n": "sladd", "y0": 0.7, "side": -1.0, "rel": "håll"}, {"n": "nerlagd", "x0": 0.9, "v": 14.0, "lay": true, "before": 0.8}]:
			var d := {"v": 12.0, "goofy": g, "sw": sw}; d.merge(c, true)
			var r := await hop("%s: %s" % [who, c.n], d); r.straight = c.n == "rakt"
	var top := func(f: Callable) -> Array: # värsta värdet och var
		var w := [0.0, ""]
		for r: Dictionary in sums:
			var v: float = f.call(r)
			if v > w[0]: w = [v, r.n]
		return w
	var m: Array = top.call(func(r: Dictionary) -> float: return maxf(absf(r.roll_d), 0.0))
	check(m[0] < 6.0, "brädan ligger kvar på kanten 0,1 s efter avstampet (värst %.1f grader, %s)" % m)
	m = top.call(func(r: Dictionary) -> float: return maxf(r.roll_w, r.lut_w))
	check(m[0] < 200.0, "lutningen hoppar inte i avstampet (värst %.0f grader/s, %s)" % m)
	m = top.call(func(r: Dictionary) -> float: return maxf(r.yaw_w, maxf(r["höft_w"], maxf(r["bröst_w"], r.huvud_w))))
	check(m[0] < 480.0, "bräda, höft, bröst och huvud vrids vidare utan ryck (värst %.0f grader/s, %s)" % m)
	m = top.call(func(r: Dictionary) -> float: return r.back)
	check(m[0] < 3.0, "ingenting vrids tillbaka mot rakt i luften (värst %.1f grader, %s)" % m)
	m = top.call(func(r: Dictionary) -> float: return r.land_w)
	check(m[0] < 300.0, "brädan glider rätt efter landningen (värst %.0f grader/s, %s)" % m)
	m = top.call(func(r: Dictionary) -> float: return r.land_roll)
	check(m[0] < 240.0, "lutningen hoppar inte i landningen (värst %.0f grader/s, %s)" % m)
	m = top.call(func(r: Dictionary) -> float: return absf(r.turn) + absf(r.yaw_d) + absf(r.roll_d) if r.straight else 0.0)
	check(m[0] < 1.0, "ett rakt hopp är rakt (%.2f grader, %s)" % m)
	check(sums.all(func(r: Dictionary) -> bool: return r.q == 0), "alla landar rent")


func run() -> void:
	main.panel.visible = false
	if part == "": await demands()
	if part == "carve" or part == "berget":
		for v: float in [6.0, 12.0, 20.0]:
			for x: float in [0.35, -0.6, 1.0]:
				await hop("carve %.2f i %.0f" % [x, v], {"v": v, "x0": x})
	if part == "rel":
		for r: String in ["håll", "vid", "före"]: await hop("carve 0.6, släpp %s" % r, {"v": 12.0, "x0": 0.6, "rel": r})
		await hop("laddat, carve 0.6", {"v": 12.0, "x0": 0.6, "hold": 0.6})
		await hop("regular carve 0.6", {"v": 12.0, "x0": 0.6, "goofy": false})
		await hop("regular carve -0.6", {"v": 12.0, "x0": -0.6, "goofy": false})
		await hop("switch carve 0.6", {"v": 12.0, "x0": 0.6, "sw": true})
	if part == "tvar":
		for y: float in [0.45, 0.5, 0.6, 0.7, 0.85, 1.0]: await hop("broms %.2f" % y, {"v": 12.0, "y0": y, "side": 1.0, "rel": "håll"})
		await hop("broms 0.6 och sväng", {"v": 12.0, "x0": 0.4, "y0": 0.6})
	if part == "annat":
		await hop("rakt", {"v": 12.0})
		await hop("nerlagd", {"v": 14.0, "x0": 0.9, "lay": true, "before": 0.8})
		await hop("revert", {"v": 12.0, "revert": true, "hold": 0.05})
		await hop("revert i sväng", {"v": 12.0, "x0": 0.5, "revert": true, "hold": 0.05})
	if part == "andra":
		await at(-10.0, 0.0); main.rivals.start(8, true); await secs(0.3); main.rivals.go(); await secs(30.0)
		print("  %d hopp ur svängar" % _hops)
		check(_hops > 10 and _jump[0] < 6.0, "de andra åkarna slår inte heller över i avstampet (värst %.1f grader på en bild, %s)" % _jump)
	if part == "svep": # hur slutar det i alla möjliga små hopp
		for v: float in [6.0, 12.0, 20.0]: for h: float in [0.05, 0.12, 0.3, 0.6]:
			var line := "  svep v%.0f A%.2f:" % [v, h]
			for x: float in [0.2, 0.35, 0.5, 0.7, 0.85, 1.0]:
				for rel: String in ["vid", "före"]:
					var r := await hop("", {"v": v, "x0": x, "hold": h, "rel": rel, "before": 0.3})
					line += "  %.0f%s%s/q%d" % [absf(r.turn), "v" if rel == "vid" else "f", "(-%.0f)" % r.back if r.back > 3.0 else "", r.q]
			print(line)
	if part == "kant": # rullar ut över läppen på stora hoppet lite snett, utan att poppa, och med
		var k: SnowField.Kicker = main.course.kicker_by_id["big"]
		for x: float in [-0.5, 0.25, 0.6]:
			for np: bool in [true, false]:
				await hop("läppen %.2f %s" % [x, "utan pop" if np else "med pop"], {"s": k.lip - 14.0, "x": k.x, "v": 17.0, "x0": x, "before": 0.4 if np else 0.62, "nopop": np})
