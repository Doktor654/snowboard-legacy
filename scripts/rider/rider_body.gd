class_name RiderBody
extends CharacterBody3D
## Egen arkadfysik i 120 Hz. Äger rörelse och tillstånd; ritar ingenting.
## Åkarens färdriktning är `heading` (yaw). Brädans nos är heading, plus ett halvt varv i switch.

enum State {GROUND, AIR, GRIND, BAIL}
enum Landing {CLEAN, SLOPPY, BAIL}

signal popped(power: float, from_lip: bool)
signal took_off
signal landed(quality: Landing, impact: float)
signal bailed(cause: String)
signal slammed(hit: Dictionary) ## Kroppen slog i under en bail, se Ragdoll
signal recovered
signal reverted
signal bumped(strength: float)
signal grind_started(rail: GrindRail)
signal grind_ended(rail: GrindRail, fell: bool)
signal butter_started
signal butter_ended(popped: bool)
signal grab_started(grab: RiderInput.Grab)
signal grab_ended(grab: RiderInput.Grab)
signal teleported
signal planted ## Handen i snön på ravinens kant
signal bonked ## Brädan nuddade toppen av något hårt
signal laid_down(toe: bool, time: float) ## En nerlagd sväng är över
signal slashed

const COM := 0.9
const UP := Vector3.UP
const SKID := deg_to_rad(72.0) ## Så mycket står brädan på tvären i full broms
const SKID_MIN := deg_to_rad(15.0)

var field: SnowField
var rails: Array[GrindRail] = []
var inp := RiderInput.new()
var t: RideTuning

var state := State.GROUND
var heading := 0.0
var switch_stance := false
var ground_n := UP
var waiting := true ## Står still tills spelaren gör något
var time_in_state := 0.0
var fall_limit := 30.0 ## Meter utanför pisten innan man återställs

# mark
var steer_s := 0.0
var lean := 0.0 ## Kantvinkel i radianer, positivt = höger
var slip := 0.0 ## Vinkel mellan brädan och farten
var brake := 0.0
var brake_side := 1.0
var tuck := 0.0
var charge := 0.0
var crouch := 0.0
var in_powder := 0.0
var deep := 0.0 ## Som in_powder men bara på en hel bana av djupsnö
var sunk := 0.0 ## Så många meter under ytan brädan ligger. Bara för ögat, fysiken åker på ytan
var prev_sunk := 0.0
var _sunk_v := 0.0
var nose_up := 0.0 ## Nosen lyfter när brädan flyter, radianer
var revert_t := 0.0 ## 1 -> 0 medan brädan svingas runt
var revert_dir := 1.0
var laid := 0.0 ## 0..1, hur långt ner i snön kroppen lagt sig i svängen (RB)
var laid_time := 0.0
var laid_side := 1.0 ## 1 = höger
var slash := 0.0 ## 1 -> 0 efter en slash, för snön
var _slash_ok := true
var _bonk_wait := 0.0
var _press_buf := 9.0
var _release_buf := 9.0
var _release_charge := 0.0
var _coyote := 9.0
var _was_charging := false

# luft
var spin := 0.0 ## Radianer sedan avstamp, positivt = moturs sett uppifrån
var flip := 0.0 ## Positivt = bakåt
var spin_rate := 0.0
var flip_rate := 0.0
var air_up := UP
var air_right := Vector3.RIGHT
var air_yaw := 0.0
var air_time := 0.0
var land_eta := 9.0
var land_n := UP
var from_rail := false
var left_at := Vector3.ZERO ## Här lämnade man marken
const PLANT_IN := 0.34; const PLANT_HOLD := 0.42; const PLANT_OUT := 0.30
var plant := 0.0 ## Tid i en handplant, 0 = ingen
var plant_at := Vector3.ZERO ## Här står handen
var _plant_gully: SnowField.Gully
var _plant_side := 1.0
var _plant_v := Vector3.ZERO
var _plant_from := Vector3.ZERO
var _plant_rest := 0.0
var _plant_q := Quaternion.IDENTITY
var in_pipe := false ## På väg upp ur ravinen och ner på väggen igen
var _turn := 0.0 ## Så mycket av ravinens vridning som är kvar
var _turn_rate := 0.0
var hold := 0.0 ## Så mycket av hållningen från avstampet som är kvar, 1 -> 0 under flykten
var prev_flip := 0.0
var _off0 := 0.0 ## Så vriden stod brädan mot färden i avstampet
var _lean0 := 0.0 ## Kantvinkeln i avstampet
var _kept := false ## Vinkeln från avstampet hålls tills spelaren vrider själv
var _undo := false ## Spelaren vrider emot i luften (shifty): då vill man hem till rakt igen
var _flip_armed := false
var _air_tick := 0
var _air_peak := 0.0

# grind
var grind := GrindState.new()

# grab
var grab: RiderInput.Grab = RiderInput.Grab.NONE
var grab_time := 0.0
var tweak := 0.0

# butter: ena änden trycks ner, andra lyfter
var butter := false
var butter_nose := true ## RT = änden i färdriktningen när pressen började
var press_end := 1.0 ## Änden som är nere: 1 = brädans nos, -1 = svansen
var flex := 0.0 ## Hur böjd brädan är, 0..1. Lite under noll när den fjädrar tillbaka
var swing := 0.0 ## Brädans vridning kring änden, utöver färdriktningen
var swing_v := 0.0
var butter_angle := 0.0 ## All vridning i den här buttern
var butter_turns := 0 ## Halva varv, räknas när buttern slutar
var butter_left := 0.0 ## Resten av vridningen, följer med ut i luften
var butter_hold := false ## Började stillastående: glider inte iväg förrän man släpper
var focus := Vector3.ZERO ## Från åkarens mitt till änden som bär, för kameran och spåret
var prev_focus := Vector3.ZERO
var prev_flex := 0.0
var _flex_v := 0.0
var _lever := 0.0 ## Meter från mitten till änden som bär, med press_ends tecken
var _lever_v := 0.0
var _goal := 0.0
var _press_dir := 1.0
var _trig_used := false ## Avtryckaren har just tweakat en grab eller vridit brädan på ett rail
var _trig_time := 0.0

# bail
var bail_left := 0.0
var ragdoll: Ragdoll ## Styr var åkaren är under en bail
var bail_from := Vector3.ZERO ## Farten före smällen: den följer med ut i ragdollen
var bail_spin := Vector2.ZERO ## spin och flip i rad/s
var bail_ground := true
var _bail_off := Vector3.ZERO
var _hit_v := Vector3.INF
var hit_wall := Plane() ## Ytan man slog i, tom när kraschen inte var mot ett hinder
var recover := 0.0 ## 1 -> 0 medan man reser sig

# interpolation
var prev_pos := Vector3.ZERO
var prev_q := Quaternion.IDENTITY
var prev_recover := 0.0
var yaw_rate := 0.0 ## Brädans verkliga vridning på snön, rad/s
var wind := 0.0 ## Uppvridning före hopp, -1..1 med spakens tecken
var spin_gain := 1.0 ## Fartens tillskott till spinnet, låses vid avstampet
var spin_cap := 7.4
var _last_yaw := 0.0
var _lean_v := 0.0
var _up_left := 0.0 ## tid kvar efter en bail då åkaren vänds nedför
var _brake_v := 0.0
var _skid := 0.0 ## 1 -> 0 efter en vriden landning
var _ease := 0.0 ## Tid kvar av mjuk fartändring efter landning
var _ease_rate := 0.0
var _ease_push := 0.0
var cur_q := Quaternion.IDENTITY


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


