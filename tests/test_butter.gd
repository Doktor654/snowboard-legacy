extends TestHarness
## Butters: pressa nos och svans, snurra, landa i en press, poppa ur. Delarna smooth körs i 144 bilder/s.
const RT := JOY_AXIS_TRIGGER_RIGHT
const LT := JOY_AXIS_TRIGGER_LEFT
var tricks: Array[Dictionary] = []
var bails: Array[String] = []
var starts := 0
# jämnhet, mätt i bilden
var _on := false
var _skip := 4
var _rot: Array[Quaternion] = []
var _bone := {}
var _pos: Array[Vector3] = []
var _q := Quaternion.IDENTITY
var _yaw_v := 0.0
var _st := -1
var _since := 0
var _w_bone := 0.0; var _w_bone_at := ""
var _w_pos := 0.0; var _w_pos_at := ""
var _w_yaw := 0.0; var _w_yaw_at := ""
var _w_foot := 0.0; var _w_low := 0.0
var _w_joint := 0.0; var _w_joint_at := ""
var _what := ""
var _each := {}


func run() -> void:
	main.session.tracker.trick_landed.connect(func(t: Dictionary) -> void: tricks.append(t))
	rider.bailed.connect(func(c: String) -> void: bails.append(c))
	rider.butter_started.connect(func() -> void: starts += 1)
	rider.teleported.connect(func() -> void: _skip = 5)
	if runs("still"): await _still()
	if runs("ride"): await _ride()
	if runs("spin"): await _spin()
	if runs("land"): await _landing()
	if runs("pop"): await _pops()
	if runs("smooth"): await _smooth()
	if runs("bail"): await _bail()
	check(bails.is_empty(), "inga bails (%s)" % [bails])
	neutral()


func travel_axis() -> float: ## Grader mellan brädan och färden, 0..90
	var b := -Basis(rider.cur_q).z; b.y = 0
	var v := rider.velocity; v.y = 0
	var a := rad_to_deg(b.angle_to(v))
	return minf(a, 180.0 - a)


func board_yaw() -> float:
	return RiderBody.dir_yaw(-Basis(rider.cur_q).z)


func contact() -> Vector3:
	return rider.global_position + rider.focus


# ------------------------------------------------------------------

func _still() -> void:
	await at(14, 0); await secs(0.2)
	var p0 := rider.global_position
	for tr: Array in [[RT, "nos"], [LT, "svans"]]:
		trig(tr[0], 1.0); await secs(1.2)
		check(rider.butter and rider.flex > 0.95, "stillastående %s: brädan böjs (%.2f)" % [tr[1], rider.flex])
		check(rider.waiting and rider.global_position.distance_to(p0) < 0.02, "står kvar i backen")
		trig(tr[0], 0.0); await secs(0.6)
		check(not rider.butter and absf(rider.flex) < 0.02 and rider.waiting, "släppt: rak bräda, väntar fortfarande")
	check(tricks.is_empty(), "att bara stå och trycka ger inga poäng")
	trig(RT, 1.0); await secs(0.5)
	var c0 := contact(); var drift := 0.0
	left(1); var n := 0
	while absf(rider.butter_angle) < TAU - 0.5 and n < 600:
		n += 1; await ticks(1)
		drift = maxf(drift, contact().distance_to(c0))
	print("  360 på stället: %.2f s, änden flyttade sig %.1f cm" % [n / 120.0, drift * 100.0])
	check(n < 300, "snurrar runt på stället")
	check(drift < 0.08, "snurrar kring änden som är nere")
	left(0); trig(RT, 0.0); await secs(0.1)
	check(tricks.size() == 1 and tricks[0].name == "Nose Butter 360", "räknas som Nose Butter 360 (%s)" % [tricks.map(func(t: Dictionary) -> String: return "%s %d" % [t.name, t.points])])
	await secs(2.0)
	check(not rider.waiting and rider.speed() > 2.0, "åker iväg efteråt (%.1f m/s)" % rider.speed())
	await at(14, 0); trig(LT, 1.0); await secs(0.5); button(JOY_BUTTON_A, true); await secs(0.4); button(JOY_BUTTON_A, false)
	check(await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.1), "poppar ur från stillastående")
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3)
	# saktar man in går det också
	await at(62, 0, 0.8); trig(LT, 1.0); await secs(1.5)
	check(rider.butter and rider.speed() < 0.05, "nästan stilla: pressen håller kvar en")


