class_name RivalTalk
extends CanvasLayer
## Snacket: bestämmer vem av de andra som säger något, när, och var bubblan får ligga på skärmen.
## Raderna finns i RivalLines, utseendet i SpeechBubble. Bubblan täcker aldrig spelaren, landningen eller klockan och poängen.

const MOST := 2 ## Bubblor på en gång
const NEAR := 26.0 ## Längre bort hör man inget
const SICK := 600 ## Poäng för ett trick som är värt en kommentar
## Hur viktigt det är: 4 och uppåt får bryta tystnaden
const WEIGHT := {"crash": 6, "you_bail": 5, "rev_start": 5, "start": 5, "goal": 5, "won": 5, "lost": 5, "rev_won": 5, "rev_lost": 5, "they_bail": 3, "sick": 3, "pass": 2, "passed": 2, "rev_ride": 2, "brag": 1}
const LOUD := ["crash", "they_bail", "rev_start", "rev_lost"]
const DOES := {"start": ["nod", "point", "shrug"], "pass": ["wave"], "passed": ["fist", "shake"], "you_bail": ["clap", "facepalm"], "crash": ["fist"], "sick": ["clap", "nod"], "brag": ["fist"],
	"goal": ["shrug", "wave"], "won": ["fist", "clap"], "lost": ["shake", "facepalm"], "rev_start": ["point"], "rev_ride": ["point", "fist"], "rev_won": ["fist"], "rev_lost": ["shake", "fist"]}

var rider: RiderBody
var session: Session
var rivals: Rivals
var contest: Contest
var hud: Hud
var said: Array[Dictionary] = [] ## Det senaste som sagts: {who, when, text, at}, för tester
var _rng := RandomNumberGenerator.new() ## Egen slump, så att åkningen inte påverkas
var _live: Array[Dictionary] = [] ## {b: bubblan, r: åkaren, at: var den ligger, side}
var _spare: Array[SpeechBubble] = []
var _wait := {} ## Det bästa som hänt den senaste kvartssekunden: {r, when, left}
var _quiet := 3.0 ## Tid kvar innan nästa vanliga kommentar
var _since := 9.0
var _time := 0.0
var _spoke := {} ## åkarens id -> när hen sa något sist
var _side := {} ## åkarens id -> 1 framför spelaren, -1 bakom
var _known := {}
var _starts := 0


func setup(r: RiderBody, s: Session, rv: Rivals, c: Contest, h: Hud) -> void:
	rider = r; session = s; rivals = rv; contest = c; hud = h
	layer = 9; _rng.seed = 77 if Game.testing else int(Time.get_ticks_usec())
	for i in MOST:
		var b := SpeechBubble.new(); b.visible = false; add_child(b); _spare.append(b)
	r.bailed.connect(func(_x: String) -> void: _event(_nearest(NEAR), "you_bail"))
	r.teleported.connect(func() -> void: _side.clear())
	s.tracker.trick_landed.connect(func(t: Dictionary) -> void:
		if t.points >= SICK: _event(_nearest(NEAR), "sick"))
	s.finished.connect(func(_r: Dictionary) -> void: _event(_nearest(45.0), "goal"))
	rv.crashed.connect(func(a: RiderBody, b: RiderBody) -> void:
		if a == rider: _event(b as Rival, "crash")
		elif b == rider: _event(a as Rival, "crash"))
	c.over.connect(_on_over)
	h.visibility_changed.connect(func() -> void: visible = h.visible) # menyn stannar spelet, så det räcker inte att titta efter varje bild


static func on() -> bool:
	return bool(Game.data.get("trash_talk", true))


func hush() -> void:
	for l in _live: l.b.visible = false; _spare.append(l.b); _let_go(l.r)
	_live.clear(); _wait = {}; _quiet = 3.0


func _let_go(r: Variant) -> void:
	if not is_instance_valid(r) or r.vis == null: return
	r.vis.talking = false
	if r.vis.manner: r.vis.manner.stare = Vector3.INF


## Närmaste åkare inom räckhåll, helst en som syns
func _nearest(reach: float) -> Rival:
	var best: Rival = null; var top := INF
	for r in rivals.list:
		var d := r.global_position.distance_to(rider.global_position) + (0.0 if r.vis.show_me else 12.0) + (0.0 if r.state != RiderBody.State.BAIL else 8.0)
		if r == rivals.hunter: d -= 8.0
		if d < minf(top, reach): best = r; top = d
	return best


## Något har hänt. Det viktigaste inom en kvarts sekund vinner: en krock är också två fall.
func _event(r: Rival, when: String) -> void:
	if r == null or not on(): return
	if _wait and WEIGHT[_wait.when] >= WEIGHT[when]: return
	_wait = {"r": r, "when": when, "left": 0.22 if _wait.is_empty() else _wait.left}