func setup(f: SnowField, r: Array[GrindRail], tuning: RideTuning) -> void:
	field = f; rails = r; t = tuning; inp.t = tuning
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32; cap.height = 1.4
	cs.shape = cap
	cs.position = Vector3(0, 1.0, 0)
	add_child(cs)


func place(pos: Vector3, yaw: float, sw := false) -> void:
	global_position = Vector3(pos.x, field.height(pos.x, pos.z), pos.z)
	heading = yaw
	switch_stance = sw
	velocity = Vector3.ZERO
	ground_n = field.normal(pos.x, pos.z)
	waiting = true
	steer_s = 0; lean = 0; slip = 0; brake = 0; tuck = 0; charge = 0; crouch = 0
	spin = 0; flip = 0; spin_rate = 0; flip_rate = 0; revert_t = 0; recover = 0; from_rail = false
	_press_buf = 9.0; _release_buf = 9.0; _coyote = 9.0; _was_charging = inp.jump
	_end_grab()
	grind.rail = null
	_go(State.GROUND)
	cur_q = _ground_q()
	prev_q = cur_q; prev_pos = global_position; prev_recover = recover
	yaw_rate = 0.0; wind = 0.0; _lean_v = 0.0; _brake_v = 0.0; _ease = 0.0; _up_left = 0.0; _skid = 0.0
	deep = in_powder_at(global_position); sunk = t.deep_sink * deep; prev_sunk = sunk; _sunk_v = 0.0; nose_up = 0.0
	plant = 0.0; _turn = 0.0; in_pipe = false
	laid = 0.0; laid_time = 0.0; slash = 0.0; _slash_ok = true; _bonk_wait = 0.0
	_drop_butter()
	flex = 0.0; prev_flex = 0.0; _flex_v = 0.0; _goal = 0.0; focus = Vector3.ZERO; prev_focus = Vector3.ZERO
	cur_q = _ground_q(); prev_q = cur_q
	_last_yaw = _board_yaw()
	teleported.emit()


func in_powder_at(p: Vector3) -> float:
	if field.deep <= 0.0: return 0.0
	for o in field.shapes:
		if o is SnowField.Cave and -p.z > o.s0 and -p.z < o.s1 and (o as SnowField.Cave).on_roof(-p.z, p.x - field.center(-p.z), p.y, field.height(p.x, p.z)): return 0.0 # taket är packat, inget att sjunka i
	return field.powder(p.x, p.z)


func _go(s: State) -> void:
	state = s
	time_in_state = 0.0


func _physics_process(dt: float) -> void:
	if field == null:
		return
	step(dt)


func step(dt: float) -> void:
	prev_pos = global_position
	prev_q = cur_q
	prev_recover = recover
	prev_flex = flex
	prev_focus = focus
	prev_sunk = sunk
	inp.poll(dt)
	_trigger_step(dt)
	time_in_state += dt
	_press_buf += dt; _release_buf += dt; _coyote += dt
	if recover > 0.0 and state == State.GROUND and velocity.length() > 0.1: # skjut ifrån mjukt, eller bromsa ner efter smällen
		var sp := velocity.length()
		velocity *= move_toward(sp, clampf(sp, 4.5, 9.0), 8.0 * dt) / sp
	recover = move_toward(recover, 0.0, dt / 0.7)
	if inp.jump_pressed:
		_press_buf = 0.0
	match state:
		State.GROUND: _ground(dt)
		State.AIR: _air(dt)
		State.GRIND: _grind(dt)
		State.BAIL: _bail(dt)
	_flex_step(dt)
	_lay_step(dt)
	_sink_step(dt)
	if state == State.GROUND:
		var by := _board_yaw()
		if time_in_state > 0.0:
			yaw_rate = lerpf(yaw_rate, angle_difference(_last_yaw, by) / dt, 1.0 - exp(-110.0 * dt))
		else:
			yaw_rate = 0.0
		_last_yaw = by


# ---------------------------------------------------------------- hjälpare

static func yaw_dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


