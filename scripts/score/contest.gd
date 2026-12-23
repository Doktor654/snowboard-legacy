class_name Contest
extends Node
## Tävlingen: spelaren mot de åtta andra på tid. Man åker så många åk man hinner, poängen läggs ihop, högst vinner.
## Når man botten börjar man om från toppen direkt. Tricket man är mitt i när tiden går ut räknas.

signal counted(n: int) ## 3, 2, 1 och 0 = iväg
signal time_up
signal over(result: Dictionary)

enum Phase {OFF, COUNT, RUN, LAST, OVER}

const LENGTH := 180.0
const LAST_MAX := 6.0 ## Så länge får sista tricket hålla på
const FLOOR := 9000.0 ## Lägsta nivå på motståndet, för den som är ny
## Åkarnas del av nivån. Nivån är vad spelaren brukar få, så den som åker som vanligt hamnar i toppen men vinner inte gratis.
const SHARE := {"Doris": 1.08, "Gun-Britt": 0.94, "Nisse P": 0.82, "Bettan": 0.72, "Ragge": 0.58, "Lill-Jocke": 0.47, "Kebab-Kent": 0.36, "Slasken": 0.25}
## Vad de i snitt samlar på en tävling innan nivån räknats in, se contest:par i testerna
const PAR := {
	"hill": {"Ragge": 14200, "Gun-Britt": 27100, "Slasken": 12300, "Lill-Jocke": 22800, "Doris": 27500, "Bettan": 20300, "Kebab-Kent": 13700, "Nisse P": 15500},
	"street": {"Ragge": 7500, "Gun-Britt": 21900, "Slasken": 12800, "Lill-Jocke": 14100, "Doris": 22300, "Bettan": 10200, "Kebab-Kent": 13500, "Nisse P": 13700}}

var session: Session
var rivals: Rivals
var phase := Phase.OFF
var left := LENGTH
var count := 0.0
var laps := 1
var length := LENGTH ## Kortare i testerna
var result := {}
var _final: Array[Dictionary] = []
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func setup(s: Session, r: Rivals) -> void:
	session = s; rivals = r
	_rng.randomize()


func on() -> bool:
	return phase != Phase.OFF


## Allt på plats vid start. Åkarna ställs ut här, så anropa medan skärmen är täckt.
func start() -> void:
	phase = Phase.COUNT; left = length; count = 3.6; laps = 1; result = {}; _final.clear(); _wait = 0.0
	session.contest = self
	session.restart_top()
	session.challenges.teleported() # flera åk i rad är inte ett helt åk utan fall
	session.rider.inp.enabled = false
	rivals.tags = true
	rivals.start(RivalCrew.LIST.size(), true)
	var lv := level(session.course.id)
	for r in rivals.list:
		var par: float = PAR[session.course.id].get(r.info.name, 12000.0)
		r.gain = lv * SHARE.get(r.info.name, 0.5) * _rng.randf_range(0.85, 1.18) / par


## Tillbaka till fri åkning
func quit() -> void:
	if not on(): return
	phase = Phase.OFF
	session.contest = null
	session.rider.inp.enabled = true
	rivals.tags = false
	rivals.stop()
	if Game.data.riders and not Game.testing: rivals.enable(true)


func _physics_process(dt: float) -> void:
	match phase:
		Phase.COUNT:
			var was := ceili(count)
			count -= dt
			var now := ceili(count)
			if now != was and now >= 0 and now <= 3: counted.emit(now)
			if count <= 0.0: _go()
		Phase.RUN:
			left = maxf(0.0, left - dt)
			if left <= 0.0:
				phase = Phase.LAST; _wait = 0.0
				for q in rivals.standings():
					if q.rider != session.rider: _final.append({"name": q.name, "score": q.score, "you": false, "color": (q.rider as Rival).info.color})
				time_up.emit()
		Phase.LAST:
			_wait += dt
			var r := session.rider
			if r.state == RiderBody.State.GROUND and not r.butter or r.state == RiderBody.State.BAIL or _wait > LAST_MAX: _end()


func _go() -> void:
	phase = Phase.RUN
	session.rider.inp.enabled = true
	push(4.5)
	rivals.go()


## Skjuter ifrån nerför, så att man är igång direkt
func push(v: float) -> void:
	var r := session.rider
	r.waiting = false
	r.velocity = (Vector3.FORWARD - r.ground_n * Vector3.FORWARD.dot(r.ground_n)).normalized() * v


## Spelaren är nere: samla in combon och upp igen
func lap() -> void:
	if phase != Phase.RUN: return
	laps += 1
	var tr := session.tracker
	tr.bank(); tr.counts.clear() # nytt åk, samma trick ger full poäng igen
	session.rider.place(session.course.start_pos(), 0.0)
	push(8.0)
	session.respawned.emit()
	session.message.emit("Run %d" % laps)


func _end() -> void:
	phase = Phase.OVER
	var tr := session.tracker
	tr.bank()
	session.rider.inp.enabled = false
	_final.append({"name": "YOU", "score": tr.total, "you": true, "color": "ff2f7d"})
	_final.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score or a.score == b.score and a.you)
	var place := 1 + _final.find_custom(func(d: Dictionary) -> bool: return d.you)
	result = {"rows": _final, "place": place, "score": tr.total, "record": _save(place, tr.total)}
	over.emit(result)


## Platsen just nu, 1 är först
func place_now() -> int:
	return 1 + rivals.standings().find_custom(func(d: Dictionary) -> bool: return d.rider == session.rider)


# ---------------------------------------------------------------- nivå och rekord

static func saved(id: String) -> Dictionary:
	return (Game.data.contest as Dictionary).get(id, {})


## Vad spelaren brukar få på en tävling här. Första gången gissas det lågt från bästa åket, som ofta är en enda lyckad combo.
static func level(id: String) -> float:
	var s := saved(id)
	return maxf(FLOOR, float(s.get("level", FrontMenu.best_of(id) * 0.2)))


func _save(place: int, score: int) -> bool:
	var id := session.course.id; var s := saved(id).duplicate()
	var first := not s.has("place")
	var better := first or place < int(s.place) or place == int(s.place) and score > int(s.score)
	s.level = maxf(FLOOR, lerpf(level(id), score, 0.4))
	if better:
		s.place = place; s.score = score
	Game.data.contest[id] = s
	Game.save()
	return better


static func nth(n: int) -> String:
	return "%d%s" % [n, {1: "ST", 2: "ND", 3: "RD"}.get(n, "TH")]


static func clock(t: float) -> String:
	var s := ceili(t)
	return "%d:%02d" % [s / 60, s % 60]
