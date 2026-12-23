class_name Ragdoll
extends Node3D
## Ragdoll av tolv stela kroppsdelar i fysikmotorn. Leder med gränser ur JointLimits,
## dämpning i varje led, lite muskelspänning och kollision mellan kroppsdelar.
## Ligger alltid i världen men är fryst och utan kollision när den inte används.

const BONES: Array[String] = ["hips", "chest", "head", "uarm_L", "uarm_R", "farm_L", "farm_R", "thigh_L", "thigh_R", "shin_L", "shin_R"]
const LAYER := 4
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
const MAX_CORE := 8.5 ## bålen är tung och välter långsammare

var active := false
var time := 0.0
var body := {} ## namn -> RigidBody3D
var cur := {} ## benens läge i världen, senaste steget
var prev := {}
var field: SnowField
var _anchor := {} ## led -> [punkt i föräldern, punkt i barnet], i benens rum
var _lift := 0.0
var _tumble := Vector3.ZERO
var _seed := 0.0


## rest: benens viloläge i brädans rum (Transform3D), foot: fotledernas punkter i brädans rum
func build(rest: Dictionary, spine_at: Vector3, neck_at: Vector3, foot: Dictionary, f: SnowField) -> void:
	field = f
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
	var at := {"spine": spine_at, "neck": neck_at, "shoulder_L": rest.uarm_L.origin, "shoulder_R": rest.uarm_R.origin, "elbow_L": rest.farm_L.origin,
		"elbow_R": rest.farm_R.origin, "hip_L": rest.thigh_L.origin, "hip_R": rest.thigh_R.origin, "knee_L": rest.shin_L.origin, "knee_R": rest.shin_R.origin}
	for j: String in JointLimits.JOINTS:
		var d: Array = JointLimits.JOINTS[j]
		if d[0] == "board":
			_anchor[j] = [foot[j.right(1)], (rest[d[1]] as Transform3D).affine_inverse() * (foot[j.right(1)] as Vector3)]
		else:
			_anchor[j] = [(rest[d[0]] as Transform3D).affine_inverse() * (at[j] as Vector3), (rest[d[1]] as Transform3D).affine_inverse() * (at[j] as Vector3)]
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


## pose: benens läge i världen. vel: åkarens fart, spin: rotation,
func start(pose: Dictionary, vel: Vector3, spin: Vector3, tumble: Vector3, wall := Plane()) -> void:
	cur = _legal(pose)
	if wall.normal != Vector3.ZERO: # armar och bräda kan sticka in i väggen: börja precis utanför, annars skjuts kroppen iväg
		var into := 0.0
		for n: String in body:
			var x: Transform3D = (cur[n] as Transform3D) * _off(n)
			for end: Vector3 in [Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)] if n == "board" else [Vector3(0, PARTS[n][3] * 0.5, 0), Vector3(0, PARTS[n][3] * -0.5, 0)]:
				into = maxf(into, 0.06 - wall.distance_to(x * end))
		for n: String in cur:
			cur[n] = Transform3D((cur[n] as Transform3D).basis, (cur[n] as Transform3D).origin + wall.normal * minf(into, 1.0))
	_lift = maxf(vel.y, 0.0) + 1.5 + 0.25 * vel.length()
	prev = cur.duplicate()
	time = 0.0
	_tumble = tumble
	_seed = randf() * 10.0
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
	active = true
	set_physics_process(true)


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
	var rise := lerpf(_lift, 2.0, clampf(time / 1.2, 0.0, 1.0)) # ingen krasch kastar upp kroppen högre än farten räcker till
	var deep := 0.0
	for n: String in body:
		var b: RigidBody3D = body[n]
		cur[n] = b.global_transform * _off(n).affine_inverse()
		var p := b.global_position
		var h := p.y - field.height(p.x, p.z)
		var top := MAX_CORE if n == "hips" or n == "chest" else MAX_SPIN
		if b.angular_velocity.length() > top: # ingen kroppsdel piskar runt fortare än i verkligheten
			b.angular_velocity = b.angular_velocity.limit_length(top)
		if h > 0.3 and b.linear_velocity.y > rise:
			b.linear_velocity.y = rise
		deep = minf(deep, h)
		if h < 0.0: # skyddsnät: tryck upp ur snön med fart, utan att slita i lederna
			var up := field.normal(p.x, p.z) # räknat mot backen, inte mot lodlinjen
			b.linear_velocity += up * maxf(0.0, minf(-h * 25.0, 3.0) - b.linear_velocity.dot(up))
		if n == "board" or h < 0.6: # möt snön i ytan, inte ett steg för sent
			var nrm := field.normal(p.x, p.z)
			var into := h * nrm.y + b.linear_velocity.dot(nrm) * dt
			if into < 0.0:
				b.linear_velocity -= nrm * (into / dt)
		elif h < 0.24: # lös snö bromsar det som plöjer i den
			b.apply_central_force(-b.linear_velocity * b.mass * (0.35 if n == "board" else 1.5))
	if deep < -0.12: # hela kroppen lyfts tillsammans
		for n: String in body:
			(body[n] as RigidBody3D).global_position.y += -deep
	# muskler: dämpa varje led och håll emot lite mot ett skyddande läge
	var tone := lerpf(1.0, 0.45, clampf(time / 0.8, 0.0, 1.0))
	for j: String in JointLimits.JOINTS:
		var d: Array = JointLimits.JOINTS[j]
		var a: RigidBody3D = body[d[0]]; var c: RigidBody3D = body[d[1]]
		var k: Array = TONE[j.get_slice("_", 0)]
		var tq := (a.angular_velocity - c.angular_velocity) * (k[0] as float)
		var goal: Quaternion = JointLimits.centers[j]
		if d[2] == "hinge":
			goal = Quaternion(Vector3.RIGHT, -deg_to_rad(62.0))
		var e := (a.global_basis.get_rotation_quaternion() * goal * c.global_basis.get_rotation_quaternion().inverse()).normalized()
		if e.w < 0.0:
			e = -e
		tq += Vector3(e.x, e.y, e.z) * 2.0 * (k[1] as float) * tone
		c.apply_torque(tq); a.apply_torque(-tq)
	if time < 0.28: # kanten hugger: överkroppen fortsätter framåt, men mjukt och över tid
		var w := sin(time / 0.28 * PI)
		(body.chest as RigidBody3D).apply_torque(_tumble * w); (body.hips as RigidBody3D).apply_torque(_tumble * w * 0.6)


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