func _ride() -> void:
	var deep: Array[float] = []
	for d: float in [0.3, 0.6, 1.0]:
		await at(62, 0, 10.0); trig(RT, d); await secs(0.7); deep.append(rider.flex)
	print("  djup vid 0.3 / 0.6 / 1.0 tryck: %.2f %.2f %.2f" % deep)
	check(deep[0] > 0.15 and deep[1] > deep[0] + 0.2 and deep[2] > deep[1] + 0.2 and deep[2] > 0.95, "djupet följer trycket")
	for sw: bool in [false, true]:
		for tr: Array in [[RT, 1.0, "Nose Butter"], [LT, -1.0, "Tail Butter"]]:
			await at(62, 0, 10.0, sw); await secs(0.2)
			tricks.clear()
			var v0 := rider.speed()
			trig(tr[0], 1.0); await secs(0.8)
			var side := signf(rider.focus.dot(rider.velocity))
			check(rider.butter and side == tr[1], "%s%s: rätt ände nere" % ["switch " if sw else "", tr[2]])
			check(rider.speed() > v0 - 0.5, "farten lever (%.1f -> %.1f)" % [v0, rider.speed()])
			trig(tr[0], 0.0); await secs(0.5)
			check(tricks.size() == 1 and tricks[0].name == ("Switch " if sw else "") + tr[2], "namn: %s" % [tricks.map(func(t: Dictionary) -> String: return "%s %d" % [t.name, t.points])])
			check(rider.switch_stance == sw and travel_axis() < 4.0, "samma håll efteråt")
	# foten närmast änden i snön är den låga, oavsett regular/goofy och switch
	var right_foot := 0
	for goofy: bool in [false, true]:
		Game.data.goofy = goofy
		for sw: bool in [false, true]:
			for tr: JoyAxis in [RT, LT]:
				await at(62, 0, 10.0, sw); await secs(0.1); trig(tr, 1.0); await secs(0.7)
				var vis: RiderVisual = main.vis
				var f := {}
				for s in RiderVisual.SIDES: f[s] = vis.skel.global_transform * vis.skel.get_bone_global_pose(vis._b["foot_" + s]).origin
				var low := "L" if (f.L as Vector3).dot(rider.ground_n) < (f.R as Vector3).dot(rider.ground_n) else "R"
				var near := "L" if (f.L as Vector3).distance_to(contact()) < (f.R as Vector3).distance_to(contact()) else "R"
				var hips := vis.skel.global_transform * vis.skel.get_bone_global_pose(vis._b.hips).origin
				if low == near and absf((f.L - f.R as Vector3).dot(rider.ground_n)) > 0.15 and (hips - rider.global_position).dot(rider.focus) > 0.15: right_foot += 1
	Game.data.goofy = false
	check(right_foot == 8, "rätt fot nere och höften över den, regular/goofy/switch (%d av 8)" % right_foot)
	await at(62, 0, 10.0); await secs(0.2)
	tricks.clear(); trig(RT, 1.0); await secs(0.12); trig(RT, 0.0); await secs(0.4)
	check(tricks.is_empty(), "ett litet pet ger inget")
	# byte direkt från nos till svans
	await at(62, 0, 10.0); trig(RT, 1.0); await secs(0.6); trig(RT, 0.0); trig(LT, 1.0); await secs(0.7)
	check(rider.butter and not rider.butter_nose and rider.flex > 0.9 and rider.focus.dot(rider.velocity) < 0.0, "från nos till svans i ett svep")
	# lite spak svänger, utan snurr
	await at(62, 0, 10.0); trig(RT, 1.0); await secs(0.5); var h := rider.heading; left(0.45); await secs(0.7)
	check(rad_to_deg(angle_difference(rider.heading, h)) > 3.0 and absf(rider.butter_angle) < 0.15, "lite spak svänger (%.0f grader)" % rad_to_deg(angle_difference(rider.heading, h)))


