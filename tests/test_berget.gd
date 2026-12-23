extends TestHarness
## Berget nerifrån och upp: varje linje går att åka, grottan leder ut i skogen och ingen ramlar igenom något.
## Punkterna är s och meter från banans mitt.

const LINES := {
	"lugnt": [[0, 0], [30, 10], [44, 17], [80, 17], [150, 4], [230, 18], [310, -2], [390, 16], [560, 17], [600, 19], [790, 18], [850, 21], [930, 22]],
	"mitten": [[0, 0], [130, -4], [200, -6], [400, -8], [480, -10], [560, -8], [610, -3], [796, -3], [825, -9], [925, -7], [952, 0]],
	"galet": [[0, 0], [40, -18], [130, -22], [400, -22], [540, -20], [600, -20], [800, -22], [930, -22], [960, -18]],
	"grottan": [[0, 0], [130, -4], [400, 12], [560, 8], [610, -3], [735, -1], [752, 0], [772, 4], [802, 11], [866, 12], [908, 11], [950, 12], [975, 20]]}
const WOODS := {"lugnt": 2, "mitten": 1, "galet": 0, "grottan": 2}

func before() -> void: main.course_id = "berget"


func run() -> void:
	for id: String in LINES:
		if runs(id): await _line(id)
	if runs("saker"): await _things()
	if runs("ravin"): await _pipe()
	if runs("plant"): await _plant()


func _way(id: String) -> Array[Vector2]:
	var f: SnowField = main.field; var w: Array[Vector2] = []
	for p: Array in LINES[id]: w.append(Vector2(p[0], f.center(p[0]) + p[1]))
	for s in range(980, 1181, 6): w.append(Vector2(s, f.center(s) + Mountain.lanes(s)[WOODS[id]]))
	if id == "mitten": w.append(Vector2(1190, -4)); w.append(Vector2(1240, -4))
	else: w.append(Vector2(1240, f.center(1240) + (-19 if id == "galet" else 21)))
	w.append(Vector2(1400, 0))
	return w


func _line(id: String) -> void:
	var f: SnowField = main.field
	var cave: SnowField.Cave = f.shapes.filter(func(o: SnowField.Shape) -> bool: return o is SnowField.Cave)[0]
	var bails: Array = []; var airs: Array = []; var notes: Array = []
	var c1 := func(c: String) -> void: bails.append("%s s=%.0f u=%.0f" % [c, -rider.global_position.z, rider.global_position.x - f.center(-rider.global_position.z)])
	var c3 := func(q: int, i: float) -> void: if rider.air_time > 0.35: airs.append("%.0f:%.1fs/q%d/i%.0f" % [-rider.global_position.z, rider.air_time, q, i])
	var c4 := func() -> void: notes.append("återställd %.0f" % -rider.global_position.z)
	rider.bailed.connect(c1); rider.landed.connect(c3); main.session.respawned.connect(c4)
	rider.place(main.course.start_pos(), 0.0)
	var bot := RideBot.new(self); bot.way = _way(id); bot.tuck = id != "lugnt"
	if id == "mitten": bot.jumps.assign([846.0, 1203.0])
	var n := 0; var top := 0.0; var marks: Array = []; var low := INF; var inside := false; var on_roof := false; var hit := 0
	while -rider.global_position.z < main.course.finish_s - 2.0 and n < 120 * 130:
		n += 1
		await bot.drive()
		var p := rider.global_position; var s := -p.z
		top = maxf(top, rider.speed()); low = minf(low, p.y - f.height(p.x, p.z))
		if n % 360 == 0: marks.append("%.0f@%.0f" % [s, rider.speed()])
		if s > 815.0 and s < 855.0 and absf(p.x - f.center(s) - cave.mid(s)) < 3.5 and p.y < f.height(p.x, p.z) + 2.5: inside = true
		if s > 1206.0 and s < 1222.0 and p.y > f.height(p.x, p.z) + 2.0: on_roof = true
		if rider.speed() < 1.0 and n > 600: hit += 1
		if hit > 700: break # står och stångar
		if id == "mitten" and s > 1196.0 and s < 1236.0 and n % 12 == 0: marks.append("[%.0f u%.1f +%.1f %.0f]" % [s, p.x, p.y - f.height(p.x, p.z), rider.speed()])
	print("  linje %s: %.1f s, topp %.1f m/s, lägst %.2f, inne %s, över stugan %s, stilla %d\n    s@v per 3 s: %s\n    luft: %s\n    bails: %s  %s" % [id, n / 120.0, top, low, inside, on_roof, hit, marks, airs, bails, notes])
	check(n < 120 * 110 and n > 120 * 45, "%s tar lagom tid" % id); check(hit < 700, "%s: ingen fastnar" % id)
	check(bails.size() <= 1 and notes.is_empty(), "%s går att åka hela vägen" % id)
	check(low > -0.9, "%s: ingen ramlar genom snön" % id)
	if id == "grottan": check(inside, "åker genom grottan")
	if id == "mitten": check(on_roof, "flyger över stugan")
	rider.bailed.disconnect(c1); rider.landed.disconnect(c3); main.session.respawned.disconnect(c4)
	neutral()


