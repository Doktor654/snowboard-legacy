extends TestHarness
## Många krascher i olika fart, riktning, höjd och rotation. Mäter varje led i fysiken och i bild.
var phys := {}    ## led -> [värsta grader utanför, var]
var drawn := {}
var gap := 0.0; var gap_at := ""
var under := 0.0; var under_at := ""
var bend := 0.0; var bend_at := ""   ## vinkelhopp per bild vid övergången
var name_ := ""
var _q0 := {}
var _w0 := {}
var _hist: Array[Dictionary] = [] ## fysikens vinklar de senaste stegen; bilden ligger upp till två steg efter
var _kn := {}
var _hv := Vector3.INF
var jerk := 0.0; var jerk_at := ""

func _physics_process(_d: float) -> void:
	if main == null or rider == null or not rider.ragdoll or not rider.ragdoll.active or rider.ragdoll.time < 0.01: return
	var r := rider.ragdoll
	cost.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	for j: String in JointLimits.JOINTS:
		var d: Array = JointLimits.JOINTS[j]
		var a: RigidBody3D = r.body[d[0]]; var b: RigidBody3D = r.body[d[1]]
		var e := JointLimits.excess(j, a.global_basis.get_rotation_quaternion(), b.global_basis.get_rotation_quaternion())
		if e > phys.get(j, [-1.0])[0]: phys[j] = [e, "%s t%.2f %s" % [name_, r.time, JointLimits.measure(j, a.global_basis.get_rotation_quaternion(), b.global_basis.get_rotation_quaternion())]]
		var pa := a.global_transform * r._off(d[0]).affine_inverse() * (r._anchor[j][0] as Vector3)
		var pb := b.global_transform * r._off(d[1]).affine_inverse() * (r._anchor[j][1] as Vector3)
		if pa.distance_to(pb) > gap: gap = pa.distance_to(pb); gap_at = "%s %s t%.2f" % [j, name_, r.time]
	for n: String in r.body:
		var p := (r.body[n] as RigidBody3D).global_position
		var h := rider.field.height(p.x, p.z) - p.y
		if h > under: under = h; under_at = "%s %s t%.2f" % [n, name_, r.time]

func _process(_d: float) -> void:
	if main == null or rider == null or not rider.ragdoll: return
	var vis: RiderVisual = main.vis
	var q := vis.body_rotations()
	var g := vis.global_basis.get_rotation_quaternion()
	var r := rider.ragdoll
	if r.active:
		for j: String in JointLimits.JOINTS:
			var d: Array = JointLimits.JOINTS[j]
			var e := JointLimits.excess(j, q[d[0]], q[d[1]])
			if r.time > 0.31 and e > drawn.get(j, [-1.0])[0]: drawn[j] = [e, "%s t%.2f" % [name_, r.time]]
	if rider.state == RiderBody.State.BAIL and r.time < 0.33 and _q0.size():
		for n: String in Ragdoll.BONES:
			var w := (_q0[n] as Quaternion).angle_to(g * (q[n] as Quaternion))
			if r.time > 0.1: w -= maxf(0.0, _hit(n) - deg_to_rad(8.0)) # verkliga stötar mot snön räknas av
			if rad_to_deg(w) > bend: bend = rad_to_deg(w); bend_at = "%s %s t%.3f knä %.1f->%.1f" % [n, name_, r.time, rad_to_deg(_kn.get(n.right(1), 0.0)), rad_to_deg((q["thigh_" + n.right(1)] as Quaternion).angle_to(q["shin_" + n.right(1)])) if n.contains("shin") or n.contains("thigh") else 0.0]
	for s: String in ["L", "R"]: _kn[s] = (q["thigh_" + s] as Quaternion).angle_to(q["shin_" + s])
	_q0.clear(); _w0 = {}
	for n: String in Ragdoll.BONES: _w0[n] = (r.body[n] as RigidBody3D).global_basis.get_rotation_quaternion()
	_hist.append(_w0)
	if _hist.size() > 4: _hist.pop_front()
	for n: String in Ragdoll.BONES: _q0[n] = g * (q[n] as Quaternion)

## Största vridningen på ett fysiksteg bland de senaste, för en kroppsdel eller dess ben (knät ritas från höft och vrist)
func _hit(n: String) -> float:
	var m := 0.0
	var a: Array = ["thigh_" + n.right(1), "shin_" + n.right(1)] if n.contains("thigh") or n.contains("shin") else [n]
	for k in range(1, _hist.size()):
		for b: String in a: m = maxf(m, (_hist[k - 1][b] as Quaternion).angle_to(_hist[k][b]))
	return m

