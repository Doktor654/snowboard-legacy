class_name JointLimits
extends RefCounted
## Kroppens leder: vad en människa klarar. Används av ragdollen, av bilden och av testerna.
## Benens axlar: y längs benet, z framåt (knän och armbågar: dit leden pekar), x = gångjärnet.

## förälder, barn, sort, [gränser i grader]
## hinge: böj från, böj till, tillåtet skevt. cone: sväng runt mitten, vridning runt benet.
const JOINTS := {
	"spine": ["hips", "chest", "cone", [42.0, 45.0]],
	"neck": ["chest", "head", "cone", [48.0, 68.0]],
	"shoulder_L": ["chest", "uarm_L", "cone", [88.0, 80.0]],
	"shoulder_R": ["chest", "uarm_R", "cone", [88.0, 80.0]],
	"elbow_L": ["uarm_L", "farm_L", "hinge", [0.0, 145.0, 12.0]],
	"elbow_R": ["uarm_R", "farm_R", "hinge", [0.0, 145.0, 12.0]],
	"hip_L": ["hips", "thigh_L", "cone", [68.0, 50.0]],
	"hip_R": ["hips", "thigh_R", "cone", [68.0, 50.0]],
	"knee_L": ["thigh_L", "shin_L", "hinge", [0.0, 142.0, 14.0]],
	"knee_R": ["thigh_R", "shin_R", "hinge", [0.0, 142.0, 14.0]],
	"ankle_L": ["board", "shin_L", "cone", [44.0, 38.0]],
	"ankle_R": ["board", "shin_R", "cone", [44.0, 38.0]],
}

## Mitten av varje kona, relativt föräldern
static var centers := {}


static func setup(rest: Dictionary) -> void:
	centers.clear()
	for n: String in JOINTS:
		var j: Array = JOINTS[n]
		var rel: Quaternion = ((rest[j[0]] as Quaternion).inverse() * (rest[j[1]] as Quaternion)).normalized()
		match n.get_slice("_", 0):
			"spine": rel = Quaternion(Vector3.RIGHT, deg_to_rad(17)) * rel
			"neck": rel = Quaternion(Vector3.RIGHT, deg_to_rad(4)) * rel
			"hip": rel = Quaternion(Vector3.RIGHT, deg_to_rad(-55)) * rel
			"shoulder":
				var d := rel * Vector3.UP
				rel = Quaternion(d, Vector3(signf(d.x) * 0.62, -0.42, 0.66).normalized()) * rel
			"elbow", "knee": rel = Quaternion.IDENTITY
		centers[n] = rel


## Hinge: [böjning, skevhet]. Cone: [sväng, vridning]. Allt i grader.
static func measure(n: String, parent: Quaternion, child: Quaternion) -> Vector2:
	var d := ((centers[n] as Quaternion).inverse() * parent.inverse() * child).normalized()
	if d.w < 0.0:
		d = -d
	if JOINTS[n][2] == "hinge":
		var a := 2.0 * atan2(d.x, d.w)
		var rest := (Quaternion(Vector3.RIGHT, a).inverse() * d).normalized()
		return Vector2(-rad_to_deg(wrapf(a, -PI, PI)), rad_to_deg(2.0 * acos(clampf(absf(rest.w), 0.0, 1.0))))
	var t := 2.0 * atan2(d.y, d.w)
	var sw := (d * Quaternion(Vector3.UP, t).inverse()).normalized()
	return Vector2(rad_to_deg(2.0 * acos(clampf(absf(sw.w), 0.0, 1.0))), absf(rad_to_deg(wrapf(t, -PI, PI))))


## Grader utanför gränsen, 0 = inom
static func excess(n: String, parent: Quaternion, child: Quaternion) -> float:
	var m := measure(n, parent, child)
	var l: Array = JOINTS[n][3]
	if JOINTS[n][2] == "hinge":
		return maxf(maxf(l[0] - m.x, m.x - l[1]), maxf(0.0, m.y - l[2]))
	return maxf(0.0, maxf(m.x - l[0], m.y - l[1]))


## Närmaste vinkel inom gränsen
static func clamped(n: String, parent: Quaternion, child: Quaternion) -> Quaternion:
	if excess(n, parent, child) <= 0.0:
		return child
	var c: Quaternion = centers[n]
	var d := (c.inverse() * parent.inverse() * child).normalized()
	if d.w < 0.0:
		d = -d
	var l: Array = JOINTS[n][3]
	if JOINTS[n][2] == "hinge":
		var a := 2.0 * atan2(d.x, d.w)
		var off := (Quaternion(Vector3.RIGHT, a).inverse() * d).normalized()
		a = -clampf(-wrapf(a, -PI, PI), deg_to_rad(l[0]), deg_to_rad(l[1]))
		return (parent * c * Quaternion(Vector3.RIGHT, a) * _limit(off, deg_to_rad(l[2]))).normalized()
	var t := wrapf(2.0 * atan2(d.y, d.w), -PI, PI)
	var sw := (d * Quaternion(Vector3.UP, t).inverse()).normalized()
	t = clampf(t, -deg_to_rad(l[1]), deg_to_rad(l[1]))
	return (parent * c * _limit(sw, deg_to_rad(l[0])) * Quaternion(Vector3.UP, t)).normalized()


static func _limit(q: Quaternion, a: float) -> Quaternion:
	if q.w < 0.0:
		q = -q
	var ang := q.get_angle()
	return q if ang <= a or ang < 1e-5 else Quaternion(q.get_axis().normalized(), a)
