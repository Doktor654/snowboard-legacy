class_name RobeCloth
extends RefCounted
## Badrockens skört och skärpets ändar: nio kedjor runt höften med två leder var, plus två ändar fram.
## Varje kedja siktar dit tyget hänger av sig självt (framtill följer det låret), släpar efter lite och trycks sedan
## ut ur lår och smalben. Räknas i skelettets rum och bara när rocken är på.

const FOLLOW: Array[float] = [1.0, 1.0, 0.86, 0.34, 0.0, 0.34, 0.86, 1.0, 1.0, 0.40, 0.40] ## hur mycket kedjan följer låret
const FALL: Array[Vector2] = [Vector2(0.0, 0.42), Vector2(0.0, 0.42), Vector2(0.05, 0.25), Vector2(0.30, 0.60), Vector2(0.45, 0.70), Vector2(0.30, 0.60), Vector2(0.05, 0.25), Vector2(0.0, 0.42), Vector2(0.0, 0.42), Vector2(0.6, 0.9), Vector2(0.6, 0.9)] ## hur mycket det dras mot marken
const SEAT: Array[float] = [0.0, 0.0, 0.0, 0.040, 0.050, 0.040, 0.0, 0.0, 0.0, 0.0, 0.0] ## baken trycker ut tyget när höften böjs
const FLOOR := 0.17 ## så högt över brädan stannar fållen
const THIGH_R := Vector2(0.128, 0.122) ## lår med byxa och rock: vid höften och vid knät
const SHIN_R := Vector2(0.120, 0.112)
const ENDS := 9 ## härifrån är det skärpets ändar

var _v: RiderVisual
var _n := 0
var _bone: Array[PackedInt32Array] = []
var _p0 := PackedVector3Array() ## fästet i höftens rum
var _in_hip: Array[PackedVector3Array] = [] ## ledernas viloläge i höftens rum och i lårets
var _in_leg: Array[PackedVector3Array] = []
var _dir: Array[PackedVector3Array] = [] ## ledernas riktning i vila
var _len: Array[PackedFloat32Array] = []
var _rest: Array = [] ## ledernas vilolägen (Basis)
var _gap: Array[PackedFloat32Array] = [] ## avstånd till nästa kedja
var _p: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var _s: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()] ## fart
var _hip_inv := Quaternion.IDENTITY
var _leg_inv := {}
var _root := Transform3D.IDENTITY
var _last := Transform3D.IDENTITY
var _vel := Vector3.ZERO
var _felt := Vector3.DOWN
var _fresh := true
var _t := 0.0
var _wind := 0.1
var _loose := false ## ramlar: då är inte brädan under fötterna


func _init(v: RiderVisual) -> void:
	_v = v
	var sk := v.skel
	_root = sk.get_bone_global_rest(v._b["root"]).affine_inverse()
	var hip := sk.get_bone_global_rest(v._b["hips"])
	_hip_inv = hip.basis.get_rotation_quaternion().inverse()
	for s in RiderVisual.SIDES: _leg_inv[s] = sk.get_bone_global_rest(v._b["thigh_" + s]).basis.get_rotation_quaternion().inverse()
	var names: Array[String] = []
	for c in ENDS: names.append("kjol_%d" % c)
	for c in 2: names.append("skarp_%d" % c)
	_n = names.size()
	for n in names:
		var b := PackedInt32Array(); var d := PackedVector3Array(); var l := PackedFloat32Array(); var r: Array[Basis] = []
		for j in 2:
			var i: int = v._b["%s_%d" % [n, j]]
			var g := sk.get_bone_global_rest(i); b.append(i); r.append(g.basis); d.append(g.basis.y.normalized())
		var a := sk.get_bone_global_rest(b[0]).origin; var m := sk.get_bone_global_rest(b[1]).origin
		l.append(a.distance_to(m)); l.append(float(RobeCloth.TAIL[_bone.size()]))
		_p0.append(hip.affine_inverse() * a)
		_bone.append(b); _dir.append(d); _len.append(l); _rest.append(r)
	for j in 2:
		var g := PackedFloat32Array(); var ih := PackedVector3Array(); var il := PackedVector3Array()
		for c in _n:
			_p[j].append(Vector3.ZERO); _s[j].append(Vector3.ZERO)
			var e := c + 1 if c < ENDS - 1 else c
			g.append(_rest_at(c, j).distance_to(_rest_at(e, j)) * 1.35)
			var leg := sk.get_bone_global_rest(v._b["thigh_" + RiderVisual.SIDES[_side(c)]])
			ih.append(hip.affine_inverse() * _rest_at(c, j)); il.append(leg.affine_inverse() * _rest_at(c, j))
		_gap.append(g); _in_hip.append(ih); _in_leg.append(il)


