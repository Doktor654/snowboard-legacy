class_name Rivals
extends Node3D
## De andra åkarna: vilka som är ute, krockar mellan alla på banan, och tider och poäng per åkare.
## Fri åkning: start(5). De håller sig i närheten av spelaren och börjar om från toppen när de är framme.
## Tävling: start(8, true) ställer upp dem vid start, go() släpper iväg dem, standings() ger ställningen,
## finished kommer när en åkare är i mål, stop() plockar bort alla. reset() börjar om i båda lägena.

signal finished(r: Rival)
signal crashed(a: RiderBody, b: RiderBody)

const FREE := 5 ## Så många är ute i fri åkning
const REACH := 0.78 ## Så nära mitt mot mitt tar man i varandra
const CRASH := 5.0 ## m/s rakt mot varandra som fäller båda
const INK := 8 ## Så många får tusch, samma tal som i comic.gdshader

var list: Array[Rival] = []
var race := false
var laps := false ## Tävling på tid: den som är nere tar ett åk till
var level := 2 ## Hur bra de är, se RivalBrain.LEVELS
var player: RiderBody
var course: Course
var terrain: Terrain
var comic: Comic
var tracker: TrickTracker
var map: RivalMap
var hunter: Rival ## Tävling: den som vill ha revansch håller sig nära spelaren, se Grudges
var _hunt_wait := 0.0
var tags := false ## Namn ovanför dem som är nära. Av i fri åkning: där syns bara tricks, combo och poäng
var _all: Array[RiderBody] = []
var _tick := 0
var _want := 0 ## Så många ska ut, en i taget
var _art := {} ## Bilder som läses i bakgrunden, per åkare
var _touch := {} ## Par som redan tar i varandra
var _rng := RandomNumberGenerator.new()


func setup(p: RiderBody, session: Session, t: Terrain, c: Comic, scenery: Node) -> void:
	player = p; course = session.course; terrain = t; comic = c; tracker = session.tracker
	map = RivalMap.new(course, scenery)
	_rng.seed = 41
	session.respawned.connect(func() -> void:
		if not race: spread())


## Inställningen "riders": av och på mitt under åkningen
func enable(on: bool) -> void:
	if race: return
	if on and _want > 0: return
	if on and list.is_empty():
		_want = FREE; warm(FREE)
	elif not on: stop()


## Bilderna till kläder och brädor läses i bakgrunden. Anropa i god tid före en tävling, annars läses de när start() körs.
func warm(n: int) -> void:
	for i in mini(n, RivalCrew.LIST.size()):
		if _art.has(i): continue
		_art[i] = Looks.files(RivalCrew.LIST[i].look)
		for f: String in _art[i]: ResourceLoader.load_threaded_request(f)


## En i taget kliver ut på banan när bilderna är lästa, så att spelet aldrig hackar
func _join() -> void:
	var i := list.size()
	if _want <= i:
		_want = 0
		return
	for f: String in _art[i]:
		if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
	var keep: Array = _art[i].map(func(f: String) -> Resource: return ResourceLoader.load_threaded_get(f))
	_add(i)
	keep.clear(); _art.erase(i)
	_meet_all()
	var r := list[i]
	r.fresh_run()
	var s := -player.global_position.z
	if not _again(r): _put(r, s + 40.0 + 35.0 * i if s + 240.0 < map.finish_s else _behind(s), 14.0)


func start(n: int, as_race := false) -> void:
	race = as_race
	n = clampi(n, 0, RivalCrew.LIST.size())
	hunter = null
	while list.size() > n: _drop(list.pop_back())
	_want = 0
	while list.size() < n: _add(list.size())
	_meet_all()
	reset()


func _meet_all() -> void:
	_touch.clear(); _all.assign([player]); _all.append_array(list)
	for r in list:
		r.brain.peers.assign(_all.filter(func(q: RiderBody) -> bool: return q != r))


func _add(i: int) -> void:
	var r := Rival.new()
	add_child(r)
	r.setup_rival(RivalCrew.LIST[i], i, course, map, player.t)
	r.brain.set_level(level)
	r.place(course.start_pos(), 0.0)
	r.vis = RivalVisual.new()
	r.vis.rider = r; r.vis.look = r.info.look; r.vis.goofy = r.info.goofy; r.vis.turn = i
	add_child(r.vis)
	r.fx = RivalFx.new()
	add_child(r.fx)
	r.fx.setup(r, terrain)
	var l := Label3D.new()
	l.name = "Tag"; l.text = r.info.name; l.font = Style.fat(); l.font_size = 64; l.outline_size = 22; l.pixel_size = 0.0034
	l.modulate = Color(r.info.color); l.outline_modulate = Color("14100f"); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.top_level = true
	r.vis.add_child(l)
	list.append(r)


