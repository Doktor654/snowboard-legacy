class_name RivalBrain
extends RiderInput
## Kör en av de andra åkarna genom samma spakar och knappar som spelaren har. Väljer linje ur RivalMap,
## bestämmer trick efter hur länge hen är i luften, balanserar på räcken och håller undan för folk.

const LOOK_T := 0.7 ## Så många sekunder fram siktar hen

var b: RiderBody
var map: RivalMap
var info: Dictionary ## Rad ur RivalCrew.LIST
var rng := RandomNumberGenerator.new()
var skill := 0.5
var peers: Array[RiderBody] = [] ## Alla andra på banan, spelaren också
var hold := false ## Står still och väntar på start
var finishing := false
var cap := INF ## Fartgräns som håller ihop gänget i fri åkning
var spot: RivalMap.Spot
## Nivån: hur ofta hen hoppar till på plan mark, hur gärna hen håller liv i combon, hur ofta det går snett, och om hen tuckar
const LEVELS: Array[Dictionary] = [
	{"skill": -0.25, "flash": 0.25, "chain": 0.25, "save": 0.0, "bail": 1.4, "tuck": false},
	{"skill": 0.0, "flash": 0.60, "chain": 0.62, "save": 0.25, "bail": 0.8, "tuck": true},
	{"skill": 0.12, "flash": 0.90, "chain": 0.84, "save": 0.68, "bail": 0.35, "tuck": true},
	{"skill": 0.25, "flash": 1.00, "chain": 0.95, "save": 0.93, "bail": 0.12, "tuck": true},
]
var flash := 0.6
var chain := 0.6
var bail := 0.1
var save := 0.0 ## Hur ofta hen räddar en combo med en revert när tiden håller på att gå ut
var tracker: TrickTracker
var _saved := false
var tucks := true
var last_run := {} ## Det man tog förra åket väljs mer sällan

var _from := Vector2.ZERO ## s, x där linjen börjar
var _to := Vector2.ZERO ## s, x där den är rak
var _end := -INF
var _wave := Vector2(0.0, 30.0) ## Hur brett och hur långt hen svänger på vägen
var _dodge := 0.0
var _dodge_go := 0.0
var _brake_go := false
var _wall_go := INF ## Hit i sidled för att gå fri från något hårt
var _tick := 0
var _was := RiderBody.State.GROUND
var _lip := INF
var _lip_done := -INF
var _pop_at := INF
var _dir := 1.0
var _trick := {}
var _butter := {}
var _slide := {}
var _revert_at := -1.0
var _slip_at := INF
var _show := -1.0 ## Laddar ett hopp på plan mark: tid kvar till avstampet
var _rest := 1.0 ## Tid på snön innan nästa


func setup(body: RiderBody, m: RivalMap, i: Dictionary, seed_: int) -> void:
	b = body; map = m; info = i; rng.seed = seed_
	set_level(2)


func set_level(l: int) -> void:
	var d := LEVELS[clampi(l, 0, LEVELS.size() - 1)]
	skill = clampf(info.skill + d.skill, 0.15, 1.0)
	# var och en är olika bra på det också: Doris och Gun-Britt håller igång längst, Slasken tappar det
	flash = clampf(d.flash * (0.7 + 0.45 * info.skill), 0.0, 1.0)
	chain = clampf(d.chain * (0.82 + 0.22 * info.skill), 0.0, 0.985)
	bail = info.bail * d.bail; save = d.save * (0.75 + 0.27 * info.skill); tucks = d.tuck


## Hen har något att bevisa: 1..3 = hur arg. Åker bättre och faller mer sällan än på sin vanliga nivå. Anropas efter set_level.
func fire(heat: int) -> void:
	if heat < 1: return
	var k := 0.16 + 0.11 * heat
	skill = clampf(skill + 0.05 + 0.05 * heat, 0.15, 1.0)
	flash = lerpf(flash, 1.0, k); chain = lerpf(chain, 0.97, k); save = lerpf(save, 0.95, k)
	bail *= 1.0 - k; tucks = true


func restart() -> void:
	spot = null; _end = -INF; _dodge = 0.0; _dodge_go = 0.0; _trick = {}; _butter = {}; _slide = {}
	_lip = INF; _lip_done = -INF; _pop_at = INF; _was = RiderBody.State.GROUND; _revert_at = -1.0; finishing = false; _show = -1.0; _rest = 0.8
	enabled = true; _set_jump(false); jump_released = false


