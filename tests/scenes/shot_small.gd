extends TestHarness
## Smällarna när man slår i sig: samma krascher varje gång, så att gammalt och nytt går att jämföra.
## small:mat (och :gata_mat) skriver ut siffror, kan köras --headless. small:film (:gata_film) är för --write-movie, med ljud i filen.
## small:sida är samma krascher med en kamera bredvid. toma i namnet = höga farter (small:toma_film, small:berg_toma_sida ...).
## small:mega_film / mega_sida är megahoppen på The Hill: ett fall högt uppifrån och en volt som inte hinner runt.
## RAD=1 skriver ut kroppens bana, FRO=n byter slumpfrö, BARA="snurr 14,träd 15" tar bara de krascherna.
var side: Camera3D
var cam_: Camera3D
var _v := {}
var _on := false
var _log: Array = []
var _t0 := 0.0
var _speed: Array[float] = []
var _spin := 0.0
var _up := 0.0
var _first := -1.0


func before() -> void:
	main.course_id = "street" if part.begins_with("gata") else ("berget" if part.begins_with("berg") else "hill")


func _physics_process(dt: float) -> void:
	if main == null or rider == null or rider.ragdoll == null: return
	var r := rider.ragdoll
	if not r.active: _v.clear(); return
	var com := Vector3.ZERO
	for n: String in r.body:
		var b: RigidBody3D = r.body[n]; var v := b.linear_velocity
		var p := b.global_position; var up := rider.field.normal(p.x, p.z)
		if _v.has(n):
			var a: Vector3 = v - _v[n] + Vector3(0, 9.8, 0) * dt
			if a.length() > 1.2: _log.append([r.time, n, a.length(), a.normalized().dot(up), p.y - rider.field.height(p.x, p.z), a])
		_v[n] = v
	com = r.velocity()
	if OS.has_environment("RAD") and int(roundf(r.time * 120.0)) % 4 == 1 and r.time < (6.0 if part.begins_with("mega") else (3.5 if part.contains("toma") else 1.0)):
		var c: RigidBody3D = r.body.chest; var hp: RigidBody3D = r.body.hips; var up := rider.field.normal(c.global_position.x, c.global_position.z)
		var h := func(q: RigidBody3D) -> float: return q.global_position.y - rider.field.height(q.global_position.x, q.global_position.z)
		if part.contains("toma") or part.begins_with("mega"):
			var cc: Vector3 = r.call("_com"); var fl := (com - up * com.dot(up)).normalized()
			print("      %.2f h %.2f huvud %.2f bräda %.2f n %5.1f flat %5.1f varv/s %4.1f varv %.2f" % [r.time, cc.y - rider.field.height(cc.x, cc.z), h.call(r.body.head), h.call(r.body.board), com.dot(up), (com - up * com.dot(up)).length(), float(r.call("spin_about", up.cross(fl))) / TAU, r.get("turns")]); return
		print("      %.2f  com n %5.1f flat %5.1f | bröst h %.2f n %5.1f snurr %4.1f | höft h %.2f n %5.1f | huvud %.2f bräda %.2f" % [r.time, com.dot(up), (com - up * com.dot(up)).length(), h.call(c), c.linear_velocity.dot(up), c.angular_velocity.length(), h.call(hp), hp.linear_velocity.dot(up), h.call(r.body.head), h.call(r.body.board)])
	_speed.append(com.length())
	var hip: RigidBody3D = r.body.hips
	_spin = maxf(_spin, (r.body.chest as RigidBody3D).angular_velocity.length())
	if _first < 0.0 and _log.any(func(q: Array) -> bool: return q[1] in ["chest", "hips"] and q[2] > 1.5): _first = r.time
	if _first >= 0.0 and r.time > _first: _up = maxf(_up, com.dot(rider.field.normal(hip.global_position.x, hip.global_position.z)))


func _process(_d: float) -> void:
	if part.contains("sida") and side:
		var p: Vector3 = main.vis.global_transform * Vector3(0, 0.5, 0)
		if part.contains("toma"): # följer lugnt i sidled längs backen, så att höjden och rotationen syns
			var g: float = rider.field.height(p.x, p.z)
			side.look_at_from_position(Vector3(p.x + 5.6, maxf(g, rider.field.height(p.x + 5.6, p.z)) + 1.1, p.z), Vector3(p.x, g + 0.8, p.z)); side.make_current(); return
		var gy: float = rider.field.height(p.x + 3.4, p.z - 0.8)
		side.look_at_from_position(Vector3(p.x + 3.4, maxf(p.y + 0.6, gy + 0.7), p.z - 0.8), p); side.make_current()


