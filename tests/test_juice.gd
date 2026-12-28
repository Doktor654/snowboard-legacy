extends TestHarness
## Tyngden i kameran. juice:av = Off är exakt den gamla kameran och åket ändras inte, juice:fjader = fjädern och storleken,
## juice:hart/hart_g/hart_b = nerlagda svängar och avstamp i ett på Max, också i tunneln,
## juice:hill/street/berget/galet/grottan = hela åk på Normal eller Max: tak, inget pumpande, bildtakter, åkaren i bild, aldrig in i snö eller väggar.
const C := preload("res://tests/test_course.gd")
const B := preload("res://tests/test_berget.gd")
const Old := preload("res://tests/old_camera.gd")
const RATES := [30, 60, 240]
var old: Camera3D
var _watch := Callable()


func before() -> void:
	main.course_id = {"street": "street", "berget": "berget", "galet": "berget", "grottan": "berget", "hart_g": "street", "hart_b": "berget"}.get(part, "hill")


func run() -> void:
	old = Old.new(); main.add_child(old); old.setup(rider, Game.tuning)
	if runs("av"): await _off()
	if runs("fjader"): await _spring()
	for id: String in ["hill", "street", "berget", "galet", "grottan"]:
		if part == id: await _course(id)
	if part.begins_with("hart"): await _hard()
	Game.data.juice = 1


func _bot(id: String) -> RideBot:
	var bot := RideBot.new(self); bot.tuck = true
	if id == "hill": bot.way.assign(C.LEFT)
	elif id == "street": for s in range(0, 900, 10): bot.way.append(Vector2(s, main.field.center(s)))
	else:
		var b := B.new(); b.main = main; bot.way = b._way("mitten" if id == "berget" else id); b.free()
		if id == "berget": bot.jumps.assign([846.0, 1203.0])
	return bot


# ------------------------------------------------------------------ Off

## Samma knappar varje gång: carve, laddning, hopp, butter, blicken och en krasch
func _script(juice: int, crash: bool) -> Array[Vector3]:
	Game.data.juice = juice
	var out: Array[Vector3] = []
	await at(12, 0); await secs(4.0) # allt som följer med från förra åket hinner klinga av
	seed(7); await at(12, 0, 9.0)
	for i in 120 * (24 if crash else 15): # utan krasch: slutar i tid, ragdollen går inte att spela om exakt
		match i:
			60: left(0.9); button(JOY_BUTTON_RIGHT_SHOULDER, true)
			120: left(-0.9)
			240: left(0.9)
			300: left(0); button(JOY_BUTTON_RIGHT_SHOULDER, false); button(JOY_BUTTON_A, true)
			360: button(JOY_BUTTON_A, false)
			520: axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
			600: axis(JOY_AXIS_TRIGGER_RIGHT, 0.0); right(0.8, 0.3)
			700: right(0)
			2200: if crash: rider.do_bail("test")
		await get_tree().physics_frame
		if _watch.is_valid(): _watch.call()
		out.append(rider.global_position); out.append(rider.velocity)
	return out


func _off() -> void:
	var cam: FollowCamera = main.cam
	var bad := [0, 0, 0.0]; var hits := [0, 0, 0]
	rider.landed.connect(func(_q: int, _i: float) -> void: hits[0] += 1)
	rider.bailed.connect(func(_c: String) -> void: hits[1] += 1)
	_watch = func() -> void:
		bad[0] += 1
		if cam.global_transform != old.global_transform or cam.fov != old.fov: bad[1] += 1
	await _script(0, true)
	check(bad[1] == 0 and bad[0] > 2000 and hits[0] > 1 and hits[1] > 0, "Off är exakt den gamla kameran, varje bild (%d av %d skiljer, %d landningar, %d bails)" % [bad[1], bad[0], hits[0], hits[1]])
	# Normal och Max: egna värden under ytan är orörda, och åket är det samma in i minsta bit
	for lv: int in [1, 2]:
		bad[1] = 0; bad[2] = 0.0
		_watch = func() -> void:
			if cam.yaw != old.yaw or cam._y != old._y or cam._air != old._air or cam._roll != old._roll or cam.fov != old.fov: bad[1] += 1
			bad[2] = maxf(bad[2], cam.global_position.distance_to(old.global_position))
		await _script(lv, true)
		check(bad[1] == 0 and bad[2] > 0.1, "%s ligger ovanpå, den vanliga kameran under är orörd (som mest %.2f m isär)" % [CameraJuice.LEVELS[lv], bad[2]])
	_watch = Callable()
	await _script(0, false) # samma utgångsläge inför alla tre
	var a := await _script(0, false); var b := await _script(0, false); var c := await _script(2, false)
	print("  jämför %d steg, slutar på s%.0f" % [a.size() / 2, -a[-2].z])
	for i in a.size(): if a[i] != b[i]: print("  skiljer från tick %d: %s %s" % [i / 2, a[i], b[i]]); break
	check(a == b, "åket går att spela om exakt"); check(a == c, "åket är exakt lika med Off och Max")