func poll(dt: float) -> void:
	steer = Vector2.ZERO; tweak = 0.0; tweak_edge = 0; revert_pressed = false; grab = Grab.NONE
	jump_pressed = false; jump_released = false
	if hold or not enabled:
		jump = false
		return
	var p := b.global_position
	var s := -p.z
	_tick += 1
	var fresh := b.state != _was
	if fresh and b.state == RiderBody.State.GROUND: _landed(s)
	match b.state:
		RiderBody.State.GROUND: _ground(s, p.x, dt)
		RiderBody.State.AIR: _air(fresh or b.air_time < 0.012, s)
		RiderBody.State.GRIND: _grind(fresh, s)
		_:
			_set_jump(false); _end = -INF; _butter = {}; _trick = {}
	_was = b.state


func _set_jump(down: bool) -> void:
	jump_pressed = down and not jump
	jump_released = jump and not down
	jump = down


func _landed(s: float) -> void:
	_lip = INF
	var on := rng.randf() < chain # håller igång combon, eller låter den landa på kontot
	if _trick.get("name", false) and rng.randf() < (0.15 + 0.35 * skill if on else 0.1): _revert_at = 0.25 # en revert håller liv i combon
	_show = -1.0; _rest = rng.randf_range(0.06, 0.2 + 0.3 * (1.0 - skill)) if on else rng.randf_range(2.1, 3.4)
	_trick = {}
	if spot == null or s > spot.s0 + 1.0 and (spot.rail == null or s > spot.rail.points[0].z * -1.0): _end = -INF


# ---------------------------------------------------------------- linje

## Var i sidled linjen går s meter ner
func line(s: float) -> float:
	var x := lerpf(_from.y, _to.y, smoothstep(_from.x, _to.x, s)) if _to.x > _from.x else _to.y
	if _wave.x != 0.0:
		x += _wave.x * sin((s - _from.x) / _wave.y * TAU) * smoothstep(0.0, 8.0, s - _from.x) * smoothstep(0.0, 12.0, _to.x - 4.0 - s)
	return x


func _open(own: RivalMap.Spot) -> bool:
	var s := _from.x + 3.0
	while s < _end:
		if not map.clear(s, line(s), own): return false
		s += 2.0
	return true


func _plan(s: float, x: float) -> void:
	var v := maxf(b.speed(), 5.0)
	_from = Vector2(s, x); _butter = {}; _slip_at = INF
	var best: RivalMap.Spot = null; var top := 0.0
	var best_to := Vector2.ZERO; var best_wave := Vector2.ZERO
	var love: Dictionary = info.love
	for o in map.spots:
		if o.s0 < s + 4.0: continue
		if o.s0 > s + 120.0 or o.s0 > map.finish_s: break
		var at := o.s0 - minf(o.straight, (o.s0 - s) * 0.5)
		var tx := o.x + rng.randf_range(-o.w, o.w)
		if absf(tx - x) > 0.36 * minf(1.0, 19.0 / v) * (at - s) + 0.4: continue
		var w: float = love.get(o.kind, 0.5) * (1.0 - o.hard * (1.1 - skill)) / (1.0 + (o.s0 - s) / 45.0) * rng.randf_range(0.25, 1.0)
		if last_run.has(o.id): w *= 0.45
		for q in peers:
			if q is Rival and (q as Rival).brain.spot == o and absf(-q.global_position.z - s) < 24.0: w *= 0.12
		if w < top or w < 0.04: continue
		_to = Vector2(at, tx); _end = o.s0; _wave = Vector2.ZERO
		var free := at - s
		if free > 32.0: _wave = Vector2(love.get("carve", 0.5) * rng.randf_range(1.0, 2.6) * (1.0 if rng.randf() < 0.5 else -1.0), clampf(v * rng.randf_range(2.0, 2.7), 24.0, 44.0))
		if not _open(o):
			_wave = Vector2.ZERO
			if not _open(o): continue
		best = o; top = w; best_to = _to; best_wave = _wave
	spot = best
	if best:
		_to = best_to; _wave = best_wave; _end = best.s1
		last_run[best.id] = true
	else: # inget att ta: åk en bit i ett eget spår
		var ok := false
		for i in 12:
			var l := rng.randf_range(22.0, 38.0)
			var c := map.field.center(s + l)
			_to = Vector2(s + l, clampf(c + rng.randf_range(-1.0, 1.0) * map.lane(s + l), x - 0.36 * l, x + 0.36 * l)); _end = s + l
			_wave = Vector2(love.get("carve", 0.5) * rng.randf_range(0.6, 2.0) * (1.0 if i % 2 else -1.0), 30.0) if i < 6 else Vector2.ZERO
			if _open(null): ok = true; break
		if not ok:
			_to = Vector2(s + 14.0, move_toward(x, map.field.center(s + 14.0), 4.0)); _end = s + 14.0; _wave = Vector2.ZERO
	var free := _to.x - s - 6.0
	var smear: float = love.get("butter", 0.3); var need := v * (1.6 if smear < 0.99 else 1.25) # Nisse P tar varje chans, också de korta
	if free > need and v > 6.5 and rng.randf() < smear:
		var from := s + rng.randf_range(2.0, maxf(2.1, free - need))
		_butter = {"from": from, "to": from + v * rng.randf_range(0.8, 1.5), "end": 1.0 if rng.randf() < 0.5 else -1.0,
			"turns": 0 if rng.randf() > skill else (1 if rng.randf() < 0.5 else 2), "dir": 1.0 if rng.randf() < 0.5 else -1.0}
		_wave = Vector2.ZERO