func bail(n: String) -> void:
	name_ = n; _hist.clear()
	var v0 := rider.velocity
	rider.do_bail("test")
	await ticks(2)
	var v1 := rider.ragdoll.velocity()
	if (v1 - v0).length() > jerk: jerk = (v1 - v0).length(); jerk_at = "%s %.1f->%.1f" % [n, v0.length(), v1.length()]
	var got_up := await until(func() -> bool: return rider.state != RiderBody.State.BAIL, 8.0)
	if not got_up: print("  fastnade: ", n)
	_stuck += 0 if got_up else 1
	await secs(0.2)
var _stuck := 0
var cost: Array[float] = []
var count := 0

func run() -> void:
	seed(int(OS.get_environment("FRO")) if OS.has_environment("FRO") else 7)
	rider.ragdoll.luck = int(OS.get_environment("FRO")) # FRO=n: samma krascher med annan slump
	if runs("ground"):
		for v: float in [2.0, 7.0, 12.0, 17.0, 22.0]:
			for x: float in [-1.0, 0.0, 1.0]:
				await at(340, 3, v, x > 0.0); left(x); await secs(0.35); left(0)
				await bail("mark %.0f m/s kant %.0f" % [v, x]); count += 1
	if runs("air"):
		for v: float in [8.0, 14.0, 20.0]:
			for sp: float in [-10.0, 0.0, 6.0]:
				for fl: float in [-6.0, 0.0, 6.0]:
					await at(340, 3, v, fl > 0.0); await secs(0.1)
					rider.global_position.y += 2.5; rider.velocity.y += 2.0
					rider._go(RiderBody.State.AIR); rider.spin_rate = sp; rider.flip_rate = fl
					await ticks(24)
					await bail("luft %.0f m/s spin %.0f flip %.0f" % [v, sp, fl]); count += 1
	if runs("hard"): # hög höjd, sidled, baklänges och in i stolpar
		for k in 14:
			var a := TAU * k / 14.0
			await at(340, 3, 10.0); await secs(0.05)
			rider.global_position.y += 1.0 + k * 0.5
			rider.velocity = Vector3(sin(a), -0.6, -cos(a)) * (8.0 + k)
			rider._go(RiderBody.State.AIR); rider.spin_rate = randf_range(-12, 12); rider.flip_rate = randf_range(-8, 8)
			await ticks(3)
			await bail("vilt %d" % k); count += 1
	if runs("grab"):
		for g in 8:
			await at(340, 3, 14.0); rider.global_position.y += 5.0; rider._go(RiderBody.State.AIR); rider.spin_rate = 5.0
			await ticks(3); rider.grab = (g + 1) as RiderInput.Grab
			for i in 40: rider.grab = (g + 1) as RiderInput.Grab; await ticks(1)
			await bail("grab %d" % (g + 1)); count += 1
	var wp := 0.0; var wd := 0.0
	for j: String in phys:
		if phys[j][0] > 0.5 or drawn.get(j, [0.0])[0] > 0.5: print("  %-11s fysik +%.1f (%s)  bild +%.1f (%s)" % [j, phys[j][0], phys[j][1], drawn.get(j, [0.0, ""])[0], drawn.get(j, [0.0, ""])[1]])
		wp = maxf(wp, phys[j][0]); wd = maxf(wd, drawn.get(j, [0.0])[0])
	print("  krascher %d | led isär %.1f cm (%s) | under snön %.1f cm (%s)" % [count, gap * 100, gap_at, under * 100, under_at])
	print("  övergång: vinkel %.1f grader/bild (%s) | fartändring %.2f m/s (%s)" % [bend, bend_at, jerk, jerk_at])
	cost.sort(); print("  fysiktid per steg i krasch: median %.2f ms, 99%% %.2f ms (budget 8.3)" % [cost[cost.size() / 2], cost[int(cost.size() * 0.99)]])
	var wild := part == "hard" # skjuts iväg i upp till 22 m/s: enstaka bilder får glappa mer (mätt över tolv slumpfrön)
	check(wp < (7.0 if wild else 5.0), "ingen led förbi gränsen i fysiken (värst %.1f grader)" % wp)
	check(wd < (2.0 if wild else 1.0), "ingen led förbi gränsen i bild (värst %.1f grader)" % wd)
	check(gap < (0.10 if wild else 0.04), "lederna sitter ihop (%.1f cm)" % (gap * 100))
	check(under < (0.15 if wild else 0.05), "inget under snön (%.1f cm)" % (under * 100))
	check(jerk < 1.0, "farten följer med (%.2f m/s)" % jerk)
	check(bend < 15.0, "mjuk övergång (%.1f grader på en bild)" % bend)
	check(_stuck == 0, "reser sig alltid")