## Nedre ledens längd. Benens längd finns inte kvar i den importerade modellen, så den står här (robe.py skriver ut dem).
const TAIL: Array[float] = [0.21, 0.21, 0.21, 0.21, 0.21, 0.21, 0.21, 0.21, 0.21, 0.15, 0.13]


static func _side(c: int) -> int:
	return 0 if c < 4 or c == ENDS else 1


func _rest_at(c: int, j: int) -> Vector3:
	var a := _v.skel.get_bone_global_rest(_bone[c][1]).origin
	return a if j == 0 else a + _dir[c][1] * _len[c][1]


## Räknar fram läget direkt nästa gång, utan att det svänger in
func reset() -> void:
	_fresh = true


var _sag := false ## hängbyxan buktar mer i knät


func step(dt: float) -> void:
	_sag = _v.parts.has("sag") and _v.parts.sag.visible # spöket har bara de delar som syns
	var r := _v.rider
	var x := _v.global_transform
	_t += dt
	var jump := x.origin.distance_squared_to(_last.origin) > 9.0
	var still := not _v.is_processing()
	if r and not still and not jump and dt > 0.0001:
		var acc := ((r.velocity - _vel) / dt).limit_length(30.0)
		_felt = _felt.lerp((Vector3.DOWN * 9.8 - acc - r.velocity * 0.16) / 9.8, 1.0 - exp(-14.0 * dt)).limit_length(2.2)
	elif r == null or still: _felt = Vector3.DOWN
	_loose = r != null and v_rag()
	if r: _vel = r.velocity; _wind = clampf(r.speed() / 14.0, 0.1, 1.6)
	var turn := (x.basis.inverse() * _last.basis).get_rotation_quaternion() if not _fresh and not jump else Quaternion.IDENTITY
	_last = x
	if _fresh or still or jump:
		_fresh = false
		for i in 24: _solve(1.0 / 30.0, Quaternion.IDENTITY, i == 0)
	else: _solve(minf(dt, 0.033), turn, false)
	_put()


var _q: Array[Quaternion] = []

