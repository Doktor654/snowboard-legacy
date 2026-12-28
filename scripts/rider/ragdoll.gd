class_name Ragdoll
extends Node3D
## Ragdoll av tolv stela kroppsdelar i fysikmotorn. Leder med gränser ur JointLimits,
## dämpning i varje led, lite muskelspänning och kollision mellan kroppsdelar.
## Ligger alltid i världen men är fryst och utan kollision när den inte används.
## Smällarna mäts på hela kroppens tyngdpunkt och skickas med `slammed`: ljud, snö, kamera och vibration hänger på den.

## power = m/s som hela kroppen tappade, size = 0..1.25 för ljud och bild, at, n = var och åt vilket håll ytan pekar,
## part = delen som tog mest, way = "front", "back", "side", "limbs" eller "tumble" (ett nedslag i en tomahawk), hard = det man slog i, null = snö, round = en trädstam, v = farten före
signal slammed(hit: Dictionary)

const BONES: Array[String] = ["hips", "chest", "head", "uarm_L", "uarm_R", "farm_L", "farm_R", "thigh_L", "thigh_R", "shin_L", "shin_R"]
const LAYER := 4
const CORE: Array[String] = ["chest", "hips", "head"]
const FALL := 1.43 ## Kroppen faller lika tungt som åkaren (air_gravity 14), inte som en docka på månen
## vikt i kg, mittpunkt längs benet, formens radie, formens längd
const PARTS := {
	"hips": [12.0, 0.02, 0.115, 0.32], "chest": [24.0, 0.09, 0.125, 0.42], "head": [5.0, 0.11, 0.125, 0.0],
	"uarm_L": [3.0, 0.14, 0.052, 0.30], "uarm_R": [3.0, 0.14, 0.052, 0.30], "farm_L": [2.6, 0.17, 0.045, 0.36], "farm_R": [2.6, 0.17, 0.045, 0.36],
	"thigh_L": [9.0, 0.21, 0.078, 0.44], "thigh_R": [9.0, 0.21, 0.078, 0.44], "shin_L": [5.0, 0.20, 0.066, 0.42], "shin_R": [5.0, 0.20, 0.066, 0.42],
	"board": [8.0, 0.0, 0.0, 0.0]}
## dämpning och muskelspänning per led (Nm·s och Nm)
const TONE := {"spine": [7.0, 46.0], "neck": [1.1, 9.0], "shoulder": [0.9, 5.0], "elbow": [0.45, 2.5], "hip": [3.5, 20.0], "knee": [2.2, 9.0], "ankle": [2.5, 16.0]}

## tröghet i kg·m² (x, y = längs benet, z). Lite tyngre runt benets egen axel än i verkligheten, det gör lederna stadiga.
const INERTIA := {"hips": Vector3(0.24, 0.24, 0.24), "chest": Vector3(0.50, 0.34, 0.50), "head": Vector3(0.045, 0.045, 0.045), "uarm": Vector3(0.032, 0.022, 0.032),
	"farm": Vector3(0.036, 0.020, 0.036), "thigh": Vector3(0.16, 0.10, 0.16), "shin": Vector3(0.12, 0.08, 0.12), "board": Vector3(0.95, 0.99, 0.09)}
const MARGIN := 7.0 ## fysiken stannar så här många grader före kroppens gräns
const MAX_SPIN := 16.0 ## rad/s för armar, ben och huvud
const BITE := 0.18 ## Så djupt hugger brädans spetsar i snön, meter
const WEIGHT := 88.2 ## Hela kroppen, kg
const MAX_CORE := 8.5 ## bålen är tung och välter långsammare

var active := false
var time := 0.0
var body := {} ## namn -> RigidBody3D
var cur := {} ## benens läge i världen, senaste steget
var prev := {}
var field: SnowField
var _anchor := {} ## led -> [punkt i föräldern, punkt i barnet], i benens rum
var _lift := 0.0
var t: RideTuning
var left := 9.0 ## Tid kvar tills hen reser sig: då spänns kroppen igen
var rest := 0.0 ## Extra tid på rygg efter en riktigt hård smäll, hämtas av RiderBody
var blend := 0.3 ## Så länge glider animationen över i fysiken
var _loose := 0.0 ## 1 = helt slapp, precis efter en smäll
var _com_v := Vector3.ZERO ## Kroppens fart när vi släppte den till fysiken
var _torso_v := Vector3.ZERO ## Och bålens
var _sent := {} ## Varje dels fart i samma ögonblick
var _load := Vector3.ZERO ## Stöten just nu, summerad över några steg
var _core := Vector3.ZERO ## Samma för bålen
var _peak := {} ## Den största hittills i smällen som pågår
var tumbling := false ## Mitt i en tomahawk: ligger kvar tills den är över
var energy := 0.0 ## Kraften i den, minskar för varje nedslag
var turns := 0.0 ## Varv runt axeln tvärs färden, hela kraschen
var _dug := 0.0 ## Tid sedan förra nedslaget
var _out := 0.5 ## 1 = utfläkt, 0 = hopkrupen
var _reach := 0.5 ## Dit den är på väg
var _since := 1.0 ## Tid sedan förra smällen
var _lap := 0.0 ## Varven vid förra nedslaget
var _flat := 0.0 ## Hur länge den legat platt
var _whirl := 0.0 ## Så mycket fortare delarna får snurra just nu, klingar av
var _shoves: Array = [] ## Stötar som håller på: [fart, vridning, längd, tid]
var _rng := RandomNumberGenerator.new() ## Egen slump, så att en krasch inte ändrar något annat i spelet
var luck := 0 ## Läggs till fröet, så att testerna kan prova samma krasch med annan slump
var falling := false ## Kraschade högt uppe: klockorna och tomahawken börjar först när kroppen tar i något
var _quiet := true ## Bålen har inte slagit i än: första gången hörs alltid, också i en långsam välta
var gap := 0.0 ## Luft mellan snön och den lägsta delen
var _down := 0.0 ## Tid sedan den tog i
var _fell := 0.0 ## Så länge föll den. Tas av första smällen, som blir den hårdaste
var _wait := 0
var _kick := {} ## Studsen som väntar
var _mask := 0.0 ## Förra smällen, klingar av: tätt efter märks bara det som är större
var _mask_limb := 0.0 ## Samma för armar, ben och bräda, som aldrig döljer bålens smäll