func _drop(r: Rival) -> void:
	r.vis.queue_free(); r.fx.queue_free(); r.queue_free()


func stop() -> void:
	for r in list: _drop(r)
	list.clear(); _all.clear(); _touch.clear(); race = false; laps = false; _want = 0; hunter = null
	if comic: comic.crew([])


## Börja om: på startlinjen i en tävling, annars utspridda kring spelaren
func reset() -> void:
	_touch.clear()
	if not race:
		spread()
		return
	for i in list.size():
		var r := list[i]
		r.fresh_run(); r.brain.hold = true; r.brain.cap = INF
		var side := (1.0 if i % 2 else -1.0) * (1.9 + 1.9 * (i / 2)) # spelaren står i mitten
		r.launch(Vector3(map.field.center(map.start_s) + side, 0, -map.start_s), 0.0)
	_draw_near()


func go() -> void:
	for r in list: r.brain.hold = false


## Ställningen, bäst först. Spelaren är med som "You".
func standings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in list:
		out.append({"name": r.info.name, "score": r.score(), "time": r.time, "bails": r.bails, "done": r.done, "rider": r})
	out.append({"name": "You", "score": tracker.total + tracker.combo_points * tracker.multiplier(), "rider": player})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	return out


# ---------------------------------------------------------------- fri åkning

## Bilden klipper ändå när spelaren flyttas, så då får alla nya platser
func spread() -> void:
	var s := -player.global_position.z
	var at := 14.0
	for r in list:
		at += _rng.randf_range(12.0, 30.0)
		r.fresh_run(); r.brain.hold = false
		if s + at < map.finish_s - 30.0: _put(r, s + at, _rng.randf_range(12.0, 17.0))
		else: _put(r, _behind(s), player.speed() + 2.0)
	_draw_near()


func _behind(s: float) -> float:
	return maxf(map.top_s, s - _rng.randf_range(24.0, 34.0))


## Ett ledigt ställe i sidled på s
func _put(r: Rival, s: float, speed: float) -> void:
	var x := map.field.center(s)
	for i in 24:
		var q := map.field.center(s) + _rng.randf_range(-1.0, 1.0) * map.lane(s)
		var ok := map.clear(s, q, null, 0.8) and map.clear(s + 5.0, q, null, 0.8) and map.next_lip(s, q) > s + 6.0
		for o in _all:
			if o != r and absf(-o.global_position.z - s) < 7.0 and absf(o.global_position.x - q) < 3.0: ok = false
		if ok:
			x = q
			break
	r.launch(Vector3(x, 0, -s), speed)


## Syns platsen i bild?
func seen(p: Vector3) -> bool:
	if p.distance_to(player.global_position) < 9.0: return true
	var c := get_viewport().get_camera_3d()
	return c != null and p.distance_to(c.global_position) < 190.0 and (c.is_position_in_frustum(p) or c.is_position_in_frustum(p + Vector3.UP * 1.8))


## Nytt åk utom synhåll: från toppen om spelaren är där uppe, annars bakom hens rygg eller långt fram
func _again(r: Rival) -> bool:
	var s := -player.global_position.z
	var spots: Array[float] = [map.top_s]
	if race: spots.append(s + _rng.randf_range(200.0, 240.0))
	if s >= 130.0: spots.assign([_behind(s), s + _rng.randf_range(200.0, 240.0)])
	if player.speed() < 4.0 and s >= 130.0: spots.reverse()
	for q in spots:
		if q > map.finish_s - 60.0: continue
		var x := map.field.center(q)
		if seen(Vector3(x, map.field.height(x, -q), -q)): continue
		var room := true
		for o in _all:
			if o != r and absf(-o.global_position.z - q) < 8.0: room = false
		if not room: continue
		if race: r.next_run()
		else: r.fresh_run()
		r.brain.hold = false
		_put(r, q, 8.0 if q == map.top_s else (player.speed() + 2.5 if q < s else 14.0))
		return true
	return false


func lost_(r: Rival) -> bool:
	var off := map.field.off_piste(r.global_position.x, r.global_position.z)
	return off > (3.0 if map.field.sink > 0.0 else 10.0) or r.s() < map.top_s - 12.0 or r.s() > map.end_s


## Har någon stannat: ställ hen på snön och skjut ifrån nedför, åt det håll där det är fritt
func _push_off(r: Rival) -> void:
	var p := r.global_position; var s := r.s(); var x := move_toward(p.x, map.field.center(s + 5.0), 1.5)
	for q: float in [0.0, 2.0, -2.0, 4.0, -4.0]:
		if map.clear(s + 2.5, p.x + q * 0.5) and map.clear(s + 5.0, p.x + q): x = p.x + q; break
	r.global_position.y = map.field.height(p.x, p.z)
	r.heading = RiderBody.dir_yaw(Vector3(x - p.x, 0, -5.0))
	r.velocity = RiderBody.yaw_dir(r.heading) * 3.5
	r.brain.restart()


