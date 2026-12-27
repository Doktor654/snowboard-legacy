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
## Hur bra de andra är. Skillnaden ligger mest i hur de åker (RivalBrain.LEVELS). De två svåraste får också bättre
## betalt per trick (edge): utan det hinner ingen ikapp en spelare som hoppar sig till fart hela vägen ner.
const LEVELS: Array[Dictionary] = [
	{"name": "CHILL", "sub": "They're hungover", "color": "9dff3c", "edge": 1.0},
	{"name": "SOLID", "sub": "They know what they're doing", "color": "28e0ff", "edge": 1.0},
	{"name": "SAVAGE", "sub": "Combos all the way down", "color": "ffc42e", "edge": 1.3},
	{"name": "LEGEND", "sub": "Good luck, mate", "color": "ff2f7d", "edge": 1.8},
]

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
var _crashes := {} ## Vem spelaren krockat med, och hur många gånger. Det glöms inte.


func setup(s: Session, r: Rivals) -> void:
	session = s; rivals = r
	r.crashed.connect(func(a: RiderBody, b: RiderBody) -> void:
		var o := b if a == s.rider else (a if b == s.rider else null)
		if o is Rival: _crashes[(o as Rival).info.name] = _crashes.get((o as Rival).info.name, 0) + 1)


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
	rivals.level = level()
	rivals.start(RivalCrew.LIST.size(), true)
	rivals.laps = true
	_crashes.clear()
	var hunter := Grudges.hunter() # den som är surast sitter i hasorna på spelaren hela tävlingen
	for r in rivals.list:
		r.edge = LEVELS[level()].edge
		r.brain.set_level(rivals.level) # de som redan var ute i fri åkning får rätt nivå, och ilskan läggs aldrig på två gånger
		r.brain.fire(Grudges.heat(r.info.name))
		if r.info.name == hunter: rivals.hunter = r


## Tillbaka till fri åkning
func quit() -> void:
	if not on(): return
	phase = Phase.OFF
	session.contest = null
	session.rider.inp.enabled = true
	rivals.tags = false
	rivals.stop(); rivals.level = 2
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
	var mood := Grudges.settle(_final, session.course.id, _crashes)
	result = {"level": level(), "rows": _final, "place": place, "score": tr.total, "record": _save(place, tr.total), "tags": mood.tags, "moods": mood.moods, "words": mood.words}
	result.quote = _quote(place)
	if not result.record: Game.save() # ilskan sparas även när placeringen inte var ny
	over.emit(result)


## Raden på resultattavlan: den som ville ha revansch, annars vinnaren, eller tvåan när spelaren vann
func _quote(place: int) -> Dictionary:
	if not RivalTalk.on(): return {}
	var who: String = rivals.hunter.info.name if rivals.hunter else (_final[1] if place == 1 else _final[0]).name
	var mood: String = result.moods.get(who, "won"); var rng := RandomNumberGenerator.new(); rng.seed = session.tracker.total + 7 * laps
	return {"who": who, "text": RivalLines.pick(who, mood, rng, result.words.get(who, {})), "rev": mood.begins_with("rev_")}


## Platsen just nu, 1 är först
func place_now() -> int:
	return 1 + rivals.standings().find_custom(func(d: Dictionary) -> bool: return d.rider == session.rider)


# ---------------------------------------------------------------- nivå och rekord

static func level() -> int:
	return clampi(int(Game.data.contest_level), 0, LEVELS.size() - 1)


## Bästa placeringen på en bana och nivå: {place, score} eller tomt. Rekord från före nivåerna räknas som Solid.
static func saved(id: String, l := -1) -> Dictionary:
	var d: Dictionary = (Game.data.contest as Dictionary).get(id, {})
	if d.has("place"): d = {"1": {"place": d.place, "score": d.score}}
	return d.get(str(level() if l < 0 else l), {})


func _save(place: int, score: int) -> bool:
	var id := session.course.id; var s := saved(id)
	var better := s.is_empty() or place < int(s.place) or place == int(s.place) and score > int(s.score)
	if better:
		var all := {}
		for l in LEVELS.size():
			if saved(id, l): all[str(l)] = saved(id, l)
		all[str(level())] = {"place": place, "score": score}
		Game.data.contest[id] = all
		Game.save()
	return better


static func nth(n: int) -> String:
	return "%d%s" % [n, {1: "ST", 2: "ND", 3: "RD"}.get(n, "TH")]


static func clock(t: float) -> String:
	var s := ceili(t)
	return "%d:%02d" % [s / 60, s % 60]
