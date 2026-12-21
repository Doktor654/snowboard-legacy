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


func setup(pts: PackedVector3Array, k: Kind, half_w: float, rail_id: String) -> void:
	points = pts; kind = k; half_width = half_w; id = rail_id
	_cum.clear(); length = 0.0
	for i in pts.size():
		if i > 0:
			length += pts[i].distance_to(pts[i - 1])
		_cum.append(length)


func at(d: float) -> Vector3:
	var i := _seg(d)
	return points[i].lerp(points[i + 1], clampf((d - _cum[i]) / (_cum[i + 1] - _cum[i]), 0.0, 1.0))


## Riktning, mjukt rundad vid knäckar
func tangent(d: float) -> Vector3:
	return (at(minf(d + 0.35, length)) - at(maxf(d - 0.35, 0.0))).normalized()


func _seg(d: float) -> int:
	for i in range(1, points.size() - 1):
		if d < _cum[i]:
			return i - 1
	return points.size() - 2


## Närmaste avstånd längs linjen, mätt i planet
func closest(p: Vector3) -> float:
	var best := 0.0
	var bd := INF
	for i in points.size() - 1:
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
	if absf(p.z - points[0].z) > length + 3.0:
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


## Svag dragning i sidled mot railen när man är på väg att landa på den
func magnet(p: Vector3, v: Vector3) -> Vector3:
	if absf(p.z - points[0].z) > length + 12.0:
		return Vector3.ZERO
	var d := closest(p)
	var tg := tangent(d)
	var q := at(d)
	var off := q - p
	if p.y < q.y - 0.3 or p.y > q.y + 2.5:
		return Vector3.ZERO
	var along := Vector3(tg.x, 0, tg.z).normalized()
	off.y = 0
	var ahead := off.dot(along) * signf(v.dot(along))
	if ahead < -0.5 or ahead > 6.0 or absf(Vector3(v.x, 0, v.z).normalized().dot(along)) < 0.8:
		return Vector3.ZERO
	var lat := off - along * off.dot(along)
	if lat.length() > 1.3 or lat.length() < 0.02:
		return Vector3.ZERO
	var side := lat.normalized()
	return side * clampf(lat.length() * 3.0 - v.dot(side) * 0.8, -1.0, 1.0)