func _spin() -> void:
	for sp: float in [10.0, 3.0]:
		for dir: float in [1.0, -1.0]:
			for goal: float in [PI, TAU, 3.0 * PI]:
				for tr: Array in [[RT, "Nose"], [LT, "Tail"]]:
					await at(62, 0, sp); await secs(0.1); tricks.clear()
					trig(tr[0], 1.0); await secs(0.3); left(dir)
					await until(func() -> bool: return absf(rider.butter_angle) > goal - 0.55, 4)
					left(0); trig(tr[0], 0.0); await secs(0.7)
					var turns := int(round(goal / PI))
					var want := "%s Butter %d" % [tr[1], turns * 180]
					var ok: bool = tricks.size() == 1 and tricks[0].name == want and rider.switch_stance == (turns % 2 == 1) and travel_axis() < 6.0 and signf(rider.butter_angle) == -dir
					check(ok, "%s åt %s i %d m/s: %s, switch %s, snett %.0f" % [want, "höger" if dir > 0.0 else "vänster", int(sp), tricks.map(func(t: Dictionary) -> String: return "%s %d" % [t.name, t.points]), rider.switch_stance, travel_axis()])
	# släpp var som helst i snurren: alltid närmaste håll, aldrig ett ryck
	for k in 7:
		await at(62, 0, 11.0); trig(LT, 1.0); await secs(0.3); left(1)
		var a := 0.4 + k * 0.45
		await until(func() -> bool: return absf(rider.butter_angle) > a, 4)
		left(0); trig(LT, 0.0); await secs(0.7)
		check(travel_axis() < 6.0 and rider.speed() > 8.0 and rider.velocity.normalized().dot(Vector3.FORWARD) > 0.9, "släppt vid %.0f grader: rak, switch %s, %.1f m/s" % [rad_to_deg(a), rider.switch_stance, rider.speed()])


func _jump() -> void:
	await at(300, -15, 9.0)
	button(JOY_BUTTON_A, true); await secs(0.6); button(JOY_BUTTON_A, false)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.3)


func _landing() -> void:
	for tr: Array in [[RT, 1.0, "nos"], [LT, -1.0, "svans"]]:
		await _jump(); await secs(0.2); trig(tr[0], 1.0)
		await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await ticks(2)
		check(rider.butter and rider.flex > 0.1, "landar i %s (böjd %.2f redan vid nedslaget)" % [tr[2], rider.flex])
		await secs(0.35)
		check(rider.flex > 0.9 and rider.focus.dot(rider.velocity) * tr[1] > 0.0, "sjunker ner i pressen (%.2f)" % rider.flex)
		neutral(); await secs(0.4)
	# 180 in i en butter och vidare runt
	tricks.clear(); await at(300, -15, 9.0)
	button(JOY_BUTTON_A, true); await secs(0.6); left(1); button(JOY_BUTTON_A, false); await secs(0.35); left(0); trig(LT, 1.0)
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await secs(0.2); left(1)
	await until(func() -> bool: return absf(rider.butter_angle) > PI - 0.5, 3); left(0); trig(LT, 0.0); await secs(0.4)
	print("  ", tricks.map(func(t: Dictionary) -> String: return "%s %d" % [t.name, t.points]), " combo x", main.session.tracker.multiplier())
	check(tricks.size() == 2 and tricks[0].kind == "air" and tricks[1].name.ends_with("Butter 180") and main.session.tracker.multiplier() == 2, "hopp och butter hänger ihop i en combo")
	# avtryckaren tweakade en grab: släpps den strax efter graben blir det ingen butter
	await _jump(); starts = 0; right(1, 0); await secs(0.15); trig(RT, 1.0); await until(func() -> bool: return rider.land_eta < 0.14, 3)
	check(rider.grab != RiderInput.Grab.NONE, "grabben håller"); right(0); await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3)
	await ticks(6); trig(RT, 0.0); await secs(0.4)
	check(starts == 0, "kvarhängande tweak blir ingen butter av misstag")
	await _jump(); starts = 0; right(1, 0); await secs(0.15); trig(RT, 1.0); await until(func() -> bool: return rider.land_eta < 0.14, 3)
	right(0); await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await secs(0.3)
	check(starts == 1 and rider.butter, "håller man kvar blir det en butter strax efter")