func _ground(s: float, x: float, dt: float) -> void:
	if finishing: # bromsa in och ställ dig
		if b.speed() > 9.0: steer.y = 1.0
		else: enabled = false
		return
	var v := b.speed()
	var late := spot != null and v > 28.0 and map.megas.size() and s < spot.s0 and absf(spot.x - x) - spot.w > 0.36 * 19.0 / v * 1.5 * (spot.s0 - s) + 1.0 # landade för långt ner och för fort: hinner inte ligga rätt, ta något annat
	if s >= _end or late: _plan(s, x)
	if _tick % 8 == 0: _look_around(s, x, v)
	_dodge = move_toward(_dodge, _dodge_go, dt * 5.0)
	var set_ := spot != null and s > spot.s0 - 2.0 # på rampen: inget vinglande
	var look := clampf(v * LOOK_T, 5.0, 19.0)
	var aim := line(s + look) + (0.0 if set_ else _dodge)
	if _wall_go < INF: aim = _wall_go; look = minf(look, 11.0)
	if map.launching(s, x, v * 0.8): aim = x + clampf(aim - x, -1.6, 1.6) # rakt på en stor kant
	var c := b.field.center(s + look); var h := b.field.half(s + look) - 1.4
	aim = map.through(s, x, s + look, clampf(aim, c - h, c + h))
	if spot == null or spot.straight < 50.0: aim = map.over(s, x, v, look, aim)
	if map.finish_s - s < (60.0 if v < 30.0 else 100.0) or s < 14.0 and absf(x - c) < 3.4: aim = clampf(aim, c - 3.2, c + 3.2) # mitt i bågarna
	var e := angle_difference(b.heading, RiderBody.dir_yaw(Vector3(aim - x, 0, -look)))
	steer.x = clampf(-e * 2.6, -1.0, 1.0)
	if v < 6.0: steer.y = -0.8
	elif not set_ and (_brake_go or v > cap + 1.0): steer.y = 0.7
	elif absf(e) < 0.16 and v < cap - 1.5 and (set_ or tucks or info.get("fast", false)): steer.y = -0.8
	if tracker and tracker.combo.size() > 1:
		if tracker.combo_left > 0.5: _saved = false
		elif not _saved and not b.butter and _show < 0.0 and not jump: # sista chansen
			_saved = true
			if rng.randf() < save: revert_pressed = true
	if _revert_at >= 0.0:
		_revert_at -= dt
		if _revert_at < 0.0: revert_pressed = true
	_press(s, v)
	_hop(s, x, v)
	_pose(s, x, v, dt)


## Press mellan två grejer, ibland med ett varv runt änden
func _press(s: float, v: float) -> void:
	if _butter.is_empty() or s < _butter.from: return
	var stop: bool = s > _butter.to or absf(_dodge_go) > 0.5 or v < 4.0
	if _butter.turns > 0 and b.butter:
		var want: float = _butter.turns * PI
		if absf(b.butter_angle) + absf(b.swing_v) / 11.8 > want - 0.35: stop = true
		else:
			steer.x = 0.95 * _butter.dir; steer.y = 0.0
			stop = s > _butter.to + v * 0.9
	if stop: _butter = {}
	else: tweak = _butter.end


