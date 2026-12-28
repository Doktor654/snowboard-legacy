extends TestHarness
## Tricken med riktiga knappar: namn, poäng och att de gamla inte ändrats. tricks:air, tricks:rail, tricks:snow, tricks:real

var names: Array[String] = []
var list: Array[Dictionary] = []
var bail := false

func run() -> void:
	main.session.tracker.trick_landed.connect(func(t: Dictionary) -> void:
		if t.name != "": names.append(t.name); list.append(t))
	rider.bailed.connect(func(_c: String) -> void: bail = true)
	if runs("air"): await _air()
	if runs("rail"): await _rail()
	if runs("snow"): await _snow()
	if runs("real"): await _real()
	neutral()


func _air() -> void:
	var T := TrickTracker
	var base := {"flips": 1, "spin": 720, "back": true, "grabs": {}, "tweaked": {}, "switch": false}
	check(T._air_name(base) == "Cork 720" and T._air_name(base.merged({"front": true}, true)) == "Rodeo 720" and T._air_name(base.merged({"back": false}, true)) == "Misty 720"
		and T._air_name(base.merged({"back": false, "spin": 540}, true)) == "McTwist 540" and T._air_name(base.merged({"flips": 2, "spin": 720}, true)) == "Double Cork 1080", "cork, rodeo, misty och mctwist")
	check(T._air_name(base.merged({"flips": 0, "spin": 360, "grabs": {"Indy": 1.0, "Melon": 1.0}}, true)) == "360 Indy Melon", "två grabbar i samma hopp som förut")
	var dirs := {"Rocket Air": Vector2(0, -1), "Bloody Dracula": Vector2(0, 1), "Truck Driver": Vector2(-1, 0), "Crail": Vector2(1, 0),
		"Nuclear": Vector2(-0.7, -0.7), "Japan": Vector2(0.7, -0.7), "Roast Beef": Vector2(-0.7, 0.7)}
	var i := 0
	for n: String in dirs:
		await _jump()
		var d: Vector2 = dirs[n]; i += 1
		if i % 2: button(JOY_BUTTON_RIGHT_SHOULDER, true)
		right(d.x, d.y); await secs(0.2)
		button(JOY_BUTTON_RIGHT_SHOULDER, true); await secs(0.5) # varannan gång trycks RB först när graben redan sitter
		button(JOY_BUTTON_RIGHT_SHOULDER, false); await secs(0.1) # och greppet ligger kvar när RB släpps
		var err: float = main.vis.grab_error(); var two: bool = main.vis._grab_two
		right(0, 0); await _down()
		check(names == [n] and err < 0.06 and not bail, "%s (%s, handen %.0f mm från brädan%s)" % [n, names, err * 1000.0, ", två händer" if two else ""])
	await _jump(); right(1, 0); await secs(0.5); right(0, 0); await _down()
	check(names == ["Indy"], "utan RB är det en vanlig Indy (%s)" % [names])
	await _jump(false); left(-1); await until(func() -> bool: return absf(rider.spin) > 1.0, 1.0); left(1); await until(func() -> bool: return absf(rider.spin) < 0.6 and rider.spin_rate < 0.0, 1.0); left(-0.6); await until(func() -> bool: return rider.spin_rate > -0.4, 0.3); left(0); await _down() # stanna snurren, hoppet är längre än förr
	check(names.size() == 1 and names[0].contains("Shifty") and not bail, "shifty: ut och tillbaka (%s)" % [names])


func _jump(up := true) -> void:
	await at(stora.s0 - 14.0, stora.x, 19.0)
	names.clear(); list.clear(); bail = false
	await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
	await secs(0.12 if up else 0.02)


func _down() -> void:
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4); await ticks(2)