## rest_: benens viloläge i brädans rum (Transform3D), foot: fotledernas punkter i brädans rum
func build(rest_: Dictionary, spine_at: Vector3, neck_at: Vector3, foot: Dictionary, f: SnowField, tuning: RideTuning) -> void:
	field = f; t = tuning
	top_level = true
	for n: String in PARTS:
		var p: Array = PARTS[n]
		var b := RigidBody3D.new()
		b.name = n
		b.mass = p[0]
		b.inertia = INERTIA[n.get_slice("_", 0)]
		b.collision_layer = 0; b.collision_mask = 0
		b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		b.freeze = true
		b.continuous_cd = false # det läget snubblar på triangelkanter i snön; _physics_process möter ytan i stället
		b.can_sleep = false
		b.gravity_scale = FALL
		b.linear_damp = 0.05; b.angular_damp = 0.6
		var pm := PhysicsMaterial.new()
		pm.friction = 0.12 if n == "board" else 0.55
		pm.bounce = 0.0
		b.physics_material_override = pm
		add_child(b)
		body[n] = b
		match n:
			"board":
				_hull(b)
			"head":
				var s := SphereShape3D.new(); s.radius = p[2]; _shape(b, s, Transform3D.IDENTITY)
			"hips":
				_capsule(b, p[2], p[3], Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
			"chest":
				_capsule(b, p[2], p[3], Transform3D.IDENTITY)
				_capsule(b, 0.085, 0.36, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.10, 0)))
			_:
				_capsule(b, p[2], p[3], Transform3D.IDENTITY)
	var at := {"spine": spine_at, "neck": neck_at, "shoulder_L": rest_.uarm_L.origin, "shoulder_R": rest_.uarm_R.origin, "elbow_L": rest_.farm_L.origin,
		"elbow_R": rest_.farm_R.origin, "hip_L": rest_.thigh_L.origin, "hip_R": rest_.thigh_R.origin, "knee_L": rest_.shin_L.origin, "knee_R": rest_.shin_R.origin}
	for j: String in JointLimits.JOINTS:
		var d: Array = JointLimits.JOINTS[j]
		if d[0] == "board":
			_anchor[j] = [foot[j.right(1)], (rest_[d[1]] as Transform3D).affine_inverse() * (foot[j.right(1)] as Vector3)]
		else:
			_anchor[j] = [(rest_[d[0]] as Transform3D).affine_inverse() * (at[j] as Vector3), (rest_[d[1]] as Transform3D).affine_inverse() * (at[j] as Vector3)]
		_joint(j, d)
	for pair: Array in [["thigh_L", "thigh_R"], ["head", "uarm_L"], ["head", "uarm_R"], ["hips", "shin_L"], ["hips", "shin_R"], ["hips", "uarm_L"], ["hips", "uarm_R"]]:
		(body[pair[0]] as RigidBody3D).add_collision_exception_with(body[pair[1]])
	set_physics_process(false)


func _shape(b: RigidBody3D, s: Shape3D, x: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = s; c.transform = x
	b.add_child(c)


## Brädan: platt undersida, uppböjd nos och svans och fasade kanter, så att den glider upp på
## låga snökanter i stället för att tvärstanna. Tjock uppåt: annars kan den slå igenom ytan.
func _hull(b: RigidBody3D) -> void:
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append_array([Vector3(sx * 0.10, 0.0, sz * 0.50), Vector3(sx * 0.135, 0.05, sz * 0.55), Vector3(sx * 0.10, 0.12, sz * 0.80), Vector3(sx * 0.12, 0.16, sz * 0.70)])
	var h := ConvexPolygonShape3D.new()
	h.points = pts
	_shape(b, h, Transform3D.IDENTITY)


func _capsule(b: RigidBody3D, r: float, h: float, x: Transform3D) -> void:
	var s := CapsuleShape3D.new(); s.radius = r; s.height = h
	_shape(b, s, x)


func _off(n: String) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, PARTS[n][1], 0))