## Hoppar till och gör något på plan mark mellan två grejer. Det är så man håller liv i en combo, och det går fortare också.
func _pose(s: float, x: float, v: float, dt: float) -> void:
	if _show >= 0.0:
		_show -= dt
		_set_jump(_show > 0.0)
		if _show < 0.18 and info.love.get("spin", 0.5) > 0.2: steer.x = -_dir # vrid upp
		return
	if b.time_in_state < _rest or b.revert_t > 0.0 or jump or jump_released or not _butter.is_empty() or b.butter or v < 7.0 or absf(_dodge_go) > 0.5: return
	if b.time_in_state > _rest + 0.6: # hoppade inte över chansen, men ville inte
		_rest = b.time_in_state + 0.5
		return
	var load_ := rng.randf_range(0.28, 0.5)
	var far := v * (load_ + 0.8 + 0.25 * (1.0 - skill)) + 1.5 # laddning, luft och lite marginal
	if spot and s + far > spot.s0 and s < spot.s0: # ett kort skutt kanske hinns med ändå
		load_ = 0.24; far = v * (0.98 + 0.25 * (1.0 - skill)) + 1.5
	if spot and s > spot.s0 - far and s < spot.s1: return
	if map.lip_within(s, x, far): return
	var drift := clampf(b.velocity.x / maxf(-b.velocity.z, 1.0), -1.0, 1.0) # i luften går det rakt fram
	var d := 2.0
	while d < far:
		if not map.clear(s + d, line(s + d) if s + d < _end else x) or not map.clear(s + d, x + drift * d, null, 0.8): return
		d += 2.0
	if rng.randf() > flash:
		_rest = b.time_in_state + rng.randf_range(0.5, 1.2)
		return
	_dir = 1.0 if rng.randf() < 0.5 else -1.0
	_show = load_


## Laddar före kanten och släpper precis på den. Upp på ett räcke utan ramp räknas avstampet ut ur farten.
func _hop(s: float, x: float, v: float) -> void:
	if spot and spot.hop > 0.0 and s < spot.hop:
		var at := spot.hop + 0.5 - 0.62 * v if not spot.from_edge else spot.hop - 0.07 * v
		_set_jump(s > at - 0.6 * v and s < at)
		return
	if spot and spot.rail and s > spot.s0 - 6.0: # rampen bär upp av sig själv
		_set_jump(false)
		return
	if _lip == INF:
		var l := map.next_lip(s, x)
		if l < INF and l != _lip_done:
			_lip_done = l
			if (spot and absf(spot.lip - l) < 0.5) or rng.randf() < 0.45 + 0.5 * skill: _lip = l
			_dir = 1.0 if rng.randf() < 0.5 else -1.0
	if _lip < INF:
		var go := _lip - 0.06 * v
		_set_jump(s > _lip - 0.62 * v and s < go)
		if jump and s > go - 0.09 * v and skill > 0.55 and info.love.get("spin", 0.5) > 0.45: steer.x = -_dir # vrid upp
		if s > _lip + 1.0: _lip = INF
	else: _set_jump(false)


## Folk framför: väj åt sidan med mest plats, bromsa om det är trångt
func _look_around(s: float, x: float, v: float) -> void:
	var nerve: float = info.get("nerve", 1.0)
	_dodge_go = 0.0; _brake_go = false
	for q in peers:
		var p := q.global_position
		var ds := -p.z - s
		if ds < -2.0 or ds > 24.0: continue
		var gain := v - q.speed() * signf(-q.velocity.z)
		if ds > 5.0 and gain * 1.7 * nerve < ds - 3.0: continue
		var gap := p.x + q.velocity.x * 0.3 - (x + b.velocity.x * 0.3)
		var need := (2.1 if ds > 1.5 else 1.4) * nerve
		if absf(gap) > need: continue
		var way := -signf(gap) if absf(gap) > 0.05 else _dir
		var c := b.field.center(s + ds); var h := b.field.half(s + ds) - 1.8
		if absf(p.x + way * need - c) > h: way = -way
		var go := (p.x + way * need) - line(s + maxf(ds, 3.0))
		if absf(go) > absf(_dodge_go): _dodge_go = clampf(go, -5.0, 5.0)
		if ds < 6.0 and ds > 0.5 and gain > 1.0 and absf(gap) < 1.0: _brake_go = nerve > 0.6
	_wall_go = _around(s, x, v)