func _tend(r: Rival, dt: float) -> void:
	var s := r.s(); var me := -player.global_position.z
	r.stuck = r.stuck + dt if r.speed() < 1.0 and not r.waiting and not r.done and r.state != RiderBody.State.BAIL else 0.0
	if r.stuck > 0.9 and not lost_(r): _push_off(r)
	if not r.done and s >= map.finish_s and r.state == RiderBody.State.GROUND:
		r.done = true; r.tracker.bank()
		finished.emit(r)
	if r.done:
		r.since_done += dt
		if s > map.finish_s + 1.0 + (3.0 * (list.find(r) % 4) if r.speed() < 15.0 else 0.0): r.brain.finishing = true # glid ut och ställ dig
	var lost := lost_(r)
	if race:
		if (lost or r.stuck > 2.5) and not r.done:
			r.tracker.lose()
			_put(r, clampf(s, map.start_s, map.finish_s - 10.0), 4.0)
		elif r == hunter and not r.done: _stick(r, s - me, dt)
		elif r.done and laps and r.since_done > 0.3: _again(r) # tävlingen går på tid: ett åk till
		return
	var gap := s - me
	r.brain.cap = maxf(player.speed() * remap(clampf(gap, 38.0, 90.0), 38.0, 90.0, 0.85, 0.55), 8.0) if gap > 38.0 and not player.waiting else INF # ju längre före, desto lugnare: på Berget vinner de mycket i luften
	var gone := lost or r.stuck > 3.5 or gap < -42.0 or gap > (130.0 if player.speed() < 3.0 else 260.0) or (r.done and r.since_done > 3.0)
	if gone and (not seen(r.global_position) or (r.since_done > 12.0 and absf(gap) > 90.0) or r.stuck > 9.0 or lost): _again(r)


## Den som vill ha revansch: väntar in spelaren om hen kommit före, och dyker upp bakom igen om hen tappats bort ur bild
func _stick(r: Rival, gap: float, dt: float) -> void:
	r.brain.cap = maxf(player.speed() * 0.88, 8.5) if gap > 13.0 and not player.waiting else INF
	_hunt_wait = maxf(0.0, _hunt_wait - dt)
	if gap > -30.0 and gap < 60.0 or _hunt_wait > 0.0 or player.waiting: return
	if r.state != RiderBody.State.GROUND or r.tracker.combo.size() > 3 or seen(r.global_position): return
	var s := maxf(map.top_s, -player.global_position.z - _rng.randf_range(15.0, 20.0))
	var x := map.field.center(s)
	if seen(Vector3(x, map.field.height(x, -s), -s)): return
	for o in _all:
		if o != r and absf(-o.global_position.z - s) < 8.0: return
	_hunt_wait = 3.0
	r.tracker.bank()
	_put(r, s, player.speed() + 3.0)
	r.brain.restart()


# ---------------------------------------------------------------- krockar

func _physics_process(dt: float) -> void:
	if list.is_empty(): return
	_tick += 1
	var n := list.size()
	if _tick % 4 == 0: _tend(list[(_tick / 4) % n], dt * 4.0 * n)
	for i in _all.size():
		var a := _all[i]; var p := a.global_position
		for j in range(i + 1, _all.size()):
			var d := _all[j].global_position - p
			if a.state == RiderBody.State.GRIND and _all[j].state == RiderBody.State.GRIND: _queue(a, _all[j], d)
			if absf(d.z) < REACH and absf(d.x) < REACH and absf(d.y) < 1.5: _meet(a, _all[j], d)
			elif not _touch.is_empty(): _touch.erase(i * 16 + j)


## Två på samma räcke: den som kommer ifatt lägger sig bakom i stället för att åka igenom. Krock i full fart sköts av _meet.
func _queue(a: RiderBody, b: RiderBody, d: Vector3) -> void:
	if a.grind.rail != b.grind.rail or d.length() > 1.9: return
	var ahead := b if d.dot(a.velocity) > 0.0 else a
	var back := a if ahead == b else b
	var v := maxf(ahead.speed() - 0.3, 1.0)
	if back.speed() > v and back.speed() - ahead.speed() <= CRASH and back.velocity.dot(ahead.velocity) > 0.0:
		back.grind.spd = signf(back.grind.spd) * v
		back.velocity = back.velocity.normalized() * v


func _off_limits(r: RiderBody) -> bool:
	return r.state == RiderBody.State.BAIL or r.recover > 0.0 or (r is Rival and ((r as Rival).calm > 0.0 or (r as Rival).brain.hold))