## Leden skapas med delarna i ledens mittläge, så att gränserna blir lika åt båda håll
func _joint(j: String, d: Array) -> void:
	var a: RigidBody3D = body[d[0]]; var b: RigidBody3D = body[d[1]]
	var rel: Quaternion = JointLimits.centers[j]
	var l: Array = d[3]
	if d[2] == "hinge":
		rel = rel * Quaternion(Vector3.RIGHT, -deg_to_rad((l[0] + l[1]) * 0.5))
	var pa: Vector3 = _anchor[j][0]
	var child := Transform3D(Basis(rel), pa - rel * (_anchor[j][1] as Vector3))
	a.global_transform = _off(d[0])
	b.global_transform = child * _off(d[1])
	var jn: Joint3D
	if d[2] == "hinge":
		var h := HingeJoint3D.new()
		h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		var half := deg_to_rad((l[1] - l[0]) * 0.5 - MARGIN)
		h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -half); h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, half)
		jn = h
		add_child(jn)
		var x := rel * Vector3.RIGHT # gångjärnet är nodens z-axel
		var y := rel * Vector3.UP
		jn.global_transform = Transform3D(Basis(y.cross(x), y, x), pa)
	else:
		var c := ConeTwistJoint3D.new()
		var m := MARGIN + (5.0 if j.begins_with("ankle") else 0.0)
		c.swing_span = deg_to_rad(l[0] - m); c.twist_span = deg_to_rad(l[1] - m)
		jn = c
		add_child(jn)
		var x := rel * Vector3.UP # vridaxeln är nodens x-axel
		var z := rel * Vector3.BACK
		jn.global_transform = Transform3D(Basis(x, z.cross(x), z), pa)
	jn.node_a = jn.get_path_to(a); jn.node_b = jn.get_path_to(b)


## pose: benens läge i världen. vel: åkarens fart, spin: rotationen den redan har, trip: rotationen när kanten hugger
func start(pose: Dictionary, vel: Vector3, spin: Vector3, trip: Vector3, wall := Plane()) -> void:
	cur = _legal(pose)
	_rng.seed = hash([(cur.board as Transform3D).origin, vel, luck]) # samma krasch blir likadan varje gång, två olika blir aldrig lika
	if wall.normal != Vector3.ZERO: # armar och bräda kan sticka in i väggen: börja precis utanför, annars skjuts kroppen iväg
		var into := 0.0
		for n: String in body:
			var x: Transform3D = (cur[n] as Transform3D) * _off(n)
			for end: Vector3 in [Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)] if n == "board" else [Vector3(0, PARTS[n][3] * 0.5, 0), Vector3(0, PARTS[n][3] * -0.5, 0)]:
				into = maxf(into, 0.06 - wall.distance_to(x * end))
		var by := wall.normal * minf(into, 1.0); var b: Vector3 = (cur.board as Transform3D).origin
		by.y += maxf(0.0, field.height(b.x + by.x, b.z + by.z) - field.height(b.x, b.z)) # bakåt är uppför: följ med snön, annars hamnar brädan under den
		for n: String in cur:
			cur[n] = Transform3D((cur[n] as Transform3D).basis, (cur[n] as Transform3D).origin + by)
	_lift = maxf(vel.y, 0.0) + 1.5 + 0.25 * vel.length()
	prev = cur.duplicate()
	time = 0.0
	left = 9.0; rest = 0.0; _loose = 0.0; _load = Vector3.ZERO; _core = Vector3.ZERO; _peak = {}; _kick = {}; _wait = 0; _mask = 0.0; _mask_limb = 0.0
	var com := Vector3.ZERO; var m := 0.0 # rotationen sker runt kroppens verkliga tyngdpunkt
	for n: String in body:
		com += ((cur[n] as Transform3D) * _off(n)).origin * (PARTS[n][0] as float); m += PARTS[n][0]
	com /= m
	for n: String in body:
		var b: RigidBody3D = body[n]
		var x: Transform3D = (cur[n] as Transform3D) * _off(n)
		b.global_transform = x
		b.collision_layer = LAYER; b.collision_mask = 1 | 2 | LAYER
		b.freeze = false
		b.linear_velocity = vel + spin.cross(x.origin - com)
		b.angular_velocity = spin
		b.reset_physics_interpolation()
	_remember()
	_out = 0.5; _reach = 0.45; _whirl = 0.0; _since = 1.0; _shoves.clear(); _fell = 0.0; _quiet = true
	falling = wall.normal == Vector3.ZERO and _clear() > 0.5
	_begin(vel, wall.normal == Vector3.ZERO and not falling)
	_air(0.05 if falling else 0.6)
	var n := field.normal(com.x, com.z)
	if trip != Vector3.ZERO: _shove(-(vel - n * vel.dot(n)) * 0.06, trip, 0.13) # kanten hugger: rotationen växer fram ur bromsen
	active = true
	set_physics_process(true)


## Kraschen på marken börjar här. Farten just nu avgör om det blir en tomahawk.
func _begin(vel: Vector3, roll: bool) -> void:
	var c := _com(); var n := field.normal(c.x, c.z); var fast := (vel - n * vel.dot(n)).length()
	_down = 0.0; turns = 0.0; _lap = 0.0; _flat = 0.0; _dug = 0.1
	tumbling = roll and fast >= t.toma_from
	energy = lerpf(0.62, 1.0, smoothstep(t.toma_from, t.toma_full, fast)) if tumbling else 0.0


## Luften bromsar nästan ingen rotation i ett fall: kroppen välter vidare hela vägen ner
func _air(damp: float) -> void:
	for k: String in body: (body[k] as RigidBody3D).angular_damp = damp