static func dir_yaw(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


func nose_yaw() -> float:
	return heading + (PI if switch_stance else 0.0)


## Höger fot fram? De andra åkarna har sin egen, se rival.gd
func is_goofy() -> bool:
	return Game.data.goofy


## Vänster fot främst just nu
func lead_left() -> bool:
	return switch_stance == is_goofy()


func speed() -> float:
	return velocity.length()


## Yta under en punkt: strålar mot kollisionen, med höjden förfinad ur fältet när det är snö.
func _probe(p: Vector3) -> Array:
	var q := PhysicsRayQueryParameters3D.create(p + UP * 0.8, p - UP * 1.2, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.collider as Node).is_in_group("snow"):
		return [field.height(p.x, p.z), field.normal(p.x, p.z)]
	return [hit.position.y, hit.normal]


func _tilt(n: Vector3) -> Quaternion:
	return Quaternion(UP, n) if n.distance_squared_to(UP) > 1e-8 else Quaternion.IDENTITY


## Dit nosen faktiskt pekar, med sladd och pågående revert
func _board_yaw() -> float:
	return nose_yaw() + brake * brake_side * SKID + smoothstep(0.0, 1.0, revert_t) * PI * revert_dir + swing


func _ground_q() -> Quaternion:
	return _raise() * _tilt(ground_n) * Quaternion(UP, _board_yaw())


## Nosen upp i färdriktningen, bara i djupsnö
func _raise() -> Quaternion:
	return Quaternion(yaw_dir(heading).cross(UP), nose_up) if nose_up > 0.0001 else Quaternion.IDENTITY


## Hur djupt brädan ligger: låg fart och hårda svängar sjunker, fart flyter. Fjädrar lite, så att man studsar upp mellan svängarna.
func _sink_step(dt: float) -> void:
	if field.deep == 0.0: return
	var on := state == State.GROUND
	var fly := smoothstep(4.0, 19.0, speed())
	var want := lerpf(lerpf(t.deep_sink, t.deep_float, fly) + t.deep_carve * minf(absf(lean) / 0.8, 1.0) + 0.10 * brake, t.deep_lay, laid) * deep if on else 0.0
	if state == State.BAIL: want = 0.12 * deep
	_sunk_v += (130.0 * (want - sunk) - 13.0 * _sunk_v) * dt if on else (420.0 * (want - sunk) - 40.0 * _sunk_v) * dt
	sunk = clampf(sunk + _sunk_v * dt, 0.0, SnowTracks.DEEPEST)
	if (sunk == 0.0 and _sunk_v < 0.0) or (sunk == SnowTracks.DEEPEST and _sunk_v > 0.0): _sunk_v = 0.0
	nose_up = lerpf(nose_up, deg_to_rad(t.deep_nose_deg) * deep * smoothstep(3.0, 14.0, speed()) * (1.0 - brake) if on and not butter else 0.0, 1.0 - exp(-7.0 * dt))


# ---------------------------------------------------------------- mark

func _ground(dt: float) -> void:
	if (waiting or butter_hold) and (butter or _press_want() != 0.0): # press på stället
		_butter_still(dt)
		return
	if waiting:
		if inp.steer.length() > 0.3 or inp.jump_pressed:
			waiting = false
		else:
			cur_q = _ground_q()
			return
	var n := ground_n
	var spd := velocity.length()
	_charge_step(dt)

	# kantvinkel och svängning
	var x := signf(inp.steer.x) * pow(absf(inp.steer.x), t.steer_curve)
	if state != State.GROUND:
		return
	_butter_step(dt)
	var press := clampf(flex * 2.0, 0.0, 1.0) if butter else 0.0
	x *= lerpf(1.0, t.butter_steer * (1.0 - _swing_want()), press)
	steer_s = lerpf(steer_s, x, 1.0 - exp(-t.steer_response * lerpf(1.0, t.deep_steer, deep) * dt))
	var want_tuck := clampf((-inp.steer.y - 0.35) / 0.5, 0.0, 1.0) * (1.0 - absf(x) * 0.5) * (1.0 - press)
	var want_brake := clampf((inp.steer.y - 0.35) / 0.5, 0.0, 1.0) if spd > 0.8 else 0.0
	want_brake *= 1.0 - press
	tuck = lerpf(tuck, want_tuck, 1.0 - exp(-7.0 * dt))
	if brake < 0.05 and absf(steer_s) > 0.1:
		brake_side = -signf(steer_s)
	if want_brake > brake: _skid = 0.0
	_skid = move_toward(_skid, 0.0, dt / 0.6)
	var bw := lerpf(14.0, t.skid_out, minf(_skid * 1.5, 1.0)) # efter en vriden landning glider brädan rätt, den slår inte tillbaka
	_brake_v += (bw * bw * (want_brake - brake) - 2.0 * bw * _brake_v) * dt
	brake = clampf(brake + _brake_v * dt, 0.0, 1.0)
	if not inp.enabled: # i mål: glid ut och stanna med en slängig sladd
		brake = lerpf(brake, 0.85 if spd > 0.8 else 0.0, 1.0 - exp(-4.0 * dt))
	var hs := clampf(spd / t.turn_high_speed, 0.0, 1.0)
	var rate := lerpf(t.turn_low, t.turn_high, sqrt(hs)) * steer_s
	rate *= lerpf(1.0, t.deep_turn, deep) * lerpf(1.0, t.lay_steer, laid) * lerpf(1.0, t.charge_steer, charge) * (1.0 - 0.35 * tuck) * smoothstep(-0.5, 2.5, spd)
	heading -= rate * dt
	_up_left = maxf(0.0, _up_left - dt)
	if (spd < 3.5 or _up_left > 0.0) and absf(x) < 0.2 and not butter and not inp.jump: # nästan stilla eller nyss uppe: vänd lugnt nedför
		var fall := Vector3(n.x, 0, n.z)
		var ad := angle_difference(heading, dir_yaw(fall))
		if fall.length() > 0.02 and absf(ad) > 0.6:
			heading += ad * (1.0 - exp(-1.6 * dt))
	elif spd < 1.5 and x * steer_s > 0.0 and inp.steer.y < 0.35 and not butter and not inp.jump: # står nästan still på tvären och styr nedför: kliv runt, annars tar det flera sekunder
		var fall := Vector3(n.x, 0, n.z)
		var ad := angle_difference(heading, dir_yaw(fall))
		if fall.length() > 0.02 and absf(ad) > 0.6 and (ad * x < 0.0 or absf(ad) > PI * 0.5): # dit spaken pekar, även långa vägen runt
			heading -= absf(ad) * (1.0 - exp(-1.6 * dt)) * x * (1.0 - smoothstep(0.5, 1.5, spd))
	heading = wrapf(heading, -PI, PI)
	revert_t = move_toward(revert_t, 0.0, dt / t.revert_time)
	if inp.revert_pressed and revert_t <= 0.0 and not butter:
		switch_stance = not switch_stance
		revert_t = 1.0
		revert_dir = signf(steer_s) if absf(steer_s) > 0.1 else 1.0
		reverted.emit()

	# kantgrepp: farten vrids mot brädan, överskottet blir sladd
	var fwd := yaw_dir(heading)
	fwd = (fwd - n * fwd.dot(n)).normalized()
	if spd > 0.05:
		slip = velocity.signed_angle_to(fwd, n)
		var hard := steer_s * steer_s * smoothstep(9.0, t.turn_high_speed, spd)
		var g := lerpf(t.grip, t.grip_hard, hard) * lerpf(1.0, t.deep_grip if field.deep > 0.0 else 0.55, in_powder)
		velocity = velocity.rotated(n, slip * (1.0 - exp(-g * dt)))
		slip *= exp(-g * dt)
	else:
		slip = 0.0
		velocity = fwd * spd
	var target_lean := atan(spd * rate / 9.8) if spd > 0.5 else 0.0
	# fjäder utan översläng: kanten rullar över mjukt i stället för att rycka igång
	_lean_v += (256.0 * (clampf(target_lean, -1.0, 1.0) * deg_to_rad(t.lean_max_deg) / 0.8 * lerpf(1.0, t.deep_lean, deep) - lean) - 32.0 * _lean_v) * dt
	lean += _lean_v * dt

	# krafter längs brädan. Kanten håller emot i sidled.
	var pull := Vector3(0, -9.8 * t.slope_pull, 0)
	pull -= n * pull.dot(n)
	var a := pull.dot(fwd) * (1.0 - 0.75 * brake)
	in_powder = in_powder_at(global_position) if field.deep > 0.0 else field.powder(global_position.x, global_position.z)
	deep = in_powder if field.deep > 0.0 else 0.0
	var d := lerpf(t.drag, t.drag_tuck, maxf(tuck, charge * 0.7)) + (t.deep_drag if field.deep > 0.0 else t.powder_drag) * in_powder
	var ss := sin(slip)
	var loss := t.friction + d * spd * spd + t.scrub * ss * ss * spd * 2.0 + t.brake_decel * brake * bw / 14.0 + t.butter_drag * press * (1.0 + absf(sin(swing)))
	# skjuter ifrån tills farten är uppe: nedför av sig själv, spaken framåt ger mer och hjälper även på plan mark
	var go := 1.0 if inp.steer.y < -0.3 else 0.6 * smoothstep(1.0, 2.2, pull.dot(fwd))
	if inp.enabled and want_brake < 0.05 and press < 0.1:
		a += t.push_accel * go * (1.0 - smoothstep(t.push_to * 0.4, t.push_to, spd))
	var ns := spd + a * dt
	if _ease > 0.0: # landningens fartändring sprids ut
		_ease -= dt
		ns += (_ease_push - _ease_rate * ns) * dt
	ns = maxf(0.0, ns - loss * dt) if ns > 0.0 else 0.0
	velocity = (velocity / spd if spd > 0.05 else fwd) * ns
	_ground_move(dt)


func _ground_move(dt: float) -> void:
	var from := global_position
	var v0 := velocity
	_move(dt)
	if state != State.GROUND:
		return
	var p := global_position
	var mid := _probe(p)
	var y: float = mid[0]
	if y - p.y > 0.45: # brant vägg: glid av i stället för att klättra
		var wn := (mid[1] as Vector3)
		global_position = from
		wn.y = 0
		velocity = velocity.slide(wn.normalized()) * 0.8 if wn.length() > 0.01 else velocity * 0.5
		if velocity.length() > 0.2:
			heading = dir_yaw(velocity)
		cur_q = _ground_q()
		return
	var ramp := field.rail_ramp(p) if velocity.z < 0.0 and absf(velocity.x) < -0.25 * velocity.z else null
	var n2: Vector3 = mid[1]
	if ramp and -p.z > ramp.lip - 0.25: n2 = _probe(Vector3(p.x, p.y, 0.25 - ramp.lip))[1] # glappet före räcket får inte luta farten neråt
	var fwd := yaw_dir(heading)
	var gap := p.y - y
	var leaving := velocity.dot(n2) # fart bort från den nya ytan
	var off_ramp := field.rail_ramp(from) if ramp == null else null
	if off_ramp and -p.z >= off_ramp.lip and absf(velocity.x) < -0.25 * velocity.z: # förbi rampens slut: vidare ut på räcket utan att trilla ner i glappet
		_take_off(v0)
		return
	if (gap > 0.22 or (leaving > 0.0 and leaving / dt > t.stick_accel and velocity.length() > 5.0)) and ramp == null:
		_take_off(v0)
		return
	global_position.y = y
	if ramp and absf(steer_s) < 0.6: # samma lilla hjälp i sidled som i luften, så att man hamnar mitt på räcket
		global_position.x = move_toward(p.x, ramp.x, minf(absf(velocity.z) * 0.14, 3.5) * dt)
	# nos och svans jämnar ut lutningen så att korta gupp inte märks
	var nose: Vector3 = _probe(p + fwd * 0.6)[1]
	var tail: Vector3 = _probe(p - fwd * 0.6)[1]
	ground_n = (n2 * 2.0 + nose + tail).normalized()
	var sp := velocity.length()
	if sp > 0.01:
		var pv := velocity - n2 * velocity.dot(n2)
		if pv.length() > 0.001:
			velocity = pv.normalized() * sp
	_coyote = 0.0
	cur_q = _ground_q()


## Flytt med hinder. Hård träff rakt in = bail, annars glider man av.
func _move(dt: float) -> void:
	var motion := velocity * dt
	var col := move_and_collide(motion, true)
	if col == null:
		global_position += motion
		return
	var n := col.get_normal()
	n.y = 0.0
	if n.length() < 0.05:
		global_position += motion
		return
	n = n.normalized()
	var hit := -velocity.dot(n)
	if state != State.BAIL and hit > t.hard_hit:
		_hit_v = velocity
		velocity = velocity.bounce(n) * 0.35
		hit_wall = Plane(n, col.get_position())
		do_bail("Hit something solid")
		return
	global_position += col.get_travel() + n * 0.03
	if hit > 0.0:
		# glid runt hindret i stället för att stanna mot det
		var along := n.cross(UP)
		var vt := velocity.dot(along)
		if absf(vt) < 2.5:
			var away := (global_position - (col.get_collider_shape() as Node3D).global_position).dot(along)
			vt = 2.5 * signf(away if absf(away) > 0.05 else 1.0)
		velocity = along * vt + n * 0.6 + UP * velocity.y
		bumped.emit(hit / t.hard_hit)
		if state == State.GROUND:
			heading = dir_yaw(velocity)
	global_position += velocity * dt


func _charge_step(dt: float) -> void:
	if inp.jump:
		if not _was_charging:
			_was_charging = true
			_flip_armed = false
		charge = move_toward(charge, 1.0, dt / t.charge_time)
	elif _was_charging:
		_was_charging = false
		_release_buf = 0.0
		_release_charge = charge
	if not inp.jump:
		charge = move_toward(charge, 0.0, dt * 6.0)
	crouch = lerpf(crouch, charge, 1.0 - exp(-14.0 * dt))
	wind = move_toward(wind, inp.steer.x, dt / t.windup_time) if inp.jump and absf(inp.steer.x) > 0.05 else move_toward(wind, 0.0, dt / 0.08)
	if absf(inp.steer.y) < 0.35:
		_flip_armed = true
	if _release_buf <= t.input_buffer and state == State.GROUND:
		_pop()


func _pop() -> void:
	waiting = false
	var spring := t.butter_pop * clampf(flex, 0.0, 1.0) if butter else 0.0
	if butter:
		_end_butter(true)
	var lip := _coyote > 0.0 or field.lip_ahead(global_position, velocity.normalized(), speed() * t.lip_window)
	var p := lerpf(t.pop_min, t.pop_max, _release_charge) * (t.lip_pop if lip else 1.0) + spring
	_release_buf = 9.0
	var n := ground_n if state == State.GROUND else UP
	velocity += (n * 0.35 + UP * 0.65).normalized() * p
	var was_air := state == State.AIR
	if not was_air:
		_take_off(velocity)
	# uppvridningen släpps lös och farten hjälper till
	spin_cap = t.spin_max * spin_gain * (1.0 + 0.2 * absf(wind))
	spin_rate = clampf(spin_rate - (inp.steer.x * t.prewind + wind * t.windup_power) * spin_gain, -maxf(spin_cap, absf(spin_rate)), maxf(spin_cap, absf(spin_rate)))
	wind = 0.0
	if _flip_armed:
		flip_rate += inp.steer.y * t.prewind * 0.6 * _flip_amount()
	popped.emit(p, lip)


# ---------------------------------------------------------------- luft

## Ut över kanten på ravinen: som i en halfpipe bärs man rakt upp och kommer ner på väggen igen
func _pipe(v: Vector3) -> Vector3:
	_turn = 0.0; _turn_rate = 0.0; in_pipe = false
	if field.deep <= 0.0 or t.pipe_help <= 0.0 or v.z > -2.0: return v
	var p := global_position; var s := -p.z
	for g: SnowField.Shape in field.shapes:
		if not (g is SnowField.Gully) or s < g.s0 + g.ease * 0.5 or s > g.s1 - g.ease: continue
		var u: float = p.x - field.center(s) - g.mid(s); var side := signf(u)
		var drift: float = (field.center(s + 1.0) + g.mid(s + 1.0) - field.center(s) - g.mid(s)) * -v.z
		var out := (v.x - drift) * side
		if absf(u) < g.w - 3.0 or absf(u) > g.w + 1.6 or out < 1.0 or v.y < t.pipe_min: continue
		var w := v
		w.y += out * t.pipe_up * t.pipe_help
		var hit := _wall(g, side, p, w)
		var time := hit.y
		if s - w.z * time > g.s1 - g.ease * 0.4: continue # för nära slutet
		w.x = lerpf(v.x, hit.x, t.pipe_help)
		if inp.style and t.pipe_help > 0.0: # RB upp över kanten: handen i snön
			_plant_gully = g; _plant_side = side; _plant_v = v; _plant_from = p; plant = 0.001
			_plant_rest = clampf(-v.z * PLANT_IN * 0.5, 0.5, 3.0)
			var q := s + _plant_rest; var x: float = field.center(q) + g.mid(q) + side * (g.w + 0.35)
			plant_at = Vector3(x, field.height(x, -q), -q)
			time = PLANT_IN + PLANT_HOLD + PLANT_OUT + 0.9
			_plant_q = cur_q
			grab = RiderInput.Grab.METHOD; grab_time = 0.0; tweak = 0.0
			planted.emit()
		_turn = angle_difference(dir_yaw(v), dir_yaw(Vector3(w.x - side * 2.0, 0, w.z))) # brädan vänder ner mot väggen av sig själv
		_turn_rate = _turn / maxf(time * 0.85, 0.2)
		in_pipe = true
		return w
	return v


## Farten i sidled som landar på väggen igen, och tiden dit
func _wall(g: SnowField.Gully, side: float, p: Vector3, v: Vector3) -> Vector2:
	var time := maxf(2.0 * v.y / t.air_gravity, 0.3); var x := p.x
	for i in 5:
		var q := -p.z - v.z * time
		x = field.center(q) + g.mid(q) + side * (g.w - 1.7)
		time = (v.y + sqrt(maxf(0.0, v.y * v.y + 2.0 * t.air_gravity * (p.y - field.height(x, -q))))) / t.air_gravity
	return Vector2((x - p.x) / maxf(time, 0.2), time)


## Handplant: handen sätts på kanten, brädan svänger upp över huvudet, och så ner på väggen igen
func _plant_step(dt: float) -> void:
	hold = 0.0; lean = 0.0; prev_flip = flip
	plant += dt; air_time += dt; grab_time += dt; land_eta = 2.0
	spin_rate = 0.0; flip_rate = 0.0
	var d := clampf(_turn_rate * dt, -absf(_turn), absf(_turn)); air_yaw += d; _turn -= d
	var over := plant_at + Vector3(-_plant_side * 0.55, t.plant_height, 0.0)
	var a := clampf(plant / PLANT_IN, 0.0, 1.0); var b := clampf((plant - PLANT_IN - PLANT_HOLD) / PLANT_OUT, 0.0, 1.0)
	var old := global_position; var p := over
	p.z = lerpf(_plant_from.z, over.z, 1.0 - (1.0 - a) * (1.0 - a))
	p.x = lerpf(_plant_from.x, over.x, smoothstep(0.0, 1.0, a)); p.y = lerpf(_plant_from.y, over.y, sin(a * PI * 0.5))
	var away := maxf(-_plant_v.z * 0.85, 7.0)
	p.z -= away * PLANT_OUT * 0.5 * b * b
	p.y = maxf(p.y, field.height(p.x, p.z) + 0.1)
	global_position = p; velocity = (p - old) / dt
	var ang := lerpf(1.0, deg_to_rad(t.plant_deg), smoothstep(0.0, 1.0, a)) - (deg_to_rad(t.plant_deg) - 0.75) * smoothstep(0.0, 1.0, b)
	air_up = UP.rotated(Vector3.BACK, _plant_side * ang)
	cur_q = _plant_q.slerp(Quaternion(Vector3.BACK, _plant_side * ang) * Quaternion(UP, air_yaw), smoothstep(0.0, 0.8, a))
	if b >= 1.0:
		plant = 0.0; _end_grab()
		var v := Vector3(0, 0.6, -away)
		v.x = _wall(_plant_gully, _plant_side, p, v).x
		velocity = v
		_predict()


func _take_off(v: Vector3) -> void:
	v = _pipe(v)
	velocity = v
	# vinkel och rotation följer med precis som de var på snön
	spin = 0.0; flip = 0.0; flip_rate = 0.0
	spin_gain = 1.0 + t.speed_spin * smoothstep(4.0, 22.0, v.length())
	spin_cap = t.spin_max * spin_gain
	spin_rate = clampf(yaw_rate * t.carry_spin, -14.0, 14.0)
	air_up = _raise() * ground_n
	air_yaw = _board_yaw()
	var hd := Vector3(v.x, 0, v.z)
	if in_pipe: spin_rate *= 0.25 # svängen uppför väggen är inget uppvridet snurr
	var travel := hd.normalized() if hd.length() > 0.5 else yaw_dir(heading)
	air_right = travel.cross(UP).normalized()
	left_at = global_position
	air_time = 0.0
	land_eta = 9.0
	_air_peak = 0.0
	_off0 = brake * brake_side * SKID
	_air_tick = 0 # annars beror landningshjälpens takt på alla hopp tidigare i åket
	brake = 0.0; revert_t = 0.0; slip = 0.0; swing = 0.0
	from_rail = false; _kept = false; _undo = false
	hold = 1.0; _lean0 = lean; prev_flip = 0.0; _skid = 0.0
	_go(State.AIR)
	_predict()
	took_off.emit()


func _flip_amount() -> float:
	return pow(clampf((absf(inp.steer.y) - t.flip_deadzone) / (1.0 - t.flip_deadzone), 0.0, 1.0), 0.6)


func _air(dt: float) -> void:
	if plant > 0.0:
		_plant_step(dt)
		return
	air_time += dt
	# coyote time: släpper man A strax efter kanten poppar man ändå
	if inp.jump_released and _was_charging:
		_was_charging = false
		_release_buf = 0.0; _release_charge = charge
		if air_time <= t.coyote_time and not from_rail:
			_pop()
	elif inp.jump_pressed:
		_was_charging = true
		charge = 0.0
	if inp.jump and _was_charging:
		charge = move_toward(charge, 1.0, dt / t.charge_time)
	else:
		charge = move_toward(charge, 0.0, dt * 4.0)
	crouch = lerpf(crouch, 0.0, 1.0 - exp(-6.0 * dt))
	steer_s = lerpf(steer_s, 0.0, 1.0 - exp(-6.0 * dt))
	# lutningen från snön följer med ut och släpper mjukt över hela flykten, klar till landningen
	hold = minf(hold, 1.0 - smoothstep(t.loosen_from, 1.0, air_time / clampf(air_time + land_eta, 0.35, t.loosen_time)))
	lean = _lean0 * hold
	_lean_v = 0.0; _brake_v = 0.0
	tuck = lerpf(tuck, 0.0, 1.0 - exp(-6.0 * dt))

	velocity.y -= t.air_gravity * dt
	_rotate_air(dt)
	if butter and (air_time > 0.3 or _press_want() == 0.0): # små gupp bryter inte pressen, men en kant gör det
		_end_butter(true)
	_orbit(spin_rate * dt)
	_grab_step(dt)
	_rail_magnet(dt)
	_bonk(dt)
	_move(dt)
	if state != State.AIR:
		return
	if _try_snap():
		return
	_air_tick += 1
	if _air_tick % 4 == 0:
		_predict()
	land_eta -= dt
	air_up = air_up.slerp(land_n if land_eta < 1.2 else UP, 1.0 - exp(-2.2 * dt)).normalized()
	cur_q = _air_q()
	var g := _probe(global_position)
	if global_position.y <= g[0] and velocity.dot(g[1]) < 0.5:
		_land(g[0], g[1])


func _air_q() -> Quaternion:
	return Quaternion(air_right, flip) * _tilt(air_up) * Quaternion(UP, air_yaw + spin)


func _rotate_air(dt: float) -> void:
	if absf(inp.steer.y) < 0.35:
		_flip_armed = true
	var fi := signf(inp.steer.y) * _flip_amount() if _flip_armed else 0.0
	spin_rate = _rot_step(spin_rate, -inp.steer.x * spin_cap, absf(inp.steer.x), t.spin_accel * spin_gain, dt)
	flip_rate = _rot_step(flip_rate, fi * t.flip_max, absf(fi), t.flip_accel, dt)
	# landningshjälp: hitta närmaste rena vinkel om spelaren inte själv vrider
	var free := 1.0 - clampf(absf(inp.steer.x) * 1.3, 0.0, 1.0)
	var free_f := 1.0 - clampf(absf(fi) * 1.3, 0.0, 1.0)
	var win := deg_to_rad(t.assist_window_deg)
	var travel_yaw := dir_yaw(velocity) if Vector2(velocity.x, velocity.z).length() > 0.5 else heading
	var across := _across()
	if _turn != 0.0: # ravinen vrider brädan med sig, räknas inte som snurr
		var d := clampf(_turn_rate * dt, -absf(_turn), absf(_turn)); air_yaw += d; _turn -= d
	var se := _nearest(air_yaw + _turn + spin - travel_yaw - (PI * 0.5 if across else 0.0), PI)
	var fe := _nearest(flip, TAU)
	var time := t.assist_time * (2.0 if from_rail else 1.0)
	var near := 1.0 - smoothstep(time * 0.6, time, land_eta)
	if from_rail:
		win = PI * 0.5 + 0.1
	if free_f > 0.5:
		flip_rate = _aim(flip, flip_rate, 0.0, TAU, t.flip_max, t.flip_help, dt)
	if absf(inp.steer.x) > 0.3 and inp.steer.x * spin_rate > 0.0 and absf(spin_rate) > 0.3: _undo = true
	_kept = free > 0.5 and not across and (not (in_pipe or _undo) or absf(se) >= SKID_MIN) and (_kept or _keeps_angle(se))
	var keep := _kept
	if free > 0.5 and not from_rail and not keep:
		spin_rate = _aim(spin, spin_rate, se - spin, PI, spin_cap, t.spin_help, dt)
	elif keep and not in_pipe: # löper den längre än en sladd klarar bromsas den mjukt, men aldrig bakåt
		var most := maxf(deg_to_rad(t.keep_angle_deg) - absf(spin), 0.0) * t.spin_drag / (1.0 - exp(-t.spin_drag * clampf(land_eta, 0.1, 3.0)))
		if absf(spin_rate) > most and signf(spin_rate) == signf(spin): spin_rate = lerpf(spin_rate, most * signf(spin_rate), 1.0 - exp(-6.0 * dt))
	var calm_f := 1.0 if absf(flip_rate) < 0.6 and absf(fe) < 0.5 else 0.0
	if not keep:
		_assist_axis(true, se, win, near * free, dt)
	_assist_axis(false, fe, win, maxf(near, calm_f * 0.4) * free_f, dt)
	spin += spin_rate * dt
	prev_flip = flip
	flip += flip_rate * dt


## RT eller LT hålls på väg mot ett räcke: hjälpen siktar på att landa på tvären, så att man kan snurra 270 in
func _across() -> bool:
	if from_rail or absf(inp.tweak) < 0.5 or grab != RiderInput.Grab.NONE or land_eta > 3.0: return false
	var p := global_position + velocity * minf(land_eta, 0.6)
	for r in rails:
		var q := r.at(r.closest(p))
		if Vector2(p.x - q.x, p.z - q.z).length() < 1.2 and p.y > q.y - 2.0: return true
	return false


## Vriden bräda i avstampet utan egentlig spin: den ska hålla sin vinkel hela vägen, inte rätas upp, hur lite den än är vriden.
## off = vinkel mot närmaste rena landning.
func _keeps_angle(off: float) -> bool:
	if from_rail or absf(off) < deg_to_rad(1.0) and absf(spin_rate) < 0.1:
		return false
	var left := clampf(land_eta, 0.0, 3.0)
	var total := spin + spin_rate * (1.0 - exp(-t.spin_drag * left)) / t.spin_drag
	return maxf(absf(total), absf(spin)) < deg_to_rad(t.coast_deg)


func _rot_step(r: float, target: float, amount: float, accel: float, dt: float) -> float:
	if amount < 0.05:
		return r * exp(-t.spin_drag * dt)
	var a := accel * (t.spin_brake if signf(target) != signf(r) else 1.0)
	if absf(target) < absf(r) and signf(target) == signf(r):
		return r * exp(-t.spin_drag * dt) # halvt spakutslag bromsar inte en snabb rotation
	return move_toward(r, target, a * dt)


## Släppt rotation: sikta på närmaste hela steg som går att nå innan landning.
func _aim(angle: float, rate: float, offset: float, unit: float, max_rate: float, help: float, dt: float) -> float:
	if absf(rate) < 0.6 or land_eta > 8.0 or land_eta < 0.12:
		return rate
	var k := t.spin_drag
	var a := angle + offset
	var goal := roundf((a + rate * (1.0 - exp(-k * land_eta)) / k) / unit) * unit
	var need := (goal - a) / (land_eta * 0.92)
	if signf(need) == signf(rate) and absf(need) < max_rate * 1.25:
		return lerpf(rate, need, 1.0 - exp(-9.0 * help * dt))
	return rate


func _assist_axis(is_spin: bool, err: float, win: float, w: float, dt: float) -> void:
	if w <= 0.0 or absf(err) > win:
		return
	var want := clampf(-err / maxf(land_eta * 0.7, 0.07), -9.0, 9.0)
	var k := 1.0 - exp(-22.0 * t.assist_strength * w * dt)
	if is_spin:
		spin_rate = lerpf(spin_rate, want, k)
	else:
		flip_rate = lerpf(flip_rate, want, k)


## Avvikelse från närmaste multipel
static func _nearest(a: float, step: float) -> float:
	return a - roundf(a / step) * step


func _predict() -> void:
	var p := global_position
	var v := velocity
	const D := 0.06
	for i in 60:
		v.y -= t.air_gravity * D
		p += v * D
		if p.y <= field.height(p.x, p.z):
			land_eta = i * D + D * 0.5
			land_n = field.normal(p.x, p.z)
			return
	land_eta = 9.0
	land_n = UP


func landing_error(n: Vector3, only_tilt := false) -> float:
	var b := Basis(cur_q)
	var vp := velocity - n * velocity.dot(n)
	var tilt := b.y.angle_to(n)
	if vp.length() < 1.5 or only_tilt:
		return tilt
	var nose := -b.z
	nose -= n * nose.dot(n)
	if nose.length() < 0.05:
		return PI
	var yaw := nose.angle_to(vp)
	return maxf(minf(yaw, PI - yaw), tilt)


func _land(y: float, n: Vector3) -> void:
	var held := grab != RiderInput.Grab.NONE
	# landar i samma vridna vinkel som i avstampet: det blir en sladd, inte ett fel. Färden fortsätter dit den var på väg
	var flat := velocity - n * velocity.dot(n)
	var skew := _nearest(dir_yaw(-Basis(cur_q).z) - dir_yaw(flat), PI)
	var skid := flat.length() > 1.5 and not from_rail and (_kept or absf(spin) < deg_to_rad(t.keep_angle_deg)) \
		and (absf(skew) >= SKID_MIN or absf(skew) > deg_to_rad(1.5) and skew * (_off0 + spin) > 0.0)
	if skid and absf(skew) < SKID_MIN: skew = signf(skew) * minf(absf(skew), absf(_off0 + spin)) # bara det man själv vridit, inte att marken böjt av färden
	var err := rad_to_deg(landing_error(n, skid))
	global_position.y = y
	var impact := -velocity.dot(n)
	var vp := velocity - n * velocity.dot(n)
	var hop := air_time < 0.25 and not held # små gupp ska aldrig straffas
	if deep > 0.0: _sunk_v += clampf(impact, 0.0, 12.0) * 0.45 * deep # rakt ner i det mjuka
	if (err > t.bail_deg + t.deep_soft_deg * deep or held) and not hop:
		_hit_v = velocity
		velocity = vp
		do_bail("Let go of the grab" if held and err <= t.bail_deg else "Came in crooked")
		landed.emit(Landing.BAIL, impact)
		return
	# brädans verkliga riktning blir ny färdriktning, åt det håll man åker
	var nose := -Basis(cur_q).z
	var hn := dir_yaw(nose)
	var travel := dir_yaw(vp) if vp.length() > 0.8 else hn
	if butter or _press_want() != 0.0: # rakt ner i en press: farten behåller sin riktning och snurren fortsätter kring änden
		if butter:
			butter_angle += spin
		else:
			switch_stance = absf(angle_difference(hn, travel)) > PI * 0.5
		heading = wrapf(travel, -PI, PI)
		swing = angle_difference(nose_yaw(), hn)
		swing_v = spin_rate
	else:
		switch_stance = absf(angle_difference(hn, travel)) > PI * 0.5
		heading = wrapf(hn + (PI if switch_stance else 0.0), -PI, PI)
		if skid:
			var off := skew
			brake_side = signf(off)
			brake = minf(absf(off) / SKID, 1.0)
			_brake_v = 0.0; _skid = 1.0
			heading = wrapf(heading - brake * brake_side * SKID, -PI, PI)
	ground_n = n
	velocity = vp
	var q := Landing.CLEAN
	if err > t.clean_deg + t.deep_soft_deg * deep * 0.5 and not hop:
		q = Landing.SLOPPY
		_ease = 0.35; _ease_rate = -log(t.sloppy_keep) / _ease; _ease_push = 0.0
	elif air_time > 0.5:
		_ease = 0.35; _ease_rate = 0.0; _ease_push = t.clean_boost / _ease
	_go(State.GROUND)
	_coyote = 0.0
	cur_q = _ground_q()
	landed.emit(q, impact)


# ---------------------------------------------------------------- grab

func _grab_step(dt: float) -> void:
	tweak = lerpf(tweak, inp.tweak if grab != RiderInput.Grab.NONE else 0.0, 1.0 - exp(-10.0 * dt))
	if inp.grab != grab:
		_end_grab()
		if inp.grab != RiderInput.Grab.NONE and air_time > 0.05:
			grab = inp.grab
			grab_time = 0.0
			grab_started.emit(grab)
	elif grab != RiderInput.Grab.NONE:
		grab_time += dt


func _end_grab() -> void:
	if grab != RiderInput.Grab.NONE:
		var g := grab
		grab = RiderInput.Grab.NONE
		grab_ended.emit(g)


# ---------------------------------------------------------------- butter

## Tecken = vilken avtryckare, storlek = hur djupt. Noll när avtryckaren nyss gjorde något annat.
func _press_want() -> float:
	if (_trig_used and _trig_time < 0.25) or recover > 0.3:
		return 0.0
	return signf(inp.tweak) * clampf((absf(inp.tweak) - 0.08) / 0.87, 0.0, 1.0)


## En avtryckare som tweakar en grab eller vrider på ett rail blir ingen butter av misstag. Hålls den
## kvar en stund efteråt är det menat, och då räcker det att landa.
func _trigger_step(dt: float) -> void:
	if absf(inp.tweak) < 0.2:
		_trig_used = false; _trig_time = 0.0
	elif grab != RiderInput.Grab.NONE or state == State.GRIND or state == State.BAIL:
		_trig_used = true; _trig_time = 0.0
	else:
		_trig_time += dt


## Hur mycket spaken vill snurra, 0..1. Lite spak är sväng, mer är snurr.
func _swing_want() -> float:
	return clampf((absf(inp.steer.x) - 0.45) / 0.45, 0.0, 1.0)


func _butter_step(dt: float) -> void:
	var want := _press_want()
	if butter and (want == 0.0 or (want > 0.0) != butter_nose):
		_end_butter(false)
	elif not butter and want != 0.0:
		butter = true
		butter_nose = want > 0.0
		_press_dir = (1.0 if butter_nose else -1.0) * (-1.0 if switch_stance else 1.0)
		butter_hold = waiting or speed() < 1.2
		butter_angle = 0.0
		butter_started.emit()
	if butter:
		var a := _swing_want() * smoothstep(0.08, 0.4, flex)
		if a > 0.0:
			var goal := -signf(inp.steer.x) * a * t.butter_spin
			swing_v = move_toward(swing_v, goal, t.butter_spin_accel * (1.6 if goal * swing_v < 0.0 else 1.0) * dt)
		else: # tappar snurren och lägger sig gärna längs färden
			var e := _nearest(swing, PI)
			swing_v -= (swing_v * 7.0 + (e * 16.0 if absf(e) < 0.7 else 0.0)) * dt
		butter_angle += swing_v * dt
	else: # nedsatt: resten av vridningen rätas ut
		swing_v -= (140.0 * swing + 23.66 * swing_v) * dt
		if absf(swing) + absf(swing_v) < 0.0005:
			swing = 0.0; swing_v = 0.0
	if swing_v != 0.0:
		_orbit(swing_v * dt)
		swing += swing_v * dt


## Änden i snön ligger stilla, så mitten går runt den när brädan vrids
func _orbit(angle: float) -> void:
	if absf(_lever) < 0.004 or angle == 0.0:
		return
	var yaw := _board_yaw() if state == State.GROUND else air_yaw + spin - angle
	var shift := (yaw_dir(yaw) - yaw_dir(yaw + angle)) * _lever
	if move_and_collide(shift, true) == null:
		global_position += shift


func _butter_still(dt: float) -> void:
	_charge_step(dt)
	if state != State.GROUND:
		return
	velocity *= exp(-7.0 * dt)
	var k := exp(-8.0 * dt)
	steer_s *= k; lean *= k; _lean_v = 0.0; tuck *= k; brake *= k; _brake_v = 0.0
	revert_t = move_toward(revert_t, 0.0, dt / t.revert_time)
	_butter_step(dt)
	_ground_move(dt)


## Sätter ner brädan åt närmaste håll, eller släpper den upp i luften.
func _end_butter(popped_: bool) -> void:
	butter = false
	var n := 0.0
	if popped_ or state != State.GROUND:
		n = signf(butter_angle) * floorf((absf(butter_angle) + 0.9) / PI)
		butter_left = butter_angle - n * PI
		swing_v = 0.0
	else:
		var coast := swing_v / 11.83 # så långt glider snurren innan den tar slut
		n = roundf((swing + coast) / PI)
		var rest := swing - n * PI
		butter_angle -= rest
		var k := 1.0 - smoothstep(1.5, 4.5, speed()) # nästan stilla: åk dit brädan pekar
		heading = wrapf(heading + (rest + coast) * k, -PI, PI)
		swing = rest - (rest + coast) * k
		butter_left = 0.0
		if absf(butter_angle) > 0.5:
			waiting = false
	butter_turns = int(roundf(absf(butter_angle - butter_left) / PI))
	if int(absf(n)) % 2 == 1:
		switch_stance = not switch_stance
		if popped_:
			swing -= n * PI
	butter_hold = false
	butter_ended.emit(popped_)


func _drop_butter() -> void:
	butter = false; butter_hold = false
	swing = 0.0; swing_v = 0.0; _lever = 0.0; _lever_v = 0.0; butter_angle = 0.0; butter_left = 0.0


func _flex_step(dt: float) -> void:
	var goal := 0.0
	var way := _press_dir
	if butter:
		goal = absf(_press_want())
	elif state == State.GRIND and grind.end != 0.0 and not grind.is_slide(): # press på räcket
		goal = 0.7; way = grind.end
	elif state == State.AIR and land_eta < 0.3 and air_time > 0.2 and grab == RiderInput.Grab.NONE and _press_want() != 0.0:
		# änden sträcks ner strax före landningen, så att den möter snön först
		goal = absf(_press_want()) * 0.4 * smoothstep(0.3, 0.05, land_eta)
		var ahead := absf(angle_difference(air_yaw + spin, dir_yaw(velocity))) < PI * 0.5
		way = signf(_press_want()) * (1.0 if ahead else -1.0)
	var soft := goal > 0.0
	if soft and way != press_end:
		if flex > 0.0:
			goal = -0.4 # först upp med den här änden, sedan ner med den andra
		else:
			press_end = way; flex = -flex; prev_flex = -prev_flex; _flex_v = -_flex_v
	_goal = goal if soft else lerpf(_goal, 0.0, 1.0 - exp(-32.0 * dt)) # släpper på några hundradelar, inte tvärt
	var w := t.butter_press if soft else t.butter_snap
	_flex_v += (w * w * (_goal - flex) - 2.0 * (1.0 if soft else 0.42) * w * _flex_v) * dt
	flex = clampf(flex + _flex_v * dt, -0.35, 1.1)
	if not soft and absf(flex) + absf(_flex_v) * 0.05 < 0.001:
		flex = 0.0; _flex_v = 0.0
	var arm := press_end * BoardFlex.CONTACT * clampf(flex * 2.5, 0.0, 1.0) if butter else 0.0
	_lever_v += (196.0 * (arm - _lever) - 28.0 * _lever_v) * dt
	_lever += _lever_v * dt
	if arm == 0.0 and absf(_lever) + absf(_lever_v) < 0.0005:
		_lever = 0.0; _lever_v = 0.0
	focus = -Basis(cur_q).z * _lever


# ---------------------------------------------------------------- stil på snön

## RB i en sväng lägger ner kroppen i snön, RB i en inbromsning kastar upp en vägg av snö.
func _lay_step(dt: float) -> void:
	slash = move_toward(slash, 0.0, dt / 0.45)
	var on := state == State.GROUND and inp.style and not butter and not inp.jump and recover <= 0.0 and brake < 0.3 and speed() > t.lay_speed * (0.7 if laid > 0.0 else 1.0)
	var side := signf(lean)
	on = on and absf(steer_s) > (0.25 if laid > 0.0 else 0.45) and (laid < 0.05 or side == laid_side)
	if on:
		if laid < 0.05: laid_side = side
		laid_time += dt
	elif laid_time > 0.0:
		if laid_time > 0.35 and state != State.BAIL: laid_down.emit((laid_side > 0.0) == lead_left(), laid_time)
		laid_time = 0.0
	laid = move_toward(laid, 1.0 if on else 0.0, dt / (0.30 if on else 0.22)) if state == State.GROUND else 0.0
	if not inp.style or brake < 0.2: _slash_ok = true
	if _slash_ok and state == State.GROUND and inp.style and brake > 0.6 and speed() > 6.0 and not butter:
		_slash_ok = false; slash = 1.0
		slashed.emit()


## Ner på toppen av en tunna eller stolpe: brädan smäller i och studsar vidare
func _bonk(dt: float) -> void:
	_bonk_wait -= dt
	if _bonk_wait > 0.0 or velocity.y > 2.0 or air_time < 0.1: return
	var p := global_position + velocity * dt
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + UP * 0.45, p - UP * 0.12, collision_mask))
	if hit.is_empty() or hit.normal.y < 0.7: return
	for r in rails: # räcken, trappkanter och boxar ska man landa på, inte studsa från
		if absf(p.z - r.points[0].z) < r.length + 3.0 and Vector2(p.x, p.z).distance_to(Vector2(r.at(r.closest(p)).x, r.at(r.closest(p)).z)) < 1.2: return
	_bonk_wait = 0.2
	global_position.y = maxf(global_position.y, hit.position.y + 0.02)
	velocity.y = maxf(velocity.y * -0.25, t.bonk_pop)
	bonked.emit()


