class_name Radio
extends AudioStreamPlayer
## Radio Skavsår: pratar ibland mellan två låtar. Jukeboxen väljer låt som vanligt, radion håller bara den nya
## låten pausad tills den är klar och låter den smyga igång under sista repliken.
## Klippen och data/radio.json byggs av tools/make_radio.py.

signal on_air(who: String)
signal off_air

const LANGS := {"sv": "Svenska", "en": "English"}
const WHO := {"dj": "Ronny Halka", "rek": "A word from our sponsors", "korv": "Göte, hot dogs", "hot": "A word from our sponsors", "gosta": "Gösta, on the lift", "rob": "Piste report", "kor": "The station that stays"}
const MIN_MUSIC := 100.0 ## så många sekunder musik måste det vara mellan pauserna
const MAX_MUSIC := 300.0 ## efter så här mycket musik kommer den säkert
const MIN_SONG := 45.0 ## låten som tog slut måste ha hörts så här länge
const LEAD := 4.5 ## låten börjar så här lång tid innan Ronny har pratat klart
const DUCK := -15.0
const MEMORY := 22 ## så många klipp innan samma får komma igen
static var _data := {}
var music: Jukebox
var on := false
var quiet := false ## boomboxen är på: säg ingenting
var _plan: Array[Dictionary] = []
var _clip := {}
var _t := 0.0 ## tid in i klippet
var _duck := 0.0
var _heard := MAX_MUSIC ## musik sedan förra pausen. Första hela låten efter start följs alltid av radio.
var _played := 0.0 ## så länge den här låten har hörts
var _song := {}
var _before := {}
var _last := 0.0
var _course_said := false


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/radio.json"))
	return _data


static func station() -> String:
	return "%s %s" % [data().station, data().freq]


static func step_lang(d: int) -> String:
	var k := LANGS.keys()
	return k[posmod(k.find(Game.data.radio_lang) + d, k.size())]


static func path(c: Dictionary) -> String:
	return "res://assets/radio/%s/%s.ogg" % [Game.data.radio_lang, c.id]


func setup(m: Jukebox) -> void:
	bus = "Radio"
	music = m
	if not LANGS.has(Game.data.radio_lang): Game.data.radio_lang = "sv"
	music.started.connect(_new_song)
	music.finished.connect(_song_over) # efter jukeboxens egen koppling: nästa låt är redan vald
	finished.connect(_next_clip)


func silence() -> void:
	set_process(false)
	music.started.disconnect(_new_song); music.finished.disconnect(_song_over)
	cut()
	stream = null


func _new_song(s: Dictionary) -> void:
	if on: cut() # någon bytte låt i menyn
	_before = _song; _song = s; _last = _played; _played = 0.0


func _song_over() -> void:
	if Game.data.radio < 0.05 or _last < MIN_SONG or _heard < MIN_MUSIC or randf() > remap(_heard, MIN_MUSIC, MAX_MUSIC, 0.5, 1.0):
		return
	talk(plan(_before))


## Kör en radiopaus. over = prata ovanpå låten som redan spelar.
func talk(clips: Array[Dictionary], over := false) -> void:
	clips = clips.filter(func(c: Dictionary) -> bool: return ResourceLoader.exists(path(c)))
	if clips.is_empty() or quiet: return
	_plan = clips; on = true; _heard = 0.0
	if not over: music.stream_paused = true
	_next_clip()


func _next_clip() -> void:
	if not on: return
	if _plan.is_empty():
		cut()
		return
	_clip = _plan.pop_front(); _t = 0.0
	remember(_clip.id)
	stream = load(path(_clip))
	play()
	on_air.emit(WHO[_clip.who])


## Tystar radion direkt och släpper fram låten
func cut() -> void:
	if not on: return
	on = false; _plan.clear()
	stop()
	music.stream_paused = false
	off_air.emit()


## Nästa låt på styrkorset hoppar över pratet i stället, om det pratas
func skip() -> bool:
	if not on: return false
	cut()
	return true


## Smakprov i inställningarna: en jingel, så att man hör volymen och språket
func taste(again := false) -> void:
	if Game.data.radio < 0.05:
		cut()
	elif again or not on:
		cut()
		talk([_pick("jingel")] as Array[Dictionary], true)


func duck_db() -> float:
	return _duck


func _process(dt: float) -> void:
	if on:
		_t += dt
		if music.stream_paused and _plan.is_empty() and _clip.kind == "prat" and _t > float(_clip.len[Game.data.radio_lang]) - LEAD:
			music.stream_paused = false; _duck = DUCK
	if music.playing and not music.stream_paused:
		_heard += dt; _played += dt
	var goal := DUCK if on else 0.0
	if _duck != goal or on:
		_duck = move_toward(_duck, goal, dt * (60.0 if on else 13.0))
		if music.now: music.volume_db = float(music.now.gain) + _duck


# ------------------------------------------------------------------ vad som sägs

## En paus: kanske en jingel, kanske reklam, och till sist Ronny över introt. Om låten som just var får han prata först.
func plan(song: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if randf() < 0.6: out.append(_pick("jingel"))
	var about := _pick("prat", "own" if song.has("own") else str(song.get("file", "-")))
	var first := about.size() > 0 and randf() < 0.5
	if first: out.append(about)
	if first or randf() < 0.65: out.append(_pick("info" if randf() < 0.4 else "reklam"))
	if not first:
		var here := _pick("prat", "", _course())
		if here and (not _course_said or randf() < 0.35):
			_course_said = true; out.append(here)
		else: out.append(_pick("prat"))
	return out.filter(func(c: Dictionary) -> bool: return c.size() > 0)


func _course() -> String:
	return str(Game.data.course)


## Ett klipp av rätt sort som inte har gått nyligen. Vanliga klipp tar det äldsta om alla har gått, de om en låt eller bana väntar.
func _pick(kind: String, song := "", course := "") -> Dictionary:
	var fresh: Array[Dictionary] = []; var old := {}; var age := 1 << 20; var recent: Array = _recent()
	for c: Dictionary in data().clips:
		if c.kind != kind or c.song != song or c.course != course or (c.after != "" and not c.after in recent): continue
		var i := recent.rfind(c.id)
		if i < 0: fresh.append(c)
		elif i < age: age = i; old = c
	if fresh.size(): return fresh.pick_random()
	return old if song == "" and course == "" else {}


## De senaste klippen sparas, så att inget kommer igen direkt efter en omstart
func remember(id: String) -> void:
	var r := _recent()
	r.erase(id); r.append(id)
	while r.size() > MEMORY: r.pop_front()


func _recent() -> Array:
	if not Game.data.radio_recent is Array: Game.data.radio_recent = []
	return Game.data.radio_recent