func _rail() -> void:
	for way: Array in [[0.0, "50-50"], [-1.0, "Nosepress"], [1.0, "5-0"]]:
		await _onto(); await _hold(0.1, 0.0); await _hold(0.9, way[0]); await _off()
		check(" ".join(names).contains(way[1]) and not bail, "%s (%s, böjd %.1f)" % [way[1], names, rider.flex])
	for way: Array in [[0.0, "Boardslide"], [-1.0, "Noseslide"], [1.0, "Tailslide"]]:
		await _onto(); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0); await _hold(0.9, way[0])
		var sh := rider.grind.shift; await _off()
		check(" ".join(names).contains(way[1]) and not bail and absf(absf(sh) - (0.0 if way[0] == 0.0 else 0.55)) < 0.06, "%s (%s, brädan skjuten %.2f m)" % [way[1], names, sh])
	for s: float in [-1.0, 1.0]: # in snett från sidan med bakänden över räcket
		var got := false
		for y: float in [0.0, 1.0]:
			rider.place(Vector3(6.0, 0, -300.0), 0.0); rider.waiting = false; names.clear(); bail = false
			var r: GrindRail = main.course.rail_by_id["rust2"]
			rider.global_position = r.at(1.0) + Vector3(s * -0.5, 0.25, 0); rider.velocity = Vector3(s * 1.6, -0.5, -12.0)
			rider._take_off(rider.velocity); rider.air_yaw = s * PI * 0.5; rider.cur_q = rider._air_q(); rider.air_time = 0.3
			await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 0.5)
			await _hold(0.45, y); await _off()
			got = names.any(func(n: String) -> bool: return n.contains("Lipslide" if y == 0.0 else "Bluntslide"))
			check(got, "%s från %s (%s)" % ["lipslide" if y == 0.0 else "bluntslide", "vänster" if s > 0 else "höger", names])
	var tr: TrickTracker = main.session.tracker
	await _onto(); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0); await _hold(0.5, 0.0)
	for on: float in [1.0, -1.0]:
		tr._air = {"slid": true, "on_dir": on, "switch": false, "grabs": {}, "tweaked": {}}
		rider.spin = -4.6; rider.flip = 0.0
		check(tr._air_name(tr._air_info(0.6)) == ("Pretzel 270" if on > 0.0 else "270 Out"), "270 ut ur en boardslide (%s)" % tr._air_name(tr._air_info(0.6)))
	tr._air = {"switch": false, "grabs": {}, "tweaked": {}}
	check(tr._air_name(tr._air_info(0.6, true)) == "270 On", "270 in på räcket")
	tr._air = {}; await _off()
	# spaken som hållit en press ska inte ge en flip efter räcket
	await _onto(); await _hold(9.0, -1.0); left(0, -1); await secs(0.2)
	check(rider.state != RiderBody.State.AIR or absf(rider.flip_rate) < 0.5, "ingen flip när räcket tar slut (%.1f)" % rider.flip_rate)
	left(0); await _off()


func _onto() -> void:
	await at(langa - 12.0, 0, 13.0) # snörampen upp på det långa räcket
	names.clear(); bail = false
	await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.5)


func _hold(time: float, y: float) -> void:
	var n := 0
	while rider.state == RiderBody.State.GRIND and n < time * 120:
		n += 1; var g := rider.grind
		left(clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1, 1), y); await ticks(1)
	left(0)


func _off() -> void:
	await _hold(9.0, 0.0); await _down()