## I ett fall fäktar armar och ben efter balansen, höger och vänster i otakt. -1..1 för leden j.
func _flail(j: String) -> float:
	var ph := (0.0 if j.ends_with("L") else 2.5) + (1.3 if j.begins_with("hip") or j.begins_with("knee") else 0.0)
	return sin(time * 6.5 + ph)


## Avståndet från snön till den lägsta delen
func _clear() -> float:
	var low := 99.0
	for k: String in body:
		var p := (body[k] as RigidBody3D).global_position
		low = minf(low, p.y - field.height(p.x, p.z))
	return low


## Faller fritt tills någon del når snön eller slår i ett hinder. Tiden är ett skydd: ingen blir hängande.
func _fall() -> void:
	var hit: bool = _peak.size() > 0 and _peak.hard != null
	if not hit and _clear() > 0.25 and time < t.bail_fall: return
	falling = false; _fell = time
	_air(0.6)
	_begin(velocity(), not hit)
	_dug = 0.5 # första nedslaget räknas direkt


## Rakt in i snön fortare än kroppen tål: snön tar överskottet från hela kroppen på en gång, i samma steg som den når ytan.
## Annars tvärstannar brädan medan bålen far vidare, och då slits det i lederna. Det snön tog räknas in i smällen.
func _meet(dt: float) -> void:
	var c := _com(); var n := field.normal(c.x, c.z)
	var over := -velocity().dot(n) - t.slam_sink
	if over <= 0.0: return
	for k: String in body:
		var b: RigidBody3D = body[k]; var p := b.global_position
		if (p.y - field.height(p.x, p.z)) * n.y + b.linear_velocity.dot(n) * dt < 0.05:
			push(n * over, Vector3.ZERO); _load += n * over; _core += n * over
			return


## Brädan är lång och tunn: svänger den fort hinner nosen rakt igenom snön mellan två steg, och sedan sliter fysiken i den.
## Snön tar emot i spetsarna, på djupet BITE. Stöten verkar där den tar i, så brädan vrids som den ska.
func _tips(dt: float) -> void:
	var b: RigidBody3D = body.board; var x := b.global_transform; var m: float = PARTS.board[0]
	if x.origin.y - field.height(x.origin.x, x.origin.z) > 1.0: return
	var low := 1.0
	for z: float in [-0.75, 0.75]:
		var p := x * Vector3(0, 0.06, z); var h := p.y - field.height(p.x, p.z)
		low = minf(low, h)
		if h > 0.5: continue
		var n := field.normal(p.x, p.z); var r := p - x.origin
		var vn := (b.linear_velocity + b.angular_velocity.cross(r)).dot(n)
		var want := -(h * n.y + BITE) / dt if h * n.y > -BITE else minf((-h * n.y - BITE) * 12.0, 3.0)
		if vn >= want: continue
		var w := x.basis * ((x.basis.transposed() * r.cross(n)) / (INERTIA.board as Vector3))
		var j := (want - vn) / (1.0 / m + w.cross(r).dot(n))
		b.linear_velocity += n * j / m
		b.angular_velocity = (b.angular_velocity + w * j).limit_length(MAX_SPIN + _whirl)
		_load += n * j / WEIGHT # räknas in i smällen
	# Står nosen redan i snön drar marknätet åt fel håll mot lederna, och hela brädan skakar. Då räcker stödet ovan tills den är uppe igen.
	if low < -0.10: b.collision_mask = 2 | LAYER
	elif low > -0.03: b.collision_mask = 1 | 2 | LAYER


## Första smällen efter ett långt fall är den hårdaste som finns, vad som än tog i först
func _from_high(h: Dictionary) -> void:
	if _fell <= 0.0: return
	h.size = maxf(h.size, lerpf(0.8, 1.25, smoothstep(0.3, 1.2, _fell)))
	if _fell > 0.6: rest = maxf(rest, t.slam_rest) if rest >= 0.0 else rest
	_fell = 0.0


func stop() -> void:
	active = false
	set_physics_process(false)
	for n: String in body:
		var b: RigidBody3D = body[n]
		b.collision_layer = 0; b.collision_mask = 0
		b.freeze = true


## Animationen kan börja lite utanför en gräns. Kroppen startar alltid i ett möjligt läge.
func _legal(pose: Dictionary) -> Dictionary:
	var o := {"board": pose.board, "hips": pose.hips}
	for j: String in ["spine", "neck", "shoulder_L", "shoulder_R", "elbow_L", "elbow_R", "hip_L", "hip_R"]:
		var d: Array = JointLimits.JOINTS[j]
		var p: Transform3D = o[d[0]]
		var want := (pose[d[1]] as Transform3D).basis.get_rotation_quaternion()
		if j.begins_with("shoulder") or j.begins_with("hip"): # vrid så att leden längre ner böjs åt rätt håll
			want = _hinge_frame(pose[d[1]], pose["farm" + j.right(2) if j.begins_with("s") else "shin" + j.right(2)], want)
		elif j.begins_with("elbow"):
			want = _aligned((o[d[0]] as Transform3D).basis, pose[d[1]])
		var q := JointLimits.clamped(j, p.basis.get_rotation_quaternion(), want)
		o[d[1]] = Transform3D(Basis(q), p * (_anchor[j][0] as Vector3) - q * (_anchor[j][1] as Vector3))
	for s: String in ["L", "R"]: # benen går från höft till bindning utan glapp
		var hp: Transform3D = o.hips
		var hip: Vector3 = hp * (_anchor["hip_" + s][0] as Vector3)
		var foot: Vector3 = (o.board as Transform3D) * (_anchor["ankle_" + s][0] as Vector3)
		var q := leg(hip, foot, (o["thigh_" + s] as Transform3D).basis, (_anchor["knee_" + s][0] as Vector3).length(), (_anchor["ankle_" + s][1] as Vector3).length())
		o["thigh_" + s] = Transform3D(Basis(q[0]), hip)
		o["shin_" + s] = Transform3D(Basis(q[1]), hip + q[0] * (_anchor["knee_" + s][0] as Vector3))
	return o