# ------------------------------------------------------------------ fjädern

func _spring() -> void:
	var t := Game.tuning; var j: CameraJuice = main.cam.juice
	var traces := []
	for fps: int in [30, 60, 144, 240, 720]:
		var s := Vector2(0, j.push(0.4)); var tr: Array[float] = []
		for i in fps: # en sekund, sparad var trettiondel
			s = CameraJuice.spring(s, 0.0, t.cam_juice_spring, t.cam_juice_damp, 1.0 / fps)
			if (i + 1) % (fps / 30) == 0 and fps % 30 == 0: tr.append(s.x)
		if tr.size(): traces.append(tr)
	var diff := 0.0
	for k in traces.size(): for i in 30: diff = maxf(diff, absf(traces[k][i] - traces[0][i]))
	check(diff < 0.0005, "fjädern går likadant i 30, 60, 240 och 720 bilder/s (%.5f m)" % diff)
	var s := Vector2(0, j.push(0.4)); var top := 0.0; var top_at := 0.0; var low := 0.0; var still := 0.0; var turns := 0
	for i in 1440:
		var v := s.y
		s = CameraJuice.spring(s, 0.0, t.cam_juice_spring, t.cam_juice_damp, 1.0 / 1440)
		if s.x > top: top = s.x; top_at = i / 1440.0
		low = minf(low, s.x)
		if absf(s.x) > 0.4 * 0.06: still = i / 1440.0
		if v * s.y < 0.0 and absf(s.x) > 0.4 * 0.06: turns += 1
	print("  full duns %.3f m efter %.3f s, studs upp %.3f m, lugn efter %.2f s, vändningar %d" % [top, top_at, -low, still, turns])
	check(absf(top - 0.4) < 0.005 and top_at < 0.1, "ner snabbt och precis så långt som tänkt")
	check(-low > 0.05 and -low < 0.12 and turns == 2, "en tydlig studs tillbaka")
	check(still > 0.25 and still < 0.5, "lugn inom en halv sekund")
	s = Vector2(0.4, 5.0)
	for i in 5: s = CameraJuice.spring(s, 0.0, t.cam_juice_spring, t.cam_juice_damp, 0.5)
	check(s.length() < 0.001, "tål ett hack på en halv sekund")
	# riktiga landningar: släpps från olika höjd, i Normal
	Game.data.juice = 1
	var last := -1.0; var ok := true; var row: Array[String] = []; var sizes: Array[float] = []
	for h: float in [0.2, 0.6, 1.5, 3.0, 5.0, 8.0, 14.0]:
		await at(60, -6, 10.0); await secs(0.6)
		rider._take_off(rider.velocity); rider.velocity.y = -4.0; rider.global_position.y += h
		var best := 0.0; var hit := [0.0]
		var c := func(_q: int, i: float) -> void: hit[0] = i
		rider.landed.connect(c)
		for i in 330:
			await get_tree().physics_frame
			best = maxf(best, j.dip.x)
		rider.landed.disconnect(c)
		row.append("%.1f m: smäll %.1f duns %.3f" % [h, hit[0], best]); ok = ok and best >= last - 0.001; last = best; sizes.append(best)
	print("  ", row)
	check(ok and sizes[0] < 0.03 and sizes[-1] > 0.35 and sizes[2] > sizes[0], "dunsen växer med fallet")
	# taken: hur många och hårda smällar som helst
	Game.data.juice = 2; await at(60, -6, 10.0); await secs(0.5)
	var cam: FollowCamera = main.cam; var far := 0.0; var roll := 0.0
	for i in 240:
		if i % 9 == 0: rider.landed.emit(RiderBody.Landing.SLOPPY, 40.0); rider.popped.emit(9.0, true)
		await get_tree().physics_frame
		far = maxf(far, cam.global_position.distance_to(old.global_position)); roll = maxf(roll, absf(rad_to_deg(cam.global_rotation.z)))
	check(far < t.cam_juice_cap * 1.6 and roll < t.cam_juice_roll_cap + 0.5, "taken håller även på Max (%.2f m, %.1f grader)" % [far, roll])
	# en krasch dunsar när kroppen slår i, inte när den börjar. Av är som förr
	var most: Array[float] = []
	for m in 3:
		Game.data.juice = m; await at(330, 3, 14.0); await secs(0.6); rider.do_bail("test"); rider.landed.emit(RiderBody.Landing.BAIL, 14.0)
		if m == 0: check(cam._shake == old._shake and cam._shake > 1.0, "krasch med Av: bara den gamla skakningen")
		var peak := 0.0
		for i in 120: await get_tree().physics_frame; peak = maxf(peak, j.dip.length())
		most.append(peak)
	check(most[0] < 0.001 and most[1] > 0.01 and most[2] > most[1], "krasch: duns per smäll (av %.3f, normal %.3f, max %.3f)" % most)