## Snurrarna från avstamp till landning, bara med knapparna
func _real() -> void:
	for w: Array in [["Rodeo 360", Vector2(-0.75, 0.75), 0.6], ["Misty 360", Vector2(0.75, -0.75), 0.6], ["McTwist 540", Vector2(0.75, -0.75), 1.15]]:
		await at(stora.s0 - 14.0, stora.x, 19.0); names.clear(); bail = false; button(JOY_BUTTON_A, true)
		await until(func() -> bool: return rider.global_position.z < 5.0 - stora.lip or rider.state == RiderBody.State.AIR, 6); button(JOY_BUTTON_A, false)
		await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2); left(w[1].x, w[1].y); await secs(w[2]); left(0); await _down()
		check(names == [w[0]] and not bail, "%s med spaken (%s)" % [w[0], names])
	for w: Array in [["270 Out", 1.0], ["Pretzel 270", -1.0]]: # RT vrider åt höger, sedan samma håll eller tvärtom
		await _onto(); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0); await _hold(0.5, 0.0)
		button(JOY_BUTTON_A, true); await _hold(0.35, 0.0); button(JOY_BUTTON_A, false); left(w[1]); await secs(0.5); left(0); await _down()
		check(w[0] in names and not bail, "%s ut från räcket (%s)" % [w[0], names])
	var r: GrindRail = main.course.rail_by_id["long"]
	for rt in [true, false]: # RT på väg in siktar på tvären, utan RT är allt som förut
		await at(langa - 12.0, 0, 13.0); names.clear(); bail = false; button(JOY_BUTTON_A, true)
		await until(func() -> bool: return rider.global_position.z < r.points[0].z + 2.2 or rider.state != RiderBody.State.GROUND, 4.0); button(JOY_BUTTON_A, false)
		if rt: trig(JOY_AXIS_TRIGGER_RIGHT, 1)
		left(1); await secs(0.35 if rt else 0.4); left(0); await _down(); trig(JOY_AXIS_TRIGGER_RIGHT, 0) # 0.35 låg precis på gränsen mellan 180 och 360
		check(rider.state == RiderBody.State.GRIND and rider.grind.is_slide() == rt and names == ["270 On" if rt else "360"], "%s in på räcket (%s)" % ["270 med RT" if rt else "360 utan RT", names]); await _off()
	for w: Array in [["Boardslide", 1.0], ["Lipslide", -1.0]]: # från vänster sida: mot räcket eller bort från det
		rider.place(Vector3(r.at(6.0).x - 1.6, 0, r.at(6.0).z + 13.0), 0.0); rider.waiting = false; await ticks(3)
		var d := (r.at(9.0) - rider.global_position) * Vector3(1, 0, 1); rider.velocity = d.normalized() * 13.0; rider.heading = RiderBody.dir_yaw(d)
		names.clear(); bail = false; button(JOY_BUTTON_A, true); await secs(0.45); button(JOY_BUTTON_A, false); await until(func() -> bool: return rider.state == RiderBody.State.AIR, 0.5)
		trig(JOY_AXIS_TRIGGER_RIGHT, 1); left(w[1]); await secs(0.12); left(0); await _down(); trig(JOY_AXIS_TRIGGER_RIGHT, 0); await _hold(0.6, 0.0); await _off()
		check(w[0] in names and not bail, "%s från sidan (%s)" % [w[0], names])


func _snow() -> void:
	for x: float in [1.0, -1.0]:
		await at(60, -6.0 * x, 17.0); names.clear(); bail = false
		button(JOY_BUTTON_RIGHT_SHOULDER, true); left(x); await secs(0.7)
		var laid := rider.laid; await secs(0.2)
		button(JOY_BUTTON_RIGHT_SHOULDER, false); left(0); await secs(0.4)
		check(names == ["Eurocarve" if x > 0.0 else "Layback"] and laid > 0.9 and not bail and rider.laid < 0.05, "%s (%s)" % ["eurocarve" if x > 0.0 else "layback", names])
	await at(60, 0, 17.0); names.clear(); left(1); await secs(0.9); left(0); await secs(0.4)
	check(names.is_empty(), "en vanlig sväng ger inget trick (%s)" % [names])
	await at(60, 0, 17.0); names.clear(); button(JOY_BUTTON_RIGHT_SHOULDER, true); left(0, 1); await secs(1.0); button(JOY_BUTTON_RIGHT_SHOULDER, false); left(0); await secs(0.2)
	check(names == ["Slash"], "slash en gång per inbromsning (%s)" % [names])
	await at(240, -15.6, 10.0); names.clear(); bail = false
	var hit := rider.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-15.6, 200, -245.5) * Vector3(1, 0, 1) + Vector3.UP * (rider.field.height(-15.6, -245.5) + 6.0), Vector3(-15.6, rider.field.height(-15.6, -245.5) - 1.0, -245.5), 2))
	print("  tunnans topp %s, snön %.2f" % [hit.get("position"), rider.field.height(-15.6, -245.5)])
	rider.global_position = (hit.position as Vector3) + Vector3(0, 0.75, 1.6); rider._take_off(Vector3(0, -2.0, -9.0)); rider.air_time = 0.2
	await until(func() -> bool: return "Bonk" in names, 1.0); var vy := rider.velocity.y
	check("Bonk" in names and vy > 1.5, "bonk på tunnan, studsar uppåt %.1f m/s" % vy)
	await _down(); check(not bail, "och landar")