func _hinge_frame(a: Transform3D, b: Transform3D, fallback: Quaternion) -> Quaternion:
	var y := a.basis.y.normalized(); var y2 := b.basis.y.normalized()
	var z := -(y2 - y * y2.dot(y))
	if z.length() < 0.12:
		return fallback
	z = z.normalized()
	return Basis(y.cross(z), y, z).get_rotation_quaternion()


func _aligned(parent: Basis, b: Transform3D) -> Quaternion:
	var y := b.basis.y.normalized()
	var x := parent.x - y * parent.x.dot(y)
	x = x.normalized() if x.length() > 0.01 else b.basis.x.normalized()
	return Basis(x, y, x.cross(y)).get_rotation_quaternion()


func _physics_process(dt: float) -> void:
	if not active:
		return
	time += dt
	prev = cur.duplicate()
	_feel(dt)
	if falling: _fall()
	else: _down += dt
	_meet(dt)
	if _kick: _rebound(dt)
	if tumbling: _tumble(dt)
	_shove_step(dt)
	var rise := lerpf(_lift, 2.0, clampf(_down / 1.2, 0.0, 1.0)) if not tumbling else 6.0 # ingen krasch kastar upp kroppen högre än farten räcker till
	var deep := 0.0; gap = 99.0
	_whirl = move_toward(_whirl, 5.0 if tumbling else 0.0, dt * 12.0)
	for n: String in body:
		var b: RigidBody3D = body[n]
		cur[n] = b.global_transform * _off(n).affine_inverse()
		var p := b.global_position
		var h := p.y - field.height(p.x, p.z)
		var top := (MAX_CORE if n == "hips" or n == "chest" else MAX_SPIN) + _whirl
		if b.angular_velocity.length() > top: # ingen kroppsdel piskar runt fortare än i verkligheten
			b.angular_velocity = b.angular_velocity.limit_length(top)
		if h > 0.3 and b.linear_velocity.y > rise:
			b.linear_velocity.y = rise
		deep = minf(deep, h); gap = minf(gap, h)
		if h < 0.0: # skyddsnät: tryck upp ur snön med fart, utan att slita i lederna
			var up := field.normal(p.x, p.z) # räknat mot backen, inte mot lodlinjen
			b.linear_velocity += up * maxf(0.0, minf(-h * 25.0, 3.0) - b.linear_velocity.dot(up))
		if n == "board" or h < 0.6: # möt snön i ytan, inte ett steg för sent
			var nrm := field.normal(p.x, p.z)
			var skin: float = PARTS[n][2] * 0.65 * smoothstep(4.0, 7.0, -b.linear_velocity.dot(nrm)) # i hög fart: stanna medan kroppsdelen ännu är ovanför: är mitten igenom håller snön inte emot längre, och då drar leden ner den
			var into := (h - clampf(h, 0.0, skin)) * nrm.y + b.linear_velocity.dot(nrm) * dt
			if into < 0.0:
				b.linear_velocity -= nrm * (into / dt)
		elif h < 0.24: # lös snö bromsar det som plöjer i den
			b.apply_central_force(-b.linear_velocity * b.mass * (0.35 if n == "board" else 1.5))
	_tips(dt)
	if deep < -0.05: # hela kroppen lyfts tillsammans, tidigt och lite i taget
		for n: String in body:
			(body[n] as RigidBody3D).global_position.y += -deep - 0.04
			cur[n] = Transform3D((cur[n] as Transform3D).basis, (cur[n] as Transform3D).origin + Vector3(0, -deep - 0.04, 0)) # bilden får samma lyft, annars syns brädan under snön en bild
	# muskler: dämpa varje led och håll emot lite mot ett skyddande läge. Slapp efter en smäll, spänd när det är dags att resa sig
	_loose = move_toward(_loose, 0.0, dt / 0.45)
	var slack_ := smoothstep(0.0, 0.7, _loose)
	var tone := lerpf(1.0, 0.45, clampf(_down / 0.8, 0.0, 1.0)) * (1.0 - 0.9 * slack_) + 0.8 * smoothstep(0.35, 0.0, left)
	var damp := 1.0 - 0.6 * slack_
	if tumbling: tone = 1.15 * (1.0 - 0.7 * slack_)
	elif falling: tone = 0.6
	for j: String in JointLimits.JOINTS:
		var d: Array = JointLimits.JOINTS[j]
		var a: RigidBody3D = body[d[0]]; var c: RigidBody3D = body[d[1]]
		var k: Array = TONE[j.get_slice("_", 0)]
		var tq := (a.angular_velocity - c.angular_velocity) * (k[0] as float) * damp
		var goal: Quaternion = JointLimits.centers[j]
		if d[2] == "hinge":
			goal = Quaternion(Vector3.RIGHT, -deg_to_rad(lerpf(78.0, 26.0, _out) if tumbling else (52.0 + 30.0 * _flail(j) if falling else 62.0)))
		elif tumbling and j.begins_with("hip"): goal = Quaternion(Vector3.RIGHT, deg_to_rad(lerpf(-8.0, 32.0, _out))) * goal
		elif falling and j.begins_with("hip"): goal = Quaternion(Vector3.RIGHT, deg_to_rad(12.0 + 20.0 * _flail(j))) * goal
		elif falling and j.begins_with("shoulder"): goal = Quaternion(Vector3.RIGHT, deg_to_rad(75.0 * _flail(j))) * goal
		var e := (a.global_basis.get_rotation_quaternion() * goal * c.global_basis.get_rotation_quaternion().inverse()).normalized()
		if e.w < 0.0:
			e = -e
		tq += Vector3(e.x, e.y, e.z) * 2.0 * (k[1] as float) * tone * (5.0 if falling and (j.begins_with("shoulder") or j.begins_with("elbow")) else 1.0)
		c.apply_torque(tq); a.apply_torque(-tq)
	_remember()