## En krasch: start gör i ordning, sedan väntar vi på att den händer av sig själv
func crash(n: String, start: Callable) -> void:
	if OS.has_environment("BARA") and not n in OS.get_environment("BARA").split(","): return
	_log.clear(); _speed.clear(); _v.clear(); _spin = 0.0; _up = 0.0; _first = -1.0
	seed(11)
	rider.ragdoll.luck = int(OS.get_environment("FRO")) if OS.has_environment("FRO") else 11
	await start.call()
	var ok := await until(func() -> bool: return rider.state == RiderBody.State.BAIL, 3.0)
	print("  == %s%s | bild %d | in %.1f m/s" % [n, "" if ok else " INGEN KRASCH", Engine.get_process_frames(), rider.bail_from.length()])
	neutral()
	await ticks(1); var t := 0.0
	while rider.state == RiderBody.State.BAIL and t < 8.0: await ticks(1); t += 1.0 / 120.0
	var row := ""
	for w: Array in _groups(): row += " %.2fs %s %.1f%s" % [w[0], w[1], w[2], "" if w[3] > 0.6 else "(hinder)"]
	print("    stötar:", row)
	if _speed.is_empty(): return
	if "turns" in rider.ragdoll: print("    VARV %.1f" % rider.ragdoll.get("turns"))
	print("    uppe efter %.2f s, första bålsmäll %.2f s, fart 0.1/0.5/slut %.1f/%.1f/%.1f, studs %.2f m/s, bålens snurr %.1f rad/s" % [t, _first, _speed[mini(12, _speed.size() - 1)], _speed[mini(60, _speed.size() - 1)], _speed[-1], _up, _spin])
	await secs(1.1)


## Största stöten i varje klunga på 0.08 s, bara de som är värda något
func _groups() -> Array:
	var o: Array = []
	for q: Array in _log:
		if q[2] < 1.5: continue
		if o.size() and q[0] - o[-1][4] < 0.08:
			if q[2] > o[-1][2]: o[-1][1] = q[1]; o[-1][2] = q[2]; o[-1][3] = q[3]
			o[-1][4] = q[0]
		else: o.append([q[0], q[1], q[2], q[3], q[0]])
	return o


## Ett hopp med jämn rotation: sp och fl är vinkeln i grader när brädan når snön
func _fly(v: float, h: float, up: float, sp: float, fl: float, s := 340.0, x := 3.0) -> void:
	await at(s, x, v); await secs(0.4)
	rider._take_off(rider.velocity); rider.global_position.y += h; rider.velocity.y += up; rider._predict()
	var time := rider.land_eta
	while rider.state == RiderBody.State.AIR:
		rider.spin_rate = deg_to_rad(sp) / time; rider.flip_rate = deg_to_rad(fl) / time
		await ticks(1)
	if part.begins_with("berg") and rider.state != RiderBody.State.BAIL: rider.do_bail("test") # brant: landningen kan bli för mjuk


## Över ett megahopp i full fart. Kraschar efter drop sekunder i luften, eller när brädan når snön snett (sp, fl grader på hela luftfärden)
func _mega(id: String, drop: float, sp: float, fl: float) -> void:
	var k: SnowField.Kicker = main.course.kicker_by_id[id]
	await at(k.lip - (82.0 if k.lip < 900.0 else 86.0), k.x, 27.5)
	while -rider.global_position.z < k.lip + 1.0: left(0, -0.8); await ticks(1)
	neutral(); print("    luft från bild %d" % Engine.get_process_frames())
	while rider.state == RiderBody.State.AIR and rider.air_time < drop:
		rider.spin_rate = deg_to_rad(sp) / 3.1; rider.flip_rate = deg_to_rad(fl) / 3.1
		await ticks(1)
	if rider.state == RiderBody.State.AIR: rider.do_bail("test")


## Friaste hindret bredvid pisten: en punkt framför och riktningen dit
func _post(from_s: float, tree := false) -> Vector3:
	var space := rider.get_world_3d().direct_space_state
	for i in 400:
		var s := from_s + i * 0.5
		for sx: float in [-1.0, 1.0]:
			for k in 16:
				var x: float = rider.field.center(s) + sx * (rider.field.half(s) - 4.0 + k * (2.0 if tree else 0.7))
				var a := Vector3(x, rider.field.height(x, -s) + 1.0, -s)
				var b := Vector3(x, rider.field.height(x, -s - 13.0) + 1.0, -s - 13.0)
				var q := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 2))
				if q.is_empty() or q.normal.z < 0.93 or a.distance_to(q.position) < (5.0 if tree else 10.0): continue
				var body: CollisionObject3D = q.collider
				if ((body.shape_owner_get_owner(body.shape_find_owner(q.shape)) as CollisionShape3D).shape is CylinderShape3D) == tree: return a
	return Vector3.ZERO


