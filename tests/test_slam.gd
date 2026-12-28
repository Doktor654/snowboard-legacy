extends TestHarness
## Smällarna: rapporteras de, växer de med farten, ekar de inte, och är en långsam välta mjuk?
## toma = tomahawk i hög fart (flera slumpfrön), berg = samma på Berget, rival = rivalers smällar rör inte spelarens kamera.
var _hits: Array[Dictionary] = []
var _when: Array[float] = []
var _under := 0.0
var _apart := 0.0
var _bent := 0.0


func before() -> void:
	main.course_id = "berget" if part == "berg" else "hill"


func _physics_process(_d: float) -> void:
	if main == null or rider == null or not rider.ragdoll or not rider.ragdoll.active or rider.ragdoll.time < 0.01: return
	var r := rider.ragdoll
	for j: String in JointLimits.JOINTS:
		var d: Array = JointLimits.JOINTS[j]
		var a: RigidBody3D = r.body[d[0]]; var b: RigidBody3D = r.body[d[1]]
		_bent = maxf(_bent, JointLimits.excess(j, a.global_basis.get_rotation_quaternion(), b.global_basis.get_rotation_quaternion()))
		_apart = maxf(_apart, (a.global_transform * r._off(d[0]).affine_inverse() * (r._anchor[j][0] as Vector3)).distance_to(b.global_transform * r._off(d[1]).affine_inverse() * (r._anchor[j][1] as Vector3)))
	for n: String in r.body:
		var p := (r.body[n] as RigidBody3D).global_position
		_under = maxf(_under, rider.field.height(p.x, p.z) - p.y)


func _hit(h: Dictionary) -> void:
	_hits.append(h); _when.append(rider.ragdoll.time)


## En krasch i fart v. Ger [största smällen, varv, tid, antal, tätaste avståndet, avtar kraften, reste sig]
func _crash(v: float, s: float, frozen: int) -> Array:
	_hits.clear(); _when.clear(); rider.ragdoll._rng.seed = frozen
	await at(s, main.field.center(s) + 2.0, v, frozen % 2 == 0)
	await secs(0.15 + 0.03 * (frozen % 5))
	rider.do_bail("test"); var t := 0.0
	while rider.state == RiderBody.State.BAIL and t < 8.0: await ticks(1); t += 1.0 / 120.0
	var most := 0.0; var near := 9.0
	for i in _hits.size():
		most = maxf(most, _hits[i].size)
		if i: near = minf(near, _when[i] - _when[i - 1])
	var falls := true; var last := 99.0
	for i in _hits.size():
		if _hits[i].way != "tumble": continue
		var now: Vector3 = _hits[i].v
		falls = falls and now.length() < last + 1.5; last = now.length()
	var up := rider.state != RiderBody.State.BAIL
	await secs(0.3)
	return [most, rider.ragdoll.turns, t, _hits.size(), near, falls, up]


func run() -> void:
	rider.slammed.connect(_hit)
	if part in ["", "hits"]:
		var mean: Array[float] = []
		var ok := true; var many := 0; var close := 9.0
		for v: float in [3.0, 8.0, 13.0, 18.0]:
			var sum := 0.0
			for f in 4:
				var o: Array = await _crash(v, 340.0, f + 1)
				sum += o[0] / 4.0; many = maxi(many, o[3]); close = minf(close, o[4]); ok = ok and o[3] > 0 and o[6] and o[2] < 1.6
			mean.append(sum)
		print("  störst smäll i medel vid 3/8/13/18 m/s: %.2f %.2f %.2f %.2f, som mest %d smällar, tätast %.2f s" % (mean as Array + [many, close]))
		check(ok, "varje krasch smäller och är över inom 1.6 s")
		check(mean[0] < 0.4, "långsam välta är mjuk")
		check(mean[3] > mean[0] + 0.2 and mean[2] > mean[0], "smällen växer med farten")
		check(many <= 7 and close > 0.05, "inga ekon")
	if part in ["", "toma", "berg"]:
		var berg := part == "berg"
		var n := 0; var round_ := 0; var most := 0.0; var up := true; var falls := 0; var long := 0.0; var row := ""
		for v: float in ([24.0, 28.0] if berg else [22.0, 25.0, 28.0]):
			for f in 5:
				var o: Array = await _crash(v, 250.0 if berg else (340.0 if f % 2 else 200.0), f + 1)
				n += 1; round_ += int(o[1] >= 1.0); most = maxf(most, o[1]); up = up and o[6]; falls += int(o[5]); long = maxf(long, o[2])
				row += " %.0f:%.1f/%.1fs" % [v, o[1], o[2]]
		print("  varv/tid:", row)
		check(round_ >= int(ceil(n * 0.7)), "minst ett helt varv i de flesta (%d av %d, mest %.1f)" % [round_, n, most])
		check(falls >= int(n * 0.85), "farten sjunker mellan nedslagen (%d av %d)" % [falls, n])
		check(up and long < 4.2, "tar alltid slut och reser sig (längst %.1f s)" % long)
		var calm := 0.0
		for f in 4: calm = maxf(calm, (await _crash(12.0, 340.0 if not berg else 250.0, f + 1))[1])
		check(calm < 1.0, "ingen tomahawk i låg fart (%.1f varv)" % calm)
	if part == "rival":
		Game.data.juice = 2; await at(340, 3, 0.0); await secs(1.0)
		var cam: FollowCamera = main.cam; var s0 := cam._shake; var d0 := cam.juice.dip.length()
		get_tree().call_group("slam_sound", "other", {"power": 8.0, "size": 1.2, "at": rider.global_position + Vector3(3, 0, 0), "n": Vector3.UP, "part": "chest", "way": "front", "hard": null, "round": false, "v": Vector3.ZERO})
		await ticks(3)
		check(cam._shake <= s0 + 0.001 and cam.juice.dip.length() <= d0 + 0.001, "en rivals smäll skakar inte min kamera")
		return
	print("  värsta led +%.1f grader, isär %.1f cm, under snön %.1f cm" % [_bent, _apart * 100, _under * 100])
	check(_bent < 7.0, "lederna håller")
	check(_apart < 0.06, "inget slits isär")
	check(_under < 0.10, "inget under snön")