func _solve(dt: float, turn: Quaternion, snap: bool) -> void:
	var b := _v._b
	var hip := _v._global(b["hips"])
	var hq := hip.basis.get_rotation_quaternion() * _hip_inv
	var th: Array[Vector3] = []; var kn: Array[Vector3] = []; var an: Array[Vector3] = []; var tq: Array[Quaternion] = []; var tx: Array[Transform3D] = []
	for s in RiderVisual.SIDES:
		var t := _v._global(b["thigh_" + s]); var k := _v._global(b["shin_" + s])
		tx.append(t); th.append(t.origin); kn.append(k.origin); an.append(k.origin + k.basis.y.normalized() * RiderVisual.SHIN)
		tq.append(t.basis.get_rotation_quaternion() * (_leg_inv[s] as Quaternion))
	var down := _v.global_transform.basis.inverse() * _felt
	var drag := exp(-9.0 * dt)
	var bend: Array[float] = [] # 0 = rakt ben, 1 = låret rakt fram
	for k in 2: bend.append(clampf(1.0 - (hq.inverse() * tq[k] * Vector3.DOWN).dot(Vector3.DOWN), 0.0, 1.0))
	_q.resize(_n)
	for c in _n:
		var side := _side(c)
		var q := hq.slerp(tq[side], FOLLOW[c]) if FOLLOW[c] > 0.0 else hq
		_q[c] = q
		var a := hip * _p0[c]
		var end := c >= ENDS
		var from := a; var gone := a
		var seat := SEAT[c] * (bend[side] if c != 4 else maxf(bend[0], bend[1]))
		for j in 2:
			var aim := (hip * _in_hip[j][c]).lerp(tx[side] * _in_leg[j][c], FOLLOW[c]) + hq * Vector3(-seat, 0, 0)
			var l := maxf((aim - gone).length(), _len[c][j] * 0.6)
			var d := ((aim - gone) / l + down * FALL[c][j]).normalized()
			if end: d = (d + Vector3(0, 0, 0.10 * sin(_t * (3.1 + c * 0.7) + j) * _wind)).normalized(); l = _len[c][j]
			gone = aim
			var goal := from + d * l
			var p := _p[j][c]
			if snap: p = goal; _s[j][c] = Vector3.ZERO
			else:
				var o := p
				p = p.lerp(hip.origin + turn * (p - hip.origin), 0.30)
				var v := (_s[j][c] + (goal - p) * (170.0 if not end else 90.0) * dt) * drag
				p += v * dt
				p = from + (p - from).normalized() * l
				_s[j][c] = ((p - o) / dt).limit_length(4.0)
			_p[j][c] = p
			from = p
	for j in 2: # tyget håller ihop i sidled
		for c in ENDS - 1:
			var e := _p[j][c + 1] - _p[j][c]; var l := e.length(); var over := l - _gap[j][c]
			if over > 0.0:
				e *= 0.5 * over / l; _p[j][c] += e; _p[j][c + 1] -= e
	for c in _n: # ut ur benen
		var a := hip * _p0[c]; var add := (0.050 if _sag else 0.022) if c >= ENDS else 0.0
		for side in 2:
			if side != _side(c) and c != 4 and c < ENDS: continue
			var m := _out((a + _p[0][c]) * 0.5, th[side], kn[side], THIGH_R, add)
			var p := _p[0][c] + m * 1.4
			p += _out(p, th[side], kn[side], THIGH_R, add)
			var e := _p[1][c]
			m = _out((p + e) * 0.5, th[side], kn[side], THIGH_R, add); p += m; e += m
			e += _out(e, th[side], kn[side], THIGH_R, add)
			e += _out(e, kn[side], an[side], SHIN_R, add)
			_p[0][c] = p; _p[1][c] = e
		if not _loose: _p[1][c].y = maxf(_p[1][c].y, FLOOR) # brädan ligger på y = 0


## Så långt måste punkten flyttas för att komma ut ur ett ben
static func _out(p: Vector3, a: Vector3, b: Vector3, r: Vector2, add: float) -> Vector3:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var d := p - a - ab * t
	var l := d.length()
	var over := lerpf(r.x, r.y, t) + add - l
	return d * (over / maxf(l, 0.001)) if over > 0.0 else Vector3.ZERO


func _put() -> void:
	var hip := _v._global(_v._b["hips"])
	for c in _n:
		var a := hip * _p0[c]
		for j in 2:
			var d := (_p[j][c] - a).normalized()
			var q := Quaternion(_q[c] * _dir[c][j], d) if (_q[c] * _dir[c][j]).dot(d) > -0.999 else Quaternion.IDENTITY
			var g := _root * Transform3D(Basis(q * _q[c]) * (_rest[c][j] as Basis), a)
			_v.skel.set_bone_pose_position(_bone[c][j], g.origin)
			_v.skel.set_bone_pose_rotation(_bone[c][j], g.basis.get_rotation_quaternion())
			a = _p[j][c]


func v_rag() -> bool:
	return _v._rag != null and _v._rag.active