func _into(v: float, from_s: float, tree := false) -> void:
	var p := _post(from_s, tree)
	print("  hinder framför ", p)
	await at(-p.z, p.x, v)


func _rail() -> void:
	var r: GrindRail = rails_sorted()[0]
	var p := r.at(0.6)
	await at(-p.z - 2.0, p.x, 11.0)
	rider._go(RiderBody.State.AIR); rider.global_position = p + Vector3.UP * 0.25; rider.velocity = r.tangent(0.6) * 11.0 + Vector3.DOWN * 0.5
	if rider.velocity.z > 0.0: rider.velocity *= -1.0
	await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 1.0)
	await secs(0.35)
	rider.grind.balance = 0.95; rider.grind.balance_v = 3.5


func rails_sorted() -> Array:
	var o := rider.rails.filter(func(q: GrindRail) -> bool: return q.kind == GrindRail.Kind.RAIL)
	o.sort_custom(func(a: GrindRail, b: GrindRail) -> bool: return a.length > b.length)
	return o


func run() -> void:
	main.panel.visible = false; main.hud.visible = false; main.menu.visible = false
	Game.data.goofy = true
	if part.contains("film") or part.contains("sida"):
		AudioServer.set_bus_mute(0, not OS.has_feature("movie")); AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true); AudioServer.set_bus_mute(AudioServer.get_bus_index("Radio"), true)
	if rider.has_signal("slammed"): rider.connect("slammed", func(h: Dictionary) -> void: print("    %.2fs SMÄLL %.1f (%.2f) %s %s %s" % [rider.ragdoll.time, h.power, h.size, h.part, h.way, "" if h.hard == null else "hinder"]))
	side = Camera3D.new(); side.fov = 46; main.add_child(side)
	await secs(0.5)
	if part.begins_with("mega"):
		await crash("högt uppe", _mega.bind("morfar", 1.0, 140.0, float(OS.get_environment("FL")) if OS.has_environment("FL") else 430.0))
		await crash("nedslaget", _mega.bind("gammelmorfar", 9.0, 0.0, 285.0))
	elif part.begins_with("gata"):
		await crash("räcket", _rail)
		await crash("snurr 14", _fly.bind(14.0, 1.6, 2.5, 270.0, 0.0, 168.0, -5.0))
	elif part.contains("toma"):
		var at_: Array = [[340.0, 3.0], [200.0, 0.0], [100.0, 0.0]] if not part.begins_with("berg") else [[250.0, 0.0], [330.0, 0.0], [560.0, 0.0]]
		var x0: float = main.field.center(at_[0][0]); var x1: float = main.field.center(at_[1][0]); var x2: float = main.field.center(at_[2][0])
		await crash("kant 21", func() -> void: await at(at_[0][0], x0 + at_[0][1], 21.0); left(0.8); await secs(0.4); left(0); rider.do_bail("test"))
		await crash("snurr 24", _fly.bind(24.0, 2.0, 4.0, 270.0, 0.0, at_[1][0], x1 + at_[1][1]))
		await crash("volt 26", _fly.bind(26.0, 2.5, 4.0, 0.0, 285.0, at_[2][0], x2 + at_[2][1]))
		await crash("snurr 18", _fly.bind(17.0, 1.5, 3.0, -270.0, 0.0, at_[0][0], x0 + at_[0][1]))
	else:
		await crash("snurr 14", _fly.bind(14.0, 1.6, 3.0, 270.0, 0.0))
		await crash("snurr 22", _fly.bind(22.0, 3.0, 5.0, -450.0, 0.0))
		await crash("volt för långt 16", _fly.bind(16.0, 2.5, 4.0, 0.0, 445.0))
		await crash("volt för kort 18", _fly.bind(18.0, 2.2, 4.0, 0.0, 285.0))
		await crash("container 17", _into.bind(17.0, 300.0))
		await crash("träd 15", _into.bind(15.0, 300.0, true))
		await crash("räcket", _rail)
		await crash("långsamt 3", func() -> void: await at(340, 3, 3.0); await secs(0.2); rider.do_bail("test"))
	print("  slut bild %d" % Engine.get_process_frames())