# ---------------------------------------------------------------- smällar

## Farten vi lämnar över till fysiken: det som skiljer nästa steg är stötar utifrån
func _remember() -> void:
	_com_v = velocity(); _torso_v = _torso()
	for n: String in body: _sent[n] = (body[n] as RigidBody3D).linear_velocity


## Letar efter smällar. Leder flyttar ingen tyngdpunkt, så det som ändrar hela kroppens fart är snön eller ett hinder.
## När bålen redan ligger lågt räknas också vad den själv tappar: benen kan ha tagit första stöten.
func _feel(dt: float) -> void:
	_since += dt
	_mask *= exp(-dt / 0.22); _mask_limb *= exp(-dt / 0.22)
	var fade := exp(-dt / 0.045); var fell := Vector3(0, 9.8 * FALL * dt, 0)
	_load = _load * fade + velocity() - _com_v + fell
	_core = _core * fade + _torso() - _torso_v + fell
	var ch: RigidBody3D = body.chest
	var n := field.normal(ch.global_position.x, ch.global_position.z)
	var down := ch.global_position.y - field.height(ch.global_position.x, ch.global_position.z) < 0.34
	var low := maxf(_load.dot(n), _core.dot(n) * 0.85 if down else 0.0)
	var hard: CollisionObject3D = null; var round_ := false
	var side := _load - n * _load.dot(n)
	var at := Vector3.ZERO
	if side.length() > maxf(1.6, low * 0.8): # åt sidan: bromsad av något annat än snön
		var q := _against(side.normalized())
		if q:
			hard = q.collider; n = side.normalized(); at = q.position; low = side.length()
			round_ = (hard.shape_owner_get_owner(hard.shape_find_owner(q.shape)) as CollisionShape3D).shape is CylinderShape3D
	var part := _part(n, dt)
	if hard == null and down and _core.dot(n) * 0.85 > _load.dot(n) and not part in CORE: part = "chest"
	if low > (_peak.power if _peak else maxf(t.slam_soft * (0.75 if _quiet and down else 1.0), (_mask if part in CORE else _mask_limb) * 1.6)):
		var p: Vector3 = (body[part] as RigidBody3D).global_position
		if hard == null: at = Vector3(p.x, field.height(p.x, p.z), p.z)
		_wait = _wait if _peak else 0
		_peak = {"power": low, "at": at, "n": n, "part": part, "hard": hard, "round": round_, "way": _way(part, n), "v": _com_v}
	elif _peak: _wait = 9
	if _peak:
		_wait += 1
		if _wait > (1 if tumbling else 4) and _since > 0.06: _slam(_peak); _peak = {}; _since = 0.0 # två på samma gång blir en


func _torso() -> Vector3:
	var v := Vector3.ZERO; var m := 0.0
	for k in CORE: v += (body[k] as RigidBody3D).linear_velocity * (PARTS[k][0] as float); m += PARTS[k][0]
	return v / m


## Delen som tog den största stöten
func _part(n: Vector3, dt: float) -> String:
	var best := "chest"; var most := 0.0
	for k: String in body:
		var b: RigidBody3D = body[k]
		var j: float = ((b.linear_velocity - (_sent[k] as Vector3)).dot(n) + 9.8 * FALL * dt * n.y) * b.mass
		if j > most and (b.global_position.y - field.height(b.global_position.x, b.global_position.z) < 0.45 or absf(n.y) < 0.5): most = j; best = k
	return best


func _way(part: String, n: Vector3) -> String:
	if not part in CORE: return "limbs"
	var z := (body.chest as RigidBody3D).global_basis.z.dot(-n)
	return "front" if z > 0.55 else ("back" if z < -0.55 else "side")


## Hindret som tryckte åt hållet n
func _against(n: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	for k: String in ["chest", "hips", "head", "board", "thigh_L", "thigh_R"]:
		var p := (body[k] as RigidBody3D).global_position
		var q := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - n * (1.0 if k == "board" else 0.7), 3))
		if q and (not (q.collider as Node).is_in_group("snow")): return q
	return {}