func _pops() -> void:
	var top: Array[float] = []
	for tr: Array in [[-1, 0.0], [RT, 1.0], [LT, 1.0]]:
		await at(62, 0, 8.0)
		if tr[0] >= 0: trig(tr[0], tr[1])
		await secs(0.5); button(JOY_BUTTON_A, true); await secs(0.6); button(JOY_BUTTON_A, false)
		await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.2)
		neutral(); var hi := 0.0
		while rider.state == RiderBody.State.AIR:
			hi = maxf(hi, rider.global_position.y - rider.field.height(rider.global_position.x, rider.global_position.z)); await ticks(1)
		top.append(hi)
	print("  ollie %.2f m, ur nospress %.2f m, ur svanspress %.2f m" % top)
	check(top[1] > top[0] * 1.2 and top[2] > top[0] * 1.2, "böjen ger extra pop")
	# snurren följer med ut
	await at(62, 0, 9.0); tricks.clear(); trig(RT, 1.0); await secs(0.35); button(JOY_BUTTON_A, true); left(1)
	await until(func() -> bool: return absf(rider.butter_angle) > 2.6, 3)
	var before := rider.swing_v; button(JOY_BUTTON_A, false); left(0); trig(RT, 0.0)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.2)
	print("  snurr i pressen %.1f, i luften %.1f rad/s" % [before, rider.spin_rate])
	check(rider.spin_rate < -4.0, "snurren följer med ut i luften")
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await secs(0.3)
	print("  ", tricks.map(func(t: Dictionary) -> String: return "%s %d" % [t.name, t.points]))
	check(tricks.size() == 2 and tricks[0].kind == "butter" and tricks[1].kind == "air", "butter och hopp blir två trick i samma combo")
	# poppad på tvären utan spak: vinkeln hålls hela vägen, och tillbaka ner i en press utan ryck
	for back: bool in [false, true]:
		await at(62, 0, 9.0); trig(RT, 1.0); await secs(0.35); left(1)
		await until(func() -> bool: return absf(rider.butter_angle) > 0.6, 3); left(0); await secs(0.5); button(JOY_BUTTON_A, true); await secs(0.3); button(JOY_BUTTON_A, false)
		await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.2)
		var a0 := travel_axis(); var a1 := a0
		if not back: trig(RT, 0.0)
		var y1 := 0.0
		while rider.state == RiderBody.State.AIR:
			a1 = travel_axis(); y1 = board_yaw(); await ticks(1)
		var step := absf(rad_to_deg(angle_difference(y1, board_yaw())))
		print("  på tvären ur pressen: %.0f grader i avstampet, %.0f före nedslaget, nedslaget vrider %.1f, sladd %.2f, butter %s" % [a0, a1, step, rider.brake, rider.butter or rider.swing != 0.0])
		check(a0 > 40.0 and absf(a1 - a0) < 6.0, "vinkeln ur pressen hålls i luften")
		check(step < 3.0, "nedslaget vrider inte brädan")
		await secs(0.3); check(rider.butter == back, "landar i %s" % ("press" if back else "sladd")); neutral(); await secs(0.6)
		check(travel_axis() < 8.0, "rätar ut sig efteråt")
	# ut över en kant mitt i en press
	var k: SnowField.Kicker = main.course.kicker_by_id["small"]
	await at(k.lip - 12, k.x, 12.0); trig(LT, 1.0)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.air_time > 0.35, 4)
	check(not rider.butter, "pressen släpper när man flugit ut över kanten"); trig(LT, 0.0)
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 4)


## En smäll mitt i en press: ragdollen tar över utan att flyga iväg, och man kommer igång igen
func _bail() -> void:
	for tr: JoyAxis in [RT, LT]:
		await at(62, 0, 9.0); trig(tr, 1.0); await secs(0.3); left(1); await secs(0.35)
		rider.do_bail("test"); var top := 0.0
		for i in 60:
			await ticks(1); top = maxf(top, rider.velocity.length())
		print("  bail ur press: högsta fart %.1f m/s, böj %.2f, benens fel %.1f mm" % [top, rider.flex, main.vis.foot_error() * 1000.0])
		check(top < 13.0 and not rider.butter and absf(rider.flex) < 0.05, "lugn övergång till ragdoll")
		neutral(); await secs(3.0)
		check(rider.state == RiderBody.State.GROUND and rider.swing == 0.0 and rider.focus.length() < 0.01, "igång igen")
	bails.clear()


# ------------------------------------------------------------------ jämnt i bild