# ------------------------------------------------------------------ hela åk

## Punkten i bild: -1..1 åt båda håll, z = framför kameran
func _seen(c: Camera3D, p: Vector3) -> Vector3:
	var q := c.global_transform.affine_inverse() * p; var k := tan(deg_to_rad(c.fov) * 0.5) * maxf(-q.z, 0.01)
	return Vector3(q.x / k / (16.0 / 9.0), q.y / k, -q.z)


func _solid(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var b := SphereShape3D.new(); b.radius = 0.12
	q.shape = b; q.transform.origin = p; q.collision_mask = 2
	return get_viewport().world_3d.direct_space_state.intersect_shape(q, 1).size() > 0


func _course(id: String) -> void:
	Game.data.juice = 1
	for lv: int in ([1, 2] if id in ["hill", "street"] else [2 if id == "galet" else 1]): await _lap(id, lv)


func _lap(id: String, lv: int) -> void:
	Game.data.juice = lv
	var f: SnowField = main.field; var cam: FollowCamera = main.cam; var j := cam.juice; var t := Game.tuning
	var others: Array[FollowCamera] = []
	for r: int in RATES:
		var o := FollowCamera.new(); main.add_child(o); o.setup(rider, t); o.set_process(false); others.append(o)
	var hits: Array = [] ## [tick, styrka, s, smäll]
	var n := [0]
	var c1 := func(q: int, i: float) -> void: hits.append([n[0], j.strength(i, rider.air_time) if q != 2 else 0.0, -rider.global_position.z, i])
	rider.landed.connect(c1)
	var dips: Array[float] = []; var traces := [[], [], []]; var offs: Array[float] = []
	var edge := [0.0, 0.0]; var low := [9.0, 9.0]; var solid := [0, 0]; var far := 0.0; var roll := 0.0; var where := ""
	var air: Array = []; var seen := [0, 0, 0]
	rider.place(main.course.start_pos(), 0.0); cam.snap(); old.snap()
	var bot := _bot(id)
	while -rider.global_position.z < main.course.finish_s - 4.0 and n[0] < 120 * 100:
		await bot.drive(); n[0] += 1
		for k in 3:
			var every := 120 / int(RATES[k])
			if every == 0: for q in 2: others[k]._process(1.0 / 240.0)
			elif n[0] % every == 0: others[k]._process(1.0 / RATES[k])
			traces[k].append(others[k].juice.dip.x)
		dips.append(j.dip.x); offs.append(old.global_position.y - cam.global_position.y)
		if n[0] < 60: continue
		var p: Vector3 = main.vis.global_position; var pair: Array[Camera3D] = [old, cam]
		for k in 2:
			var c := pair[k]
			for q: Vector3 in [p, p + Vector3.UP * 1.75]:
				var z := _seen(c, q); var e := maxf(absf(z.x), absf(z.y))
				if e > edge[k]:
					edge[k] = e
					if k == 1: where = "s%.0f %s" % [-p.z, RiderBody.State.keys()[rider.state]]
			low[k] = minf(low[k], c.global_position.y - f.height(c.global_position.x, c.global_position.z))
			if n[0] % 3 == 0 and _solid(c.global_position): solid[k] += 1
		far = maxf(far, cam.global_position.distance_to(old.global_position)); roll = maxf(roll, absf(rad_to_deg(cam.global_rotation.z)))
		if rider.state == RiderBody.State.AIR: air.append([old.global_transform, cam.global_transform, old.fov, cam.fov])
		elif air.size():
			if air.size() > 60: # syns platsen man landar på, den sista halva sekunden?
				for a: Array in air.slice(-60):
					seen[2] += 1
					for k in 2:
						var q: Vector3 = (a[k] as Transform3D).affine_inverse() * rider.global_position; var h := tan(deg_to_rad(a[2 + k]) * 0.5) * -q.z
						if q.z < 0.0 and absf(q.y) < h and absf(q.x) < h * 16.0 / 9.0: seen[k] += 1
			air.clear()
	rider.landed.disconnect(c1)
	# mellan de riktiga landningarna ska kameran vara stilla
	var quiet := 0.0; var quiet_at := 0.0; var calm := 0; var swings := 0; var was := 0.0
	for i in dips.size():
		var near := false
		for h: Array in hits: if h[1] > 0.12 and i >= h[0] - 2 and i < h[0] + 72: near = true
		if near: was = 0.0; continue
		calm += 1
		if absf(dips[i]) > quiet: quiet = absf(dips[i]); quiet_at = i / 120.0
		if absf(dips[i]) > 0.03 and signf(dips[i]) != was: swings += 1; was = signf(dips[i])
	# samma duns i alla bildtakter
	var worst := [0.0, 0.0, 0.0]; var big: Array[String] = []
	for h: Array in hits:
		if h[1] < 0.12: continue
		var a: float = dips.slice(h[0], h[0] + 40).max(); big.append("s%.0f %.1f m/s: %.2f m" % [h[2], h[3], a * j.gain])
		if a > 0.05: for k in 3: worst[k] = maxf(worst[k], absf((traces[k].slice(h[0], h[0] + 44).max() as float) / a - 1.0))
	print("  %s %s: %.0f s, %d landningar, varav kännbara: %s" % [id, CameraJuice.LEVELS[lv], n[0] / 120.0, hits.size(), big])
	print("    i bild: gammal %.2f ny %.2f (%s)  över snön: %.2f / %.2f  i väggar: %d / %d  längst från gamla %.2f m  rullning %.1f°" % [edge[0], edge[1], where, low[0], low[1], solid[0], solid[1], far, roll])
	print("    landningsplatsen syns: %d / %d av %d  lugnt: %.3f m vid %.1f s, svängningar %d på %.0f s  bildtakter 30/60/240: %.2f%% %.2f%% %.2f%%" % [seen[0], seen[1], seen[2], quiet, quiet_at, swings, calm / 120.0, worst[0] * 100, worst[1] * 100, worst[2] * 100])
	var l: String = CameraJuice.LEVELS[lv]
	check(big.size() >= 1 and n[0] < 120 * 99, "%s: åkte hela banan och landade på riktigt" % l)
	check(edge[1] < maxf(0.92, edge[0] + 0.02), "%s: hela åkaren är alltid i bild" % l)
	check(low[1] > 0.55 and solid[1] <= solid[0], "%s: aldrig i snön, en vägg eller taket" % l)
	check(seen[1] >= seen[0] - seen[2] * 0.02, "%s: man ser var man landar" % l)
	check(far < 2.2 and roll < t.cam_juice_roll_cap + 0.5, "%s: allt håller sig under taken" % l)
	check(quiet < 0.07 and swings < 4, "%s: inget pumpande mellan hoppen" % l)
	check(worst[0] < 0.2 and worst[1] < 0.1 and worst[2] < 0.06, "%s: samma duns i 30, 60 och 240 bilder/s" % l)
	for o in others: o.queue_free()
	neutral()


## Nerlagda svängar och laddade hopp i ett på Max: backen, gatan, berget och inne i tunneln
func _hard() -> void:
	Game.data.juice = 2
	var f: SnowField = main.field; var cam: FollowCamera = main.cam; var t := Game.tuning; var space := get_viewport().world_3d.direct_space_state
	var cave: SnowField.Cave = null
	for o in f.shapes: if o is SnowField.Cave: cave = o
	var edge := [0.0, 0.0]; var low := [9.0, 9.0]; var solid := [0, 0]; var roll := 0.0; var laid := 0.0; var through := 0; var n := 0; var where := ""; var bails := [0]; var lost := [0, 0]
	rider.bailed.connect(func(_c: String) -> void: bails[0] += 1)
	var spots: Array[float] = []
	for i in 7: spots.append(lerpf(40.0, main.course.finish_s - 130.0, i / 6.0))
	if cave: spots.append_array([cave.roof.x + 3.0, cave.roof.x + 25.0])
	for s0 in spots:
		await at(s0, f.center(s0) + (cave.mid(s0) if cave and s0 > cave.roof.x and s0 < cave.roof.y else 0.0), 15.0)
		for i in 120 * 5:
			var k := i % 200
			if k == 0: button(JOY_BUTTON_RIGHT_SHOULDER, true); left(-1.0 if (i / 200) % 2 else 1.0)
			elif k == 65: left(1.0 if (i / 200) % 2 else -1.0)
			elif k == 125: left(0); button(JOY_BUTTON_RIGHT_SHOULDER, false); button(JOY_BUTTON_A, true)
			elif k == 175: button(JOY_BUTTON_A, false)
			await get_tree().physics_frame
			n += 1; laid = maxf(laid, rider.laid); roll = maxf(roll, absf(rad_to_deg(cam.global_rotation.z)))
			var p: Vector3 = main.vis.global_position; var pair: Array[Camera3D] = [old, cam]
			var out := [0.0, 0.0]
			for j in 2:
				var c := pair[j]
				var rag := rider.ragdoll # i en krasch finns inget huvud rakt ovanför brädan: då mäts det riktiga
				for q: Vector3 in [p, p + Vector3.UP * 1.75] if not (rag and rag.active) else [(rag.body.hips as RigidBody3D).global_position, (rag.body.head as RigidBody3D).global_position]:
					var z := _seen(c, q); var e := maxf(absf(z.x), absf(z.y))
					out[j] = maxf(out[j], e)
					if rider.state != RiderBody.State.BAIL and e > edge[j]:
						edge[j] = e
						if j == 1: where = "s%.0f %s" % [-p.z, RiderBody.State.keys()[rider.state]]
				low[j] = minf(low[j], c.global_position.y - f.height(c.global_position.x, c.global_position.z))
				if _solid(c.global_position): solid[j] += 1
			if out[0] > 0.92: lost[0] += 1
			elif out[1] > 0.92: lost[1] += 1
			if old.global_position.distance_to(cam.global_position) > 0.02 and space.intersect_ray(PhysicsRayQueryParameters3D.create(old.global_position, cam.global_position, 3)): through += 1
		button(JOY_BUTTON_RIGHT_SHOULDER, false); button(JOY_BUTTON_A, false)
	print("  %s: %d bilder, %d bails, nerlagd %.1f, i bild gammal %.2f ny %.2f (%s), över snön %.2f / %.2f, i väggar %d / %d, genom något %d, rullning %.1f°, ur bild redan förut %d nya %d" % [part, n, bails[0], laid, edge[0], edge[1], where, low[0], low[1], solid[0], solid[1], through, roll, lost[0], lost[1]])
	check(laid > 0.9, "svängarna läggs ner på riktigt")
	check(edge[1] < 1.0 and lost[1] == 0, "åkaren är alltid i bild, och aldrig ur bild när den gamla kameran har hen i bild"); check(low[1] > 0.55, "aldrig i snön")
	check(solid[1] <= solid[0] and through == 0, "går aldrig in i eller genom en vägg"); check(roll < t.cam_juice_roll_cap + 0.5, "horisonten håller sig under taket")
	if cave: # tvinga upp kameran i tunnelns tak
		var s0 := cave.roof.x + 12.0; var x := f.center(s0) + cave.mid(s0); var y := f.height(x, -s0); var j := cam.juice
		cam.set_process(false); j.clear(); j.gain = 2.0
		var from := Vector3(x, y + 2.0, -s0); var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 12.0, 3))
		from.y = roof.position.y - 0.6; j.charge.x = -3.0; j.place(cam, from, from + Vector3(0, -0.5, -5), 0.0)
		print("  taket %.2f m över golvet, kameran %.2f m under det" % [roof.position.y - y, roof.position.y - cam.global_position.y])
		check(roof.position.y - cam.global_position.y > 0.3 and cam.global_position.y > from.y, "stannar under tunnelns tak")
		cam.set_process(true)
	neutral()