## Kroppen svarar på smällen: hela kroppen studsar och rullar vidare tillsammans, så att inget slits i lederna,
## och sedan är den slapp en stund så att armar och ben hinner efter.
func _slam(h: Dictionary) -> void:
	if tumbling:
		if h.hard == null:
			_dig(h); return
		tumbling = false; energy = 0.0 # tvärstopp
	var legs: bool = h.way == "limbs" and h.hard == null
	var k := smoothstep(t.slam_soft, t.slam_hard, h.power)
	h.size = minf(pow(maxf(inverse_lerp(t.slam_soft * 0.5, t.slam_hard, h.power), 0.0), 0.75), 1.25) * (0.55 if legs else 1.0)
	_from_high(h)
	_mask_limb = maxf(_mask_limb, h.power)
	if not legs: _mask = maxf(_mask, h.power); _quiet = false
	var n: Vector3 = h.n
	if not legs:
		if _kick.is_empty() or _kick.k < k: _kick = {"n": n, "up": minf(h.power * t.slam_bounce, 2.8) * smoothstep(0.05, 0.4, k), "k": k, "hard": h.hard != null, "wait": 0.10}
		_loose = maxf(_loose, k * t.slam_loose)
		if k > 0.75 and rest == 0.0: rest = t.slam_rest * k
	slammed.emit(h)


## Hela kroppens rotation runt en axel genom tyngdpunkten, rad/s
func spin_about(ax: Vector3) -> float:
	var com := _com(); var v := velocity(); var l := 0.0; var i := 0.0
	for k: String in body:
		var b: RigidBody3D = body[k]; var m: float = PARTS[k][0]
		var r := b.global_position - com; r -= ax * r.dot(ax)
		l += m * r.cross(b.linear_velocity - v).dot(ax) + 0.03 * m * b.angular_velocity.dot(ax); i += m * (r.length_squared() + 0.03)
	return l / i


## Hur utspridd vikten är runt axeln, m². Kryper kroppen ihop snurrar den fortare av samma stöt.
func spread(ax: Vector3) -> float:
	var com := _com(); var i := 0.0; var m := 0.0
	for k: String in body:
		var r := (body[k] as RigidBody3D).global_position - com; r -= ax * r.dot(ax)
		i += (PARTS[k][0] as float) * (r.length_squared() + 0.03); m += PARTS[k][0]
	return i / m


## Tomahawk: räknar varven och ser när den är slut. I luften rör vi ingenting, all kraft kommer i nedslagen.
func _tumble(dt: float) -> void:
	_dug += dt
	var v := velocity(); var c := _com(); var n := field.normal(c.x, c.z); var flat := v - n * v.dot(n)
	if flat.length() > 1.0: turns += spin_about(n.cross(flat.normalized())) * dt / TAU
	if v.dot(n) > t.toma_pop * 1.6: push(n * (t.toma_pop * 1.6 - v.dot(n)), Vector3.ZERO) # snö är ingen studsmatta, hur hårt man än landar
	_flat = _flat + dt if c.y - field.height(c.x, c.z) < 0.24 else 0.0 # ligger och glider: den är över
	_out = lerpf(_out, _reach, 1.0 - exp(-7.0 * dt))
	if energy < 0.36 or flat.length() < 6.0 or _down > t.toma_time or _dug > 1.1 and gap < 0.3 or _flat > 0.28: tumbling = false; energy = 0.0


## Ett nedslag: änden som gräver ner sig bromsas av snön. Bromsen verkar där den tar i, så resten av kroppen slungas över.
## Sitter den rakt under tyngdpunkten blir det mycket rotation, ligger kroppen platt blir det nästan ingen: rytmen blir ojämn av sig själv.
func _dig(h: Dictionary) -> void:
	if _dug < 0.16: return
	if _down > 0.5 and turns - _lap < 0.10: # studsar utan att gå runt: då är det bara att glida klart
		tumbling = false; energy = 0.0; _slam(h); return
	_dug = 0.0; _lap = turns
	var n: Vector3 = h.n; var v := velocity(); var flat := v - n * v.dot(n)
	var ax := n.cross(flat.normalized())
	var arm: Vector3 = (h.at as Vector3) - _com()
	var bo := (body.board as RigidBody3D).global_position
	var edge := smoothstep(0.42, 0.18, bo.y - field.height(bo.x, bo.z)) # brädan är nere: kanten hugger, också när kroppen ligger platt
	var high := maxf(clampf(-arm.dot(n) / 0.7, 0.2, 1.0), edge) # rakt på en ände, eller platt på sidan
	var low := clampf(0.7 - (_com().y - field.height(_com().x, _com().z)), 0.0, 0.5)
	var up := (t.toma_pop * energy + 2.2 * low * edge) * lerpf(0.6, 1.0, high) * _rng.randf_range(0.85, 1.12)
	var dv := -flat * t.toma_brake * _rng.randf_range(0.8, 1.25) + n * maxf(0.0, up - v.dot(n))
	# Änden som sitter fast vill stå still, alltså rullar kroppen runt den. Hur mycket den hinner ta efter beror på fästet och på hur hopkrupen kroppen är.
	var now := spin_about(ax); var roll := minf(flat.length() * 0.75, t.toma_max)
	var grip := clampf(high * lerpf(0.55, 0.95, energy) * sqrt(0.22 / maxf(spread(ax), 0.10)) * _rng.randf_range(0.85, 1.12), 0.1, 0.95)
	var dw := ax * maxf(0.0, roll - now) * grip
	_shove(dv, dw, 0.07)
	_reach = _rng.randf_range(0.0, 0.65); _loose = maxf(_loose, 0.45 * energy) # än utfläkt, än hopkrupen
	h.size = (0.25 + 0.80 * energy) * lerpf(0.75, 1.0, minf(high, 1.0)); h.way = "tumble"
	h.size = maxf(h.size, 1.15 * minf((h.power as float) / t.slam_sink, 1.0)) # rakt ner ur ett megahopp väger mer än kraften i rullningen
	_from_high(h)
	energy *= t.toma_keep
	slammed.emit(h)