func _meet_new(r: Rival) -> void:
	_known[r.get_instance_id()] = true
	r.bailed.connect(func(_c: String) -> void:
		if r.vis.show_me and r.global_position.distance_to(rider.global_position) < 22.0: _event(r, "they_bail"))
	r.tracker.trick_landed.connect(func(t: Dictionary) -> void:
		if t.points >= SICK and r.vis.show_me and r.global_position.distance_to(rider.global_position) < 20.0: _event(r, "brag"))


func _process(dt: float) -> void:
	_time += dt; _since += dt; _quiet = maxf(0.0, _quiet - dt)
	visible = hud == null or hud.visible
	if rivals.list.is_empty() or not on():
		if _live.size() or _wait: hush()
		_known.clear(); _side.clear(); _starts = 0
		return
	for r in rivals.list:
		if not _known.has(r.get_instance_id()): _meet_new(r)
	_watch()
	if contest.phase == Contest.Phase.COUNT: _before_start()
	else: _starts = 0
	if _wait:
		_wait.left -= dt
		if _wait.left <= 0.0:
			var w := _wait; _wait = {}
			if is_instance_valid(w.r): _try(w.r, w.when)
	for i in range(_live.size() - 1, -1, -1):
		var l := _live[i]; var b: SpeechBubble = l.b
		if not is_instance_valid(l.r) or not b.step(dt):
			b.visible = false; _spare.append(b); _let_go(l.r); _live.remove_at(i)
	if _live.size(): _lay_out(dt)


## Vem kör om vem? Två meters marginal, så att det inte räknas fram och tillbaka
func _watch() -> void:
	var s := -rider.global_position.z
	for r in rivals.list:
		var id := r.get_instance_id(); var ds := r.s() - s
		var now := 1 if ds > 2.0 else (-1 if ds < -2.0 else 0)
		if now == 0: continue
		var was: int = _side.get(id, now); _side[id] = now
		if was == now or rider.waiting or absf(ds) > 9.0 or r.done or r.calm > 0.0: continue
		if absf(r.global_position.x - rider.global_position.x) > 11.0 or r.speed() < 4.0 and now > 0: continue
		_event(r, "pass" if now > 0 else "passed")
	var h := rivals.hunter # den som jagar påminner om det ibland
	if h and _since > 11.0 and _quiet <= 0.0 and _wait.is_empty() and contest.phase == Contest.Phase.RUN and h.vis.show_me and h.global_position.distance_to(rider.global_position) < 18.0: _event(h, "rev_ride")


## En eller två rader på startlinjen. Den som vill ha revansch börjar alltid.
func _before_start() -> void:
	if _starts == 0 and contest.count < 3.5:
		_starts = 1; _quiet = 0.0
		if rivals.hunter: _say(rivals.hunter, "rev_start", 2.9)
		else: _say(_beside(null), "start", 2.0)
	elif _starts == 1 and contest.count < 1.9:
		_starts = 2
		_say(_beside(_live[0].r if _live else null), "start", 2.0)


## Någon av dem som står närmast på linjen, men på andra sidan om den som redan pratar
func _beside(not_: Variant) -> Rival:
	var l: Array[Rival] = []
	for r in rivals.list:
		var dx := r.global_position.x - rider.global_position.x
		if r == not_ or absf(dx) > 6.5: continue
		if not_ != null and signf(dx) == signf(not_.global_position.x - rider.global_position.x): continue
		l.append(r)
	return l[_rng.randi() % l.size()] if l else null


## Vinnaren hånar, förloraren gnäller. Den som ville ha revansch går först.
func _on_over(res: Dictionary) -> void:
	var moods: Dictionary = res.get("moods", {})
	var r: Rival = rivals.hunter if rivals.hunter else _nearest(60.0)
	if r: _event(r, moods.get(r.info.name, "won"))


func _try(r: Rival, when: String) -> void:
	var big: bool = WEIGHT[when] >= 5
	if _live.size() >= MOST or _live.any(func(l: Dictionary) -> bool: return l.r == r): return
	if not big and (_quiet > 0.0 or _live.size()): return
	if big and _since < 1.6: return
	if _time - _spoke.get(r.get_instance_id(), -99.0) < (3.5 if big else 12.0): return
	if when in ["pass", "passed"] and r == rivals.hunter and _rng.randf() < 0.5: when = "rev_ride"
	_say(r, when)


func _say(r: Rival, when: String, time := 0.0) -> void:
	if r == null or _spare.is_empty() or not on(): return
	var who: String = r.info.name
	var t := RivalLines.pick(who, when, _rng, contest.result.get("words", {}).get(who, Grudges.words(who)))
	if t == "": return
	var b: SpeechBubble = _spare.pop_back()
	b.say(t, who, Color(r.info.color), when in LOUD or t.to_upper() == t and t.length() > 6, when.begins_with("rev_"), time)
	_live.append({"b": b, "r": r, "at": Vector2.INF, "side": -1})
	r.vis.talking = true
	_spoke[r.get_instance_id()] = _time
	_since = 0.0; _quiet = _rng.randf_range(6.0, 9.0) if session.contest else _rng.randf_range(8.0, 13.0)
	said.append({"who": who, "when": when, "text": t, "at": _time})
	if said.size() > 400: said.remove_at(0)
	if DOES.has(when) and r.vis.manner: r.vis.manner.act(DOES[when][_rng.randi() % DOES[when].size()], minf(b.life, 1.8))


