class_name Ragdoll
extends RefCounted
## Liten verlet-ragdoll. Fötterna sitter fast i brädan, precis som på riktigt.

enum {PELVIS, CHEST, HEAD, SH_L, SH_R, EL_L, EL_R, HA_L, HA_R, KN_L, KN_R, FT_L, FT_R, B_NOSE, B_TAIL, B_TOE, B_UP, COUNT}
const RADIUS: Array[float] = [0.16, 0.15, 0.13, 0.09, 0.09, 0.07, 0.07, 0.05, 0.05, 0.08, 0.08, 0.1, 0.1, 0.02, 0.02, 0.02, 0.02]
const BOARD: Array[int] = [FT_L, FT_R, B_NOSE, B_TAIL, B_TOE, B_UP]
const TORSO: Array[int] = [PELVIS, CHEST, SH_L, SH_R]

var p := PackedVector3Array()
var o := PackedVector3Array()
var view := PackedVector3Array() ## Mellan två steg: det som ritas
var _last := PackedVector3Array()
var _links: Array = [] ## [a, b, längd, bara minsta avstånd]
var _acc := 0.0
var active := false


func start(points: PackedVector3Array, vel: Vector3, spin: Vector3) -> void:
	p = points.duplicate()
	o = points.duplicate()
	_last = points.duplicate()
	view = points.duplicate()
	var c := p[PELVIS]
	for i in COUNT:
		o[i] = p[i] - (vel + spin.cross(p[i] - c)) / 120.0
	_links.clear()
	for g: Array in [BOARD, TORSO]:
		for a in g.size():
			for b in range(a + 1, g.size()):
				_link(g[a], g[b])
	for l: Array in [[CHEST, HEAD], [SH_L, HEAD], [SH_R, HEAD], [SH_L, EL_L], [EL_L, HA_L], [SH_R, EL_R], [EL_R, HA_R],
			[PELVIS, KN_L], [KN_L, FT_L], [PELVIS, KN_R], [KN_R, FT_R]]:
		_link(l[0], l[1])
	for l: Array in [[PELVIS, FT_L, 0.34], [PELVIS, FT_R, 0.34], [HEAD, FT_L, 0.5], [HEAD, FT_R, 0.5], [CHEST, KN_L, 0.25], [CHEST, KN_R, 0.25],
			[HA_L, CHEST, 0.2], [HA_R, CHEST, 0.2], [HEAD, PELVIS, 0.55], [KN_L, KN_R, 0.2]]:
		_links.append([l[0], l[1], l[2], true])
	_acc = 0.0
	active = true


func _link(a: int, b: int) -> void:
	_links.append([a, b, p[a].distance_to(p[b]), false])


func update(dt: float, field: SnowField, anchor: Vector3) -> void:
	_acc = minf(_acc + dt, 0.1)
	while _acc >= 1.0 / 120.0:
		_acc -= 1.0 / 120.0
		_last = p.duplicate()
		_tick(field, anchor)
	var f := _acc * 120.0
	for i in COUNT:
		view[i] = _last[i].lerp(p[i], f)


func _tick(field: SnowField, anchor: Vector3) -> void:
	const D := 1.0 / 120.0
	var pull := anchor - p[PELVIS]
	pull.y = 0
	pull = pull.limit_length(1.5) * 14.0
	for i in COUNT:
		var v := (p[i] - o[i]) * 0.998
		o[i] = p[i]
		p[i] += v + (Vector3(0, -12.0, 0) + pull) * D * D
	for it in 6:
		for l: Array in _links:
			var a: int = l[0]; var b: int = l[1]
			var d := p[b] - p[a]
			var n := d.length()
			if n < 1e-5 or (l[3] and n > l[2]):
				continue
			var c := d * ((n - (l[2] as float)) / n * 0.5)
			p[a] += c; p[b] -= c
	for i in COUNT:
		var y := field.height(p[i].x, p[i].z) + RADIUS[i] * 0.8
		if p[i].y < y:
			var v := p[i] - o[i]
			p[i].y = y
			v.y = maxf(v.y, 0.0) if v.y > 0.0 else -v.y * 0.12
			v.x *= 0.955; v.z *= 0.955 # snön bromsar
			o[i] = p[i] - v


func board_xform() -> Transform3D:
	var f := (view[B_NOSE] - view[B_TAIL]).normalized()
	var right := (view[B_TOE] - (view[B_NOSE] + view[B_TAIL]) * 0.5).normalized()
	var up := right.cross(f).normalized()
	right = f.cross(up).normalized()
	return Transform3D(Basis(right, up, -f), (view[B_NOSE] + view[B_TAIL]) * 0.5)