func _meet(a: RiderBody, b: RiderBody, d: Vector3) -> void:
	d.y = 0.0
	var l := d.length()
	if l > REACH or a.state == RiderBody.State.BAIL or b.state == RiderBody.State.BAIL: return
	var n := d / l if l > 0.02 else Vector3.RIGHT
	var rel := a.velocity - b.velocity; rel.y = 0.0
	var hit := rel.dot(n)
	var pack := race and a != player and b != player and maxf(-a.global_position.z, -b.global_position.z) < 70.0 # startklungan: de andra knuffas men fäller inte varandra
	if hit > CRASH and not pack and not _off_limits(a) and not _off_limits(b):
		_crash(a, b, n, hit)
		return
	var key := _all.find(a) * 16 + _all.find(b)
	for q: Array in [[a, -n], [b, n]]: # knuff: isär, och den fart som är riktad mot den andra delas
		var r: RiderBody = q[0]; var way: Vector3 = q[1]
		if r.state == RiderBody.State.GRIND:
			if not _touch.has(key): r.grind.balance_v += 0.5 * signf(way.dot(RiderBody.yaw_dir(r.heading).cross(Vector3.UP)))
			continue
		if r.waiting: continue
		var step_ := way * minf((REACH - l) * 0.5, 0.05)
		if r.move_and_collide(step_, true) == null:
			r.global_position += step_
			if r.state == RiderBody.State.GROUND: r.global_position.y = r.field.height(r.global_position.x, r.global_position.z)
		if hit > 0.0: r.velocity += way * hit * 0.55
	if not _touch.has(key):
		_touch[key] = true
		for r: RiderBody in [a, b]: r.bumped.emit(clampf(hit / CRASH, 0.1, 1.0) * 0.5)


## Båda ramlar genom den vanliga bailen. Farten mot varandra delas och kropparna börjar på var sin sida om
## smällen, så att inget trycks isär med våld.
func _crash(a: RiderBody, b: RiderBody, n: Vector3, hit: float) -> void:
	var rel := a.velocity - b.velocity
	var mid := (a.global_position + b.global_position) * 0.5
	for q: Array in [[a, -n, b], [b, n, a]]:
		var r: RiderBody = q[0]; var way: Vector3 = q[1]
		if r == player and r.waiting: continue # den som står och väntar får stå kvar
		r.velocity = (r.velocity + way * hit * 0.6) * 0.85
		r.velocity.y = minf(r.velocity.y + minf(hit * 0.12, 1.6), 3.0) # benen slås undan: en liten studs och en snurr, aldrig mer än så
		r.yaw_rate = signf(way.cross(rel).y + 0.01) * minf(hit * 0.7, 8.0)
		if _room(r, way): r.hit_wall = Plane(way, mid + way * 0.05)
		r.do_bail("Crashed into %s" % ((q[2] as Rival).info.name if q[2] is Rival else "you"))
	crashed.emit(a, b)


## Plats för kroppen att börja en bit åt det hållet, utan vägg i vägen?
func _room(r: RiderBody, way: Vector3) -> bool:
	var p := r.global_position + Vector3.UP * 0.8
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + way * 1.9, 2)).is_empty()


# ---------------------------------------------------------------- bild

func _process(_dt: float) -> void:
	if _want > 0 and Engine.get_process_frames() % 12 == 0: _join()
	if list.size(): _draw_near()


## Ju längre bort, desto glesare räknas posen. Ur bild räknas inget alls.
func _draw_near() -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var eye := c.global_position; var ahead := -c.global_basis.z
	var ink: Array[Rival] = []
	for r in list:
		var d := r.global_position - eye
		var l := d.length()
		var v := r.vis
		v.show_me = l < 4.0 or (l < 240.0 and d.dot(ahead) > -2.0 and (c.is_position_in_frustum(r.global_position) or c.is_position_in_frustum(r.global_position + Vector3.UP * 1.7) or (l < 14.0 and d.normalized().dot(ahead) > 0.3)))
		var busy := r.state == RiderBody.State.AIR or r.recover > 0.0
		v.stride = 1 if l < 9.0 or (busy and l < 22.0) else (2 if l < 26.0 or (busy and l < 45.0) else (4 if l < 60.0 else 8))
		v.set_far(l > 70.0 or not v.show_me and l > 25.0)
		r.fx.near = v.show_me and l < 45.0
		r.coarse = l > 55.0 or (not v.show_me and l > 12.0)
		if v.show_me and l < 60.0: ink.append(r)
		var tag := v.get_node("Tag") as Label3D
		var a := smoothstep(34.0, 24.0, l) * smoothstep(2.5, 5.0, l) if tags else 0.0
		tag.visible = a > 0.02 and v.show_me and not v.talking # bubblan har namnet på sig
		if tag.visible:
			tag.global_position = v.global_position + Vector3.UP * 2.25
			tag.modulate.a = a; tag.outline_modulate.a = a
	if comic: comic.crew(ink)