## Något hårt rakt fram? Då styr hen ut på närmaste sidan där det är fritt, vad planen än säger. INF = fri väg.
func _around(s: float, x: float, v: float) -> float:
	var own: RivalMap.Spot = spot if spot and s > spot.s0 - 25.0 else null
	var drift := clampf(b.velocity.x / maxf(-b.velocity.z, 1.0), -1.0, 1.0)
	var d := 2.0
	while d < clampf(v * 1.6, 8.0, 48.0):
		if not map.clear(s + d, x + drift * d, own, 0.7) and not map.clear(s + d, lerpf(x, line(s + d) if s + d < _end else x, 0.5), own, 0.7):
			for k in range(1, 9):
				for e: float in [signf(line(s + minf(d, 12.0)) - x + 0.01), 0.0]:
					var way := e if e != 0.0 else -signf(line(s + minf(d, 12.0)) - x + 0.01)
					if map.clear(s + d, x + way * k * 0.9, own, 0.9) and map.clear(s + d * 0.6, x + way * k * 0.5, own, 0.6): return x + way * k * 0.9
			return b.field.center(s + d)
		d += 2.0
	return INF


# ---------------------------------------------------------------- luft

## Väljer trick när hen lämnat marken och ser hur länge luftfärden varar
func _pick(s: float) -> void:
	_trick = {}
	var time := b.land_eta
	if time > 5.0 and spot and spot.straight > 40.0: time = 3.6 # megahopp: längre fram än så ser inte landningshjälpen
	if time > 5.0 or time < 0.5: return
	var rail_next := spot != null and spot.rail != null and s < -spot.rail.points[-1].z - 2.0 and not b.from_rail
	if rail_next: return
	var love: Dictionary = info.love
	var top := 7.4 * b.spin_gain
	var room := maxf(0.0, (time - 0.32) * top) * (0.55 + 0.38 * skill)
	var dir := signf(b.spin_rate) if absf(b.spin_rate) > 0.8 else _dir
	var turns := 0; var flips := 0
	if rng.randf() < love.get("spin", 0.5) or absf(b.spin_rate) > 1.6:
		turns = int(room / PI)
		if turns > 1 and rng.randf() < 0.6 * (1.2 - skill): turns -= rng.randi_range(1, turns - 1)
	if time > 1.3 and not b.from_rail and rng.randf() < love.get("flip", 0.3):
		flips = 2 if time > 2.45 and skill > 0.75 and rng.randf() < 0.3 + 0.6 * skill else 1
		turns = mini(turns, (3 if time > 2.0 and flips == 1 else 2) if skill > 0.7 and time > 1.5 else (1 if time > 1.4 and skill > 0.5 else 0))
	var g: Grab = Grab.NONE
	if time > 0.6 and rng.randf() < love.get("grab", 0.7): g = _any_grab()
	if turns == 0 and flips == 0 and g == Grab.NONE:
		if rng.randf() > flash: return
		if time > 0.6: g = _any_grab()
		else: turns = 1
	var hard := clampf(0.25 * turns + 0.5 * flips, 0.15, 1.5)
	var oops: bool = rng.randf() < bail * hard * 1.6
	_trick = {"name": true, "spin": turns * PI * dir, "flip": flips * TAU * (1.0 if rng.randf() < 0.65 else -1.0), "grab": g,
		"tweak": (1.0 if rng.randf() < 0.5 else -1.0) if rng.randf() < 0.3 + 0.5 * skill else 0.0, "oops": oops, "time": time, "spun": turns == 0, "flipped": flips == 0}


## Sin egen favorit oftast, annars vilken som helst. Samma grab om och om igen ger mindre och mindre poäng.
func _any_grab() -> Grab:
	if rng.randf() <= 0.55 * skill: return (rng.randi() % (GRAB_NAMES.size() if skill > 0.6 else 8)) as Grab
	var i: int = rng.randi() % (info.grabs.size() * 2)
	return info.grabs[i if i < info.grabs.size() else 0] # den första är signaturen, den syns oftast