## En knuff som växer fram och klingar av under dur sekunder, så att den syns som en stöt och inte som ett hopp
func _shove(dv: Vector3, dw: Vector3, dur: float) -> void:
	_shoves.append([dv, dw, dur, 0.0])


func _shove_step(dt: float) -> void:
	for q: Array in _shoves:
		var a := 0.5 - 0.5 * cos(PI * minf(q[3] / q[2], 1.0)); q[3] += dt
		var b := 0.5 - 0.5 * cos(PI * minf(q[3] / q[2], 1.0))
		push((q[0] as Vector3) * (b - a), (q[1] as Vector3) * (b - a))
	_shoves = _shoves.filter(func(q: Array) -> bool: return q[3] < q[2])


## Studsen kommer när bålen har tryckts ihop mot ytan, inte medan den ännu är på väg ner
func _rebound(dt: float) -> void:
	_kick.wait -= dt
	var n: Vector3 = _kick.n
	if _kick.wait > 0.0 and _torso().dot(n) < -0.6: return
	var v := velocity(); var flat := v - n * v.dot(n)
	var turn := Vector3.ZERO
	if not _kick.hard and flat.length() > 1.0:
		var ax := n.cross(flat.normalized())
		turn = ax * maxf(0.0, minf(flat.length() * t.slam_roll, MAX_CORE) * smoothstep(0.05, 0.4, _kick.k) - maxf((body.chest as RigidBody3D).angular_velocity.dot(ax), 0.0))
	_shove(n * maxf(0.0, _kick.up - maxf(v.dot(n), 0.0)), turn, 0.05)
	_kick = {}


## Samma fart och vridning till hela kroppen, som om den vore stel
func push(v: Vector3, w: Vector3) -> void:
	var com := _com()
	for k: String in body:
		var b: RigidBody3D = body[k]
		b.linear_velocity += v + w.cross(b.global_position - com)
		b.angular_velocity += w


func _com() -> Vector3:
	var com := Vector3.ZERO; var m := 0.0
	for k: String in body: com += (body[k] as RigidBody3D).global_position * (PARTS[k][0] as float); m += PARTS[k][0]
	return com / m


func bone(n: String, f: float) -> Transform3D:
	return (prev[n] as Transform3D).interpolate_with(cur[n], f)


## Läget relativt brädan, mellan två fysiksteg. Vinkeln mot brädan blandas, inte vinkeln i världen:
## då håller sig lederna inom gränsen även när hela kroppen snurrar fort.
func rel(n: String, f: float) -> Transform3D:
	return ((prev.board as Transform3D).affine_inverse() * (prev[n] as Transform3D)).interpolate_with((cur.board as Transform3D).affine_inverse() * (cur[n] as Transform3D), f)


## Vristens läge i fysiken, i brädans rum
func ankle(s: String, f: float) -> Vector3:
	return rel("shin_" + s, f) * (_anchor["ankle_" + s][1] as Vector3)


## Hur långt vristerna har glidit från bindningarna i fysiken, i brädans rum
func slack(f: float) -> Vector3:
	var o := Vector3.ZERO
	for s: String in ["L", "R"]:
		o += ankle(s, f) - (_anchor["ankle_" + s][0] as Vector3)
	return o * 0.5


func center() -> Vector3:
	return (body.hips as RigidBody3D).global_position


func velocity() -> Vector3:
	var v := Vector3.ZERO; var m := 0.0
	for n: String in body:
		var b: RigidBody3D = body[n]
		v += b.linear_velocity * b.mass; m += b.mass
	return v / m


## Ben från höft till bindning med knäet åt det håll fysiken har det. Ger lårets och smalbenets vinklar,
## alltid med gångjärnet rätt: knäet kan bara böjas åt ett håll.
static func leg(hip: Vector3, foot: Vector3, thigh: Basis, l1: float, l2: float) -> Array[Quaternion]:
	var d := foot - hip
	var l := clampf(d.length(), sqrt(l1 * l1 + l2 * l2 + 2.0 * l1 * l2 * cos(deg_to_rad(140.0))), (l1 + l2) * 0.9995)
	var dn := d.normalized()
	var pole := thigh.z.normalized() + thigh.y.normalized() * 0.05
	pole = (pole - dn * pole.dot(dn)).normalized()
	var c := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	var y1 := (dn * c + pole * sqrt(1.0 - c * c)).normalized()
	var y2 := (dn * l - y1 * l1).normalized()
	var x := pole.cross(dn).normalized() * -1.0
	return [Basis(x, y1, x.cross(y1)).get_rotation_quaternion(), Basis(x, y2, x.cross(y2)).get_rotation_quaternion()]