func _smooth() -> void:
	_on = true
	_what = "stilla"; await at(14, 0); await secs(0.3); trig(RT, 1.0); await secs(0.7); left(1); await secs(1.3); left(0); await secs(0.2); trig(RT, 0.0); await secs(1.2)
	_what = "stilla släppt mitt i"; await at(14, 0); await secs(0.3); trig(LT, 1.0); await secs(0.5); left(-1); await secs(0.55); trig(LT, 0.0); left(0); await secs(1.2)
	_what = "åk"; await at(62, 0, 11.0); await secs(0.4)
	for tr: JoyAxis in [RT, LT]:
		trig(tr, 1.0); await secs(0.6); trig(tr, 0.0); await secs(0.5)
	_what = "byte"; trig(RT, 1.0); await secs(0.5); trig(RT, 0.0); trig(LT, 1.0); await secs(0.6); trig(LT, 0.0); await secs(0.4)
	for i in 5:
		_what = "släppt i snurr %d" % i; await at(62, 0, 5.0 + i * 3.0); await secs(0.4); trig(LT if i % 2 else RT, 1.0); await secs(0.35); left(1.0 if i % 2 else -1.0); await secs(0.35 + i * 0.13)
		trig(RT, 0.0); trig(LT, 0.0); left(0); await secs(0.8)
	_what = "landning"
	for tr: JoyAxis in [RT, LT]:
		await _jump(); await secs(0.2); trig(tr, 1.0); await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await secs(0.6); left(1); await secs(0.4)
		button(JOY_BUTTON_A, true); await secs(0.3); button(JOY_BUTTON_A, false); trig(tr, 0.0); left(0); await secs(0.2)
		await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await secs(0.5)
	_what = "pop i switch"; await at(62, 0, 10.0, true); await secs(0.3); trig(LT, 1.0); await secs(0.5); button(JOY_BUTTON_A, true); await secs(0.3); button(JOY_BUTTON_A, false); await secs(0.1); trig(LT, 0.0)
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3); await secs(0.4)
	_on = false
	for k: String in _each: print("    ", k, " ", _each[k])
	print("  ben: %s  | plats: %s  | vridning: %s | led: %s" % [_w_bone_at, _w_pos_at, _w_yaw_at, _w_joint_at])
	check(_w_bone < 700.0, "inga ben hoppar (%.0f grader/s per bild)" % _w_bone)
	check(_w_pos < 2.2, "åkaren rycker inte i bild (%.2f cm)" % _w_pos)
	check(_w_yaw < 200.0, "brädan vrids utan hack (%.0f grader/s per bild)" % _w_yaw)
	check(_w_foot < 0.004, "fötterna sitter i bindningarna (%.1f mm)" % (_w_foot * 1000.0))
	check(_w_joint < 6.0, "lederna håller sig inom gränserna (%.1f grader över)" % _w_joint)


func _process(dt: float) -> void:
	if not _on or dt <= 0.0: return
	var vis: RiderVisual = main.vis
	if rider.state != _st: _st = rider.state; _since = 0
	_since += 1
	var c: Camera3D = main.cam
	_pos.append(c.global_transform.affine_inverse() * vis.global_position)
	if _pos.size() > 3: _pos.pop_front()
	var q := vis.global_basis.get_rotation_quaternion()
	var yv := rad_to_deg(angle_difference(_q.get_euler().y, q.get_euler().y)) / dt
	var at_ := "%s %s+%d" % [_what, RiderBody.State.keys()[_st], _since]
	if _skip > 0:
		_skip -= 1; _bone.clear(); _pos.clear()
	else:
		if _pos.size() == 3 and _since > 8:
			var j := (_pos[2] - _pos[1] * 2.0 + _pos[0]).length() * 100.0
			if j > _w_pos: _w_pos = j; _w_pos_at = at_
		if _since > 8 and absf(yv - _yaw_v) > _w_yaw: _w_yaw = absf(yv - _yaw_v); _w_yaw_at = at_
		for i in _rot.size():
			var d := _rot[i].inverse() * vis._rot[i]
			var w := rad_to_deg(wrapf(d.get_angle(), -PI, PI)) * d.get_axis().normalized() / dt if absf(d.w) < 0.999999 else Vector3.ZERO
			if _bone.has(i) and (w - (_bone[i] as Vector3)).length() > _each.get(_what, [0.0])[0]:
				_each[_what] = [snappedf((w - (_bone[i] as Vector3)).length(), 1.0), vis.skel.get_bone_name(i), RiderBody.State.keys()[_st], _since, snappedf(rider.flex, 0.01), rider.butter]
			if _bone.has(i) and (w - (_bone[i] as Vector3)).length() > _w_bone:
				_w_bone = (w - (_bone[i] as Vector3)).length(); _w_bone_at = "%s %s" % [vis.skel.get_bone_name(i), at_]
			_bone[i] = w
		_w_foot = maxf(_w_foot, vis.foot_error())
		var r := vis.body_rotations()
		for j: String in JointLimits.JOINTS:
			var d: Array = JointLimits.JOINTS[j]
			var pa: Quaternion = r[d[0]] if d[0] != "board" else vis.foot_board(j.right(1)).basis.get_rotation_quaternion()
			var e := JointLimits.excess(j, pa, r[d[1]])
			if e > _w_joint: _w_joint = e; _w_joint_at = "%s %s" % [j, at_]
	_rot = vis._rot.duplicate(); _q = q; _yaw_v = yv