func _air(fresh: bool, s: float) -> void:
	_set_jump(false)
	if fresh: _pick(s)
	var left := clampf(b.land_eta, 0.0, 3.0)
	var k := (1.0 - exp(-t.spin_drag * left)) / t.spin_drag
	var off := b._nearest(b.air_yaw - RiderBody.dir_yaw(b.velocity), PI) if Vector2(b.velocity.x, b.velocity.z).length() > 1.0 else 0.0 # stod brädan på sned i avstampet?
	var at := b.spin + off
	var end := at + b.spin_rate * k # hit kommer snurren av sig själv
	if _trick.is_empty(): # bara ett skutt: rätt upp sig efter uppvridningen
		_square(roundf(end / PI) * PI, end, left)
		return
	if not _trick.spun:
		var goal: float = _trick.spin
		if end * signf(goal) > absf(goal) - 0.2 and not (_trick.oops and _trick.flipped): _trick.spun = true
		else: steer.x = -signf(goal)
	if not _trick.oops:
		var goal: float = _trick.spin
		while left < 0.5 and absf(goal - at) > PI * 0.5 + 0.1 and absf(goal - at) > (left - 0.04) * 7.4 * b.spin_gain: goal -= signf(goal - at) * PI # hinner inte: nöjer sig med ett halvt varv mindre
		if _trick.spun or goal != _trick.spin: _square(goal, end, left)
	if not _trick.flipped:
		var goal: float = _trick.flip
		if (b.flip + b.flip_rate * k) * signf(goal) > absf(goal) - 0.25 and not _trick.oops: _trick.flipped = true
		elif b.air_time > 0.03: steer.y = signf(goal)
	if _trick.grab != Grab.NONE and b.air_time > 0.14 and (left > 0.27 or _trick.oops and _trick.spin == 0.0):
		grab = _trick.grab
		if left < _trick.time * 0.7 and left > 0.4: tweak = _trick.tweak


## Styr in snurren så att brädan pekar rätt när hen landar
func _square(goal: float, end: float, left: float) -> void:
	var miss := goal - end
	if left > 0.02 and absf(miss) > 0.2: steer.x = -signf(miss) * clampf(absf(miss) * 1.6, 0.35, 1.0)


# ---------------------------------------------------------------- räcken

func _grind(fresh: bool, s: float) -> void:
	var g := b.grind
	if g.rail == null: return
	var left := (g.rail.length - g.dist if g.spd > 0.0 else g.dist) / maxf(absf(g.spd), 1.0)
	if fresh:
		_end = maxf(_end, -g.rail.points[-1].z + 4.0)
		_slide = {"in": rng.randf_range(0.15, 0.4) if left > 1.0 and rng.randf() < 0.25 + 0.6 * skill else -1.0, "dir": 1 if rng.randf() < 0.5 else -1, "on": g.is_slide(),
			"pop": rng.randf() < 0.2 + 0.6 * skill, "end": (1.0 if rng.randf() < 0.5 else -1.0) if left > 1.0 and rng.randf() < (0.5 * skill if info.love.get("butter", 0.3) < 0.99 else 0.9) else 0.0, "swap": rng.randf_range(0.8, 1.3) if skill > 0.7 and left > 2.2 else -1.0}
		_slip_at = rng.randf_range(0.4, 1.2) if rng.randf() < bail * (0.5 if g.rail.kind == GrindRail.Kind.BOX else 1.0) else INF
	steer.x = clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1.0, 1.0)
	if g.time > 0.45 and left > 0.65: steer.y = _slide.end # nose- eller tailslide, eller en press
	if g.time > _slip_at: steer.x = signf(g.balance if g.balance != 0.0 else 1.0)
	if not _slide.on and _slide.in >= 0.0 and g.time > _slide.in and left > 0.7:
		tweak_edge = _slide.dir; _slide.on = true
	elif _slide.on and _slide.swap > 0.0 and g.time > _slide.swap and left > 1.1: # vidare till nästa håll
		tweak_edge = _slide.dir; _slide.on = false; _slide.in = -1.0; _slide.swap = -1.0
	elif _slide.on and left < 0.42:
		tweak_edge = -int(_slide.dir); _slide.on = false; _slide.in = -1.0
	if _slide.pop: _set_jump(left < 0.55 and left > 0.06)
	else: _set_jump(false)