# ---------------------------------------------------------------- plats på skärmen

func _spot(cam: Camera3D, p: Vector3, half: float, up: float) -> Rect2:
	if cam.is_position_behind(p): return Rect2()
	var a := cam.unproject_position(p); var b := cam.unproject_position(p + Vector3.UP * up)
	var w := half * absf(b.y - a.y) / maxf(up, 0.1)
	return Rect2(a.x - w, minf(a.y, b.y), w * 2.0, absf(a.y - b.y))


## Det som aldrig får täckas: spelaren, dit hen är på väg, och klockan, poängen och nedräkningen
func _keep(cam: Camera3D, view: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var p := rider.global_position
	out.append(_spot(cam, p - Vector3.UP * 0.35, 1.25, 2.5))
	var v := rider.velocity; var t := 0.9
	if rider.state == RiderBody.State.AIR: t = clampf(rider.land_eta, 0.1, 3.0)
	if v.length() > 4.0:
		for k: float in [0.5, 1.0]:
			var q := p + v * t * k
			if rider.state != RiderBody.State.AIR or k == 1.0: q.y = rider.field.height(q.x, q.z)
			out.append(_spot(cam, q - Vector3.UP * 0.3, 1.7, 2.0))
	out.append(Rect2(view.x - 390, 0, 390, 150))
	if session.contest: out.append(Rect2(0, 0, 430, 160))
	if contest.phase == Contest.Phase.COUNT: out.append(Rect2(view.x * 0.5 - 190, view.y * 0.19 - 130, 380, 260))
	else: out.append(Rect2(view.x * 0.5 - 200, 80, 400, 90))
	return out


const PLACES: Array[Vector2] = [Vector2(0, -1), Vector2(-0.8, -1), Vector2(0.8, -1), Vector2(-1, -0.35), Vector2(1, -0.35), Vector2(-1.7, -1), Vector2(1.7, -1), Vector2(-2.2, -0.2), Vector2(2.2, -0.2)]


func _lay_out(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var view := get_viewport().get_visible_rect().size
	var keep := _keep(cam, view)
	for l in _live:
		var r: Rival = l.r; var b: SpeechBubble = l.b
		if r.vis.manner: r.vis.manner.stare = rider.global_position + Vector3.UP * 1.3
		var head := r.vis.global_position + r.vis.global_basis.y * (1.62 if r.state != RiderBody.State.BAIL else 0.5) + Vector3.UP * 0.22
		var loc := cam.global_transform.affine_inverse() * head
		var k := clampf(remap(-loc.z, 7.0, 30.0, 1.0, 0.72), 0.72, 1.0)
		var half := b.size * 0.5 * k
		var room := Rect2(half + Vector2(22, 26), view - half * 2.0 - Vector2(44, 52))
		var mouth: Vector2; var best := Vector2.ZERO
		if loc.z > -0.6: # bakom kameran: bubblan ligger vid kanten och svansen pekar ut ur bild
			var side := signf(loc.x + 0.001)
			mouth = Vector2(view.x * 0.5 + side * (view.x * 0.5 + 30.0), view.y * 0.62)
			best = Vector2(mouth.x - side * (half.x + 70.0), view.y * 0.52)
			l.side = -1
		else:
			mouth = cam.unproject_position(head)
			var low := INF
			for i in PLACES.size():
				var w := PLACES[i]
				var c := (mouth + Vector2(w.x * (half.x + 26.0), w.y * (half.y + 40.0))).clamp(room.position, room.end)
				var box := Rect2(c - half, half * 2.0).grow(10.0)
				var bad := 12.0 * i + (0.0 if i == l.side else 60.0) # hellre kvar än hoppa runt
				for q in keep: bad += 0.05 * box.intersection(q).get_area() + (400.0 if box.intersects(q) else 0.0)
				for o in _live:
					if o == l or o.at == Vector2.INF: continue
					var other := Rect2(o.at - o.b.size * 0.5 * o.b.far, o.b.size * o.b.far).grow(6.0)
					if box.intersects(other): bad += 900.0
				if box.has_point(mouth): bad += 250.0
				if bad < low: low = bad; best = c; l.side = i
		best = best.clamp(room.position, room.end)
		l.at = best if l.at == Vector2.INF else (l.at as Vector2).lerp(best, 1.0 - exp(-11.0 * dt))
		b.put(l.at, mouth, k)
