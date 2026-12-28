class_name GrindRail
extends Node3D
## Ett rail eller en box: en linje av punkter att grinda på.

enum Kind {RAIL, BOX}

var points := PackedVector3Array()
var kind := Kind.RAIL
var half_width := 0.05
var id := ""
var length := 0.0
var _cum := PackedFloat32Array()
var _z := Vector2.ZERO ## Lägsta och högsta z, från nederänden till starten
var _many := false ## Många korta bitar rakt nedför: då letas biten upp i stället för att alla gås igenom


func setup(pts: PackedVector3Array, k: Kind, half_w: float, rail_id: String) -> void:
	points = pts; kind = k; half_width = half_w; id = rail_id
	_cum.clear(); length = 0.0; _z = Vector2(pts[0].z, pts[0].z); _many = pts.size() > 8
	for i in pts.size():
		if i > 0:
			length += pts[i].distance_to(pts[i - 1])
			if pts[i].z >= pts[i - 1].z: _many = false
		_z = Vector2(minf(_z.x, pts[i].z), maxf(_z.y, pts[i].z))
		_cum.append(length)


func at(d: float) -> Vector3:
	var i := _seg(d)
	return points[i].lerp(points[i + 1], clampf((d - _cum[i]) / (_cum[i + 1] - _cum[i]), 0.0, 1.0))


## Riktning, mjukt rundad vid knäckar
func tangent(d: float) -> Vector3:
	d = clampf(d, 0.0, length) # i över 40 m/s hinner man förbi änden på ett steg
	return (at(minf(d + 0.35, length)) - at(maxf(d - 0.35, 0.0))).normalized()


func _seg(d: float) -> int:
	if _many: return clampi(_cum.bsearch(d, false) - 1, 0, points.size() - 2)
	for i in range(1, points.size() - 1):
		if d < _cum[i]:
			return i - 1
	return points.size() - 2


## Närmaste avstånd längs linjen, mätt i planet
func closest(p: Vector3) -> float:
	var best := 0.0
	var bd := INF
	var from := 0; var to := points.size() - 1
	if _many:
		var lo := 0; var hi := to - 1
		while lo < hi:
			var m := (lo + hi + 1) / 2
			if p.z <= points[m].z: lo = m
			else: hi = m - 1
		from = maxi(lo - 1, 0); to = mini(lo + 2, to)
	for i in range(from, to):
		var a := points[i]; var b := points[i + 1]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var u := clampf(Vector2(p.x - a.x, p.z - a.z).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q := a.lerp(b, u)
		var d := Vector2(p.x - q.x, p.z - q.z).length_squared()
		if d < bd:
			bd = d
			best = lerpf(_cum[i], _cum[i + 1], u)
	return best


func can_snap(p: Vector3, v: Vector3, side: float, up: float) -> bool:
	if absf(p.z - points[0].z) > length + 3.0 or (_many and p.z > _z.y + 3.0):
		return false
	var d := closest(p)
	var dir := signf(v.dot(tangent(d)))
	if (dir > 0.0 and d > length - 0.4) or (dir < 0.0 and d < 0.4):
		return false
	var q := at(d)
	var flat := Vector2(p.x - q.x, p.z - q.z).length()
	if flat > side * 0.6 + half_width or p.y > q.y + 0.12 or p.y < q.y - up:
		return false
	var hv := Vector2(v.x, v.z)
	var tg := tangent(d)
	return hv.length() > 1.5 and absf(hv.normalized().dot(Vector2(tg.x, tg.z).normalized())) > 0.6


## Hjälp i sidled, bara om man redan är på väg att landa nära railen. Räknar ut var man
## hamnar i railens höjd och rättar det felet. Den som korsar ett rail på snedden lämnas i fred.
func magnet(p: Vector3, v: Vector3, g: float, reach: float, max_acc: float) -> Vector3:
	if absf(p.z - points[0].z) > length + 12.0 or (_many and p.z > _z.y + 30.0):
		return Vector3.ZERO
	var d := closest(p)
	var tg := tangent(d)
	var q := at(d)
	if p.y < q.y - 0.3 or p.y > q.y + 2.5:
		return Vector3.ZERO
	var along := Vector3(tg.x, 0, tg.z).normalized()
	var flat := Vector3(v.x, 0, v.z)
	if flat.length() < 1.5 or absf(flat.normalized().dot(along)) < 0.8:
		return Vector3.ZERO
	var off := q - p
	off.y = 0
	var ahead := off.dot(along) * signf(v.dot(along))
	var va := absf(flat.dot(along))
	var climb := v.y - va * tg.y * signf(v.dot(along)) # fall mätt mot railens lutning
	var h := maxf(p.y - q.y, 0.0)
	var time := maxf((climb + sqrt(climb * climb + 2.0 * g * h)) / g, 0.08)
	if ahead > va * time + 0.3 or ahead < -0.5:
		return Vector3.ZERO
	var side := along.cross(Vector3.UP)
	var miss := off.dot(side) - flat.dot(side) * time
	if absf(miss) > reach or absf(miss) < 0.02:
		return Vector3.ZERO
	var aim := smoothstep(0.87, 0.97, absf(flat.normalized().dot(along))) # snett in: ingen hjälp alls
	return side * clampf(2.0 * miss / (time * time), -max_acc, max_acc) * aim