# ---------------------------------------------------------------- rails

func _rail_magnet(dt: float) -> void:
	if velocity.y > 1.0 or air_time < 0.08:
		return
	for r in rails:
		var lat := r.magnet(global_position, velocity, t.air_gravity, t.snap_side, t.magnet_accel)
		if lat != Vector3.ZERO:
			velocity += lat * dt
			return


func _try_snap() -> bool:
	if (from_rail and air_time < 0.25) or velocity.y > 1.2:
		return false
	for r in rails:
		if r.can_snap(global_position, velocity, t.snap_side, t.snap_height):
			grind.start(self, r)
			_end_grab()
			_go(State.GRIND)
			grind_started.emit(r)
			return true
	return false


func _grind(dt: float) -> void:
	_charge_step(dt)
	_grab_step(dt)
	_end_grab()
	var res := grind.step(self, dt)
	cur_q = grind.orientation()
	var r := grind.rail
	if _release_buf <= t.input_buffer: # hoppa av när som helst
		_leave_rail(false)
		_pop()
		return
	match res:
		GrindState.Result.END:
			_leave_rail(false)
		GrindState.Result.SLIP:
			var side := grind.fall_dir()
			_leave_rail(true)
			velocity += side * 2.0
		GrindState.Result.BAIL:
			velocity += grind.fall_dir() * 2.5
			grind.rail = null
			grind_ended.emit(r, true)
			do_bail("Lost the balance")