## Inga osynliga väggar: höjden får inte hoppa uppåt i färdriktningen eller i sidled någonstans på banan
func _things() -> void:
	var f: SnowField = main.field; var worst := 0.0; var where := ""
	for i in 6700:
		var s := i * 0.2
		var xs := PackedFloat32Array(); var c := f.center(s); var h := f.half(s)
		for j in 41: xs.append(c + lerpf(-h, h, j / 40.0))
		var a := f.heights(xs, s); var b := f.heights(xs, s + 0.02)
		for j in 41:
			if b[j] - a[j] > worst: worst = b[j] - a[j]; where = "s=%.1f u=%.1f" % [s, xs[j] - c]
	check(worst < 0.045, "inga väggar uppåt i backen (%.3f m på 2 cm, %s)" % [worst, where])


## Ravinen: upp på väggen med fart, ut över kanten och ner på väggen igen
func _pipe() -> void:
	var f: SnowField = main.field
	var g: SnowField.Gully = f.shapes.filter(func(o: SnowField.Shape) -> bool: return o is SnowField.Gully)[0]
	for t: Array in [[14.0, 45.0, 1.0], [18.0, 35.0, 1.0], [18.0, 50.0, 1.0], [18.0, 50.0, -1.0], [22.0, 40.0, -1.0]]:
		var s := 640.0; var yaw := deg_to_rad(-t[1] * t[2])
		rider.place(Vector3(f.center(s) + g.mid(s), 0, -s), yaw); rider.waiting = false
		rider.velocity = rider.velocity * 0.0 + RiderBody.yaw_dir(yaw) * t[0]
		var out := []; var bail := []; var c := func(q: String) -> void: bail.append(q)
		rider.bailed.connect(c)
		var peak := -9.0; var back := false; var flew := false
		for i in 400:
			await ticks(1)
			var p := rider.global_position; var q := -p.z
			var uu := absf(p.x - f.center(q) - g.mid(q))
			if rider.state == RiderBody.State.AIR and uu > g.w - 2.5: flew = true; peak = maxf(peak, p.y - f.base(q))
			elif flew and rider.state == RiderBody.State.GROUND and uu < g.w: back = true
			if i % 24 == 0: out.append("%.0f u%.1f y%.1f+%.1f v%.0f %s" % [q, p.x - f.center(q) - g.mid(q), p.y - f.base(q), p.y - f.height(p.x, p.z), rider.speed(), ["mark", "luft", "rail", "bail"][rider.state]])
		rider.bailed.disconnect(c)
		check(bail.is_empty() and rider.state == RiderBody.State.GROUND and peak > -4.0 and back, "%.0f m/s i %.0f grader: %.1f m över kanten och ner på väggen igen" % [t[0], t[1], peak])
		print(t, " bail ", bail, "\n   ", "\n    ".join(out))


## RB upp över ravinens kant: handplant, ner på väggen igen och poäng
func _plant() -> void:
	var f: SnowField = main.field
	var g: SnowField.Gully = f.shapes.filter(func(o: SnowField.Shape) -> bool: return o is SnowField.Gully)[0]
	for side: float in [1.0, -1.0]:
		var yaw := deg_to_rad(-48.0 * side)
		rider.place(Vector3(f.center(640) + g.mid(640), 0, -640), yaw); rider.waiting = false
		rider.velocity = RiderBody.yaw_dir(yaw) * 18.0
		var names := []; var c := func(q: Dictionary) -> void: names.append(q.name)
		var bail := []; var c2 := func(q: String) -> void: bail.append(q)
		main.session.tracker.trick_landed.connect(c); rider.bailed.connect(c2)
		var jerk := 0.0; var last := Vector3.INF; var turn := 0.0; var lq := rider.cur_q; var deep_in := false; var planted := false
		for i in 420:
			if i == 60: button(JOY_BUTTON_RIGHT_SHOULDER, true)
			await ticks(1)
			if rider.plant > 0.0:
				planted = true; button(JOY_BUTTON_RIGHT_SHOULDER, false)
			if last != Vector3.INF: jerk = maxf(jerk, rider.global_position.distance_to(last) * 120.0)
			if planted: turn = maxf(turn, lq.angle_to(rider.cur_q) * 120.0)
			lq = rider.cur_q; last = rider.global_position
			if planted and rider.state == RiderBody.State.GROUND: break
		button(JOY_BUTTON_RIGHT_SHOULDER, false)
		var a := absf(rider.global_position.x - f.center(-rider.global_position.z) - g.mid(-rider.global_position.z))
		print("  namn %s, bail %s, högsta fart %.1f, vridning %.1f rad/s, landar %.1f från mitten" % [names, bail, jerk, turn, a])
		check(planted and "Handplant" in names and bail.is_empty() and a < g.w, "handplant på %s sidan" % ("höger" if side > 0.0 else "vänster"))
		check(jerk < 30.0 and turn < 25.0, "mjuk hela vägen")
		main.session.tracker.trick_landed.disconnect(c); rider.bailed.disconnect(c2)