func _leave_rail(fell: bool) -> void:
	var r := grind.rail
	ground_n = Basis(cur_q).y
	var yaw := dir_yaw(-Basis(cur_q).z)
	var keep_charge := charge
	_take_off(velocity)
	charge = keep_charge
	air_yaw = yaw
	spin_rate = clampf(grind.turn_v, -spin_cap, spin_cap)
	from_rail = true
	if absf(inp.steer.y) >= 0.35: _flip_armed = false # spaken höll en press, det ska inte bli en flip
	grind.rail = null
	grind_ended.emit(r, fell)


# ---------------------------------------------------------------- bail

func do_bail(cause: String) -> void:
	_end_grab()
	_drop_butter()
	bail_from = _hit_v if _hit_v != Vector3.INF else velocity
	_hit_v = Vector3.INF
	bail_ground = state == State.GROUND or state == State.AIR and land_eta < 0.05
	bail_spin = Vector2(spin_rate, flip_rate) if state == State.AIR else Vector2(yaw_rate if state == State.GROUND else 0.0, 0.0)
	grind.rail = null
	bail_left = t.bail_time
	charge = 0.0; crouch = 0.0; tuck = 0.0; brake = 0.0; _was_charging = false
	_go(State.BAIL)
	bailed.emit(cause)
	if ragdoll and ragdoll.active:
		_bail_off = global_position - ragdoll.center()


## Nära snön: då hugger kanten när man kraschar. Högt uppe finns ingen snö att spruta eller höra.
func near_snow() -> bool:
	return global_position.y - field.height(global_position.x, global_position.z) < 0.7


func _bail(dt: float) -> void:
	bail_left -= dt
	if ragdoll and ragdoll.active: # åkaren är där kroppen är
		_bail_off = _bail_off.lerp(Vector3(0, -0.25, 0), 1.0 - exp(-4.0 * dt))
		if ragdoll.rest > 0.0: bail_left += ragdoll.rest; ragdoll.rest = -1.0 # bara en gång per krasch
		if ragdoll.falling: bail_left = t.bail_time # tiden går först när kroppen har tagit i
		if ragdoll.tumbling: bail_left = maxf(bail_left, 0.5) # först när den slutat rulla
		elif ragdoll.gap > 0.4 and ragdoll.velocity().length() > 3.0: bail_left = maxf(bail_left, 0.5) # studsade högt: res dig inte i samma stund som du landar
		ragdoll.left = bail_left
		var p := ragdoll.center() + _bail_off
		var gy := field.height(p.x, p.z)
		velocity = ragdoll.velocity()
		global_position = Vector3(p.x, maxf(p.y, gy), p.z)
		var stuck := bail_left < -2.0 and velocity.length() < 1.0 or bail_left < -6.0 or ragdoll.time > 15.0 # ligger på något ovanför snön: res dig ändå
		if bail_left <= 0.0 and (stuck or ragdoll.center().y - field.height(ragdoll.center().x, ragdoll.center().z) < 0.7):
			var gn := field.normal(p.x, p.z)
			global_position.y = gy
			ground_n = gn
			_get_up(gn)
		return
	velocity.y -= 14.0 * dt
	_move(dt)
	var y := field.height(global_position.x, global_position.z)
	if global_position.y <= y:
		global_position.y = y
		var n := field.normal(global_position.x, global_position.z)
		ground_n = n
		velocity -= n * minf(velocity.dot(n), 0.0)
		velocity = velocity.move_toward(Vector3.ZERO, 7.0 * dt)
		if bail_left <= 0.0:
			_get_up(n)


func _get_up(n: Vector3) -> void:
	var fall := Vector3(n.x, 0, n.z)
	heading = dir_yaw(velocity) if velocity.length() > 2.0 else (dir_yaw(fall) if fall.length() > 0.01 else heading)
	var fwd := yaw_dir(heading)
	fwd = (fwd - n * fwd.dot(n)).normalized()
	velocity = fwd * maxf(velocity.length(), 0.6)
	recover = 1.0; _up_left = 2.0
	steer_s = 0.0; lean = 0.0; slip = 0.0; revert_t = 0.0
	_release_buf = 9.0
	_go(State.GROUND)
	cur_q = _ground_q()
	recovered.emit()
