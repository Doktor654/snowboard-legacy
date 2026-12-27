class_name RivalManner
extends RefCounted
## Hur var och en av de andra för sig: hållning och armar i farten, och gester när de står still eller säger något.
## Läggs ovanpå posen i RiderVisual, bara i bilden: fysiken, hjärnan och poängen märker inget.
##
## Händerna anges från bröstkorgen: (ut åt sidan, upp, framåt bröstet), i meter till handleden.
## Rad: [plats, åt vilket håll fingrarna pekar, åt vilket håll handflatan vänds, åt vilket håll armbågen pekar, knuten 0..1].
## Slutar namnet på > räknas "ut åt sidan" mot främre foten för båda händerna.

const HANDS := {
	"pocket": [Vector3(0.23, -0.27, 0.05), Vector3(-0.15, -1.0, 0.25), Vector3(-1.0, 0.0, 0.1), Vector3(0.75, 0.0, -0.8), 0.5],
	"hip": [Vector3(0.25, -0.20, 0.03), Vector3(-0.55, -0.35, 0.75), Vector3(-0.8, 0.1, -0.5), Vector3(1.0, 0.05, -0.35), 0.35],
	"low": [Vector3(0.36, -0.12, 0.10), Vector3(0.45, -0.75, 0.45), Vector3(-0.5, -0.5, 0.2), Vector3(0.7, 0.1, -0.7), 0.15],
	"fan": [Vector3(0.50, 0.10, 0.10), Vector3(0.95, 0.10, 0.2), Vector3(0.0, -1.0, 0.1), Vector3(0.3, -0.5, -0.8), 0.05],
	"wing": [Vector3(0.52, 0.25, 0.08), Vector3(0.9, 0.35, 0.25), Vector3(0.0, -1.0, 0.2), Vector3(0.1, -0.9, -0.4), 0.1],
	"flail": [Vector3(0.36, 0.45, 0.10), Vector3(0.45, 0.85, 0.1), Vector3(-0.2, 0.1, 1.0), Vector3(0.7, -0.5, -0.4), 0.2],
	"ape": [Vector3(0.45, -0.14, 0.16), Vector3(0.1, -0.85, 0.5), Vector3(-0.9, 0.0, -0.2), Vector3(0.95, 0.35, -0.3), 1.0],
	"back": [Vector3(0.03, -0.16, -0.21), Vector3(-0.95, 0.15, 0.0), Vector3(0.0, 0.1, -1.0), Vector3(0.75, 0.0, -0.8), 0.4],
	"bar1>": [Vector3(0.40, 0.06, 0.02), Vector3(0.85, -0.1, 0.35), Vector3(0.0, -1.0, 0.0), Vector3(-0.1, -0.35, -0.9), 1.0], # mopedstyret: främre handen på ryggsidan
	"bar2>": [Vector3(0.32, 0.06, 0.36), Vector3(0.9, -0.1, 0.1), Vector3(0.0, -1.0, 0.0), Vector3(-0.35, -0.35, 0.8), 1.0],
	"cross": [Vector3(-0.09, 0.02, 0.25), Vector3(-0.95, 0.25, 0.05), Vector3(0.0, -0.1, -1.0), Vector3(0.55, -0.75, 0.25), 0.3],
	"cross2": [Vector3(-0.06, -0.05, 0.21), Vector3(-0.95, 0.1, 0.0), Vector3(0.0, -0.1, -1.0), Vector3(0.55, -0.75, 0.2), 0.4],
	"open": [Vector3(0.40, 0.02, 0.24), Vector3(0.7, 0.1, 0.7), Vector3(0.0, 1.0, 0.1), Vector3(0.3, -0.9, -0.3), 0.05],
	"wave": [Vector3(0.36, 0.42, 0.18), Vector3(0.12, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.6, -0.75, -0.1), 0.05],
	"fist": [Vector3(0.30, 0.42, 0.22), Vector3(0.0, 1.0, 0.1), Vector3(-0.7, 0.0, -0.6), Vector3(0.6, -0.75, 0.0), 1.0],
	"clap": [Vector3(0.035, 0.08, 0.33), Vector3(-0.1, 0.6, 0.8), Vector3(-1.0, 0.0, 0.0), Vector3(0.85, -0.5, 0.0), 0.05],
	"zen": [Vector3(0.028, 0.09, 0.27), Vector3(0.0, 1.0, 0.15), Vector3(-1.0, 0.0, 0.0), Vector3(0.9, -0.45, 0.0), 0.0],
	"palm": [Vector3(0.05, 0.02, 0.28), Vector3(-0.8, 0.2, 0.5), Vector3(-0.2, 0.9, -0.3), Vector3(0.6, -0.8, 0.1), 0.25],
	"punch": [Vector3(0.06, 0.12, 0.27), Vector3(-0.85, -0.3, 0.3), Vector3(0.0, -0.8, -0.5), Vector3(0.95, 0.1, 0.0), 1.0],
	"face": [Vector3(0.10, 0.33, 0.22), Vector3(-0.5, 0.85, 0.05), Vector3(-0.2, 0.0, -1.0), Vector3(0.6, -0.75, 0.3), 0.15],
	"scratch": [Vector3(0.17, 0.50, -0.02), Vector3(-0.6, 0.55, -0.4), Vector3(-0.8, -0.4, 0.0), Vector3(0.9, 0.1, 0.4), 0.45],
	"chest": [Vector3(0.0, 0.06, 0.24), Vector3(-0.9, 0.35, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.75, -0.55, 0.1), 0.1],
	"point": [Vector3(0.20, 0.20, 0.48), Vector3(0.0, 0.0, 1.0), Vector3(-0.5, -0.8, 0.0), Vector3(0.6, -0.7, -0.2), 0.15],
}
## I farten. spine, chest, neck, head = böjd framåt i radianer. lift = höften upp, back = höften mot bakre foten,
## turn = bröstet vrids mot färden, tuck = hur mycket av tucken som syns, hands = [främre, bakre], sway = armarna svajar, grind = armarna på räcken.
## idle = hur de står: [främre, bakre], och does = vad de gör när de tröttnat på det.
const STYLE := {
	"Ragge": {"spine": 0.20, "chest": 0.20, "neck": 0.16, "head": -0.26, "lift": 0.045, "back": 0.03, "tuck": 0.12, "hands": ["pocket", "pocket"], "grind": 0.85,
		"idle": ["pocket", "pocket"], "slump": 0.30, "does": ["nod", "scratch"]},
	"Gun-Britt": {"spine": -0.10, "chest": -0.17, "neck": -0.05, "head": 0.03, "lift": 0.075, "tuck": 0.10, "hands": ["fan", "wing"], "sway": 0.02,
		"idle": ["low", "hip"], "slump": -0.16, "does": ["wave", "nod"]},
	"Slasken": {"spine": 0.05, "chest": 0.10, "neck": 0.10, "head": -0.10, "lift": -0.05, "back": 0.12, "tuck": 0.30, "hands": ["flail", "wing"], "sway": 0.11, "grind": 0.8,
		"idle": ["low", "scratch"], "slump": 0.22, "does": ["fist", "shrug", "point"]},
	"Lill-Jocke": {"spine": 0.10, "chest": 0.08, "neck": 0.0, "head": -0.22, "lift": -0.05, "tuck": 1.0, "deep": 0.95, "hands": ["", ""],
		"idle": ["bar1>", "bar2>"], "slump": 0.25, "bounce": 1.0, "does": ["fist", "nod"]},
	"Doris": {"spine": -0.02, "chest": -0.06, "neck": 0.0, "head": 0.0, "lift": 0.035, "turn": 0.18, "tuck": 0.15, "hands": ["low", "back"], "grind": 0.7,
		"idle": ["cross", "cross2"], "slump": -0.10, "does": ["nod", "shake"]},
	"Bettan": {"spine": 0.16, "chest": 0.20, "neck": 0.0, "head": -0.30, "lift": -0.12, "tuck": 0.25, "hands": ["ape", "ape"], "grind": 0.5,
		"idle": ["palm", "punch"], "slump": 0.10, "does": ["knuckles", "nod"]},
	"Kebab-Kent": {"spine": 0.12, "chest": 0.05, "neck": 0.0, "head": -0.15, "lift": -0.03, "turn": 0.55, "tuck": 0.25, "hands": ["bar1>", "bar2>"], "sway": 0.015,
		"idle": ["hip", "hip"], "slump": 0.05, "does": ["belly", "fist"]},
	"Nisse P": {"spine": -0.12, "chest": -0.10, "neck": 0.05, "head": 0.12, "lift": 0.0, "back": 0.09, "tuck": 0.08, "hands": ["wing", "wing"], "sway": 0.075, "slow": 0.45, "grind": 0.9,
		"idle": ["zen", "zen"], "slump": -0.05, "does": ["sway", "shrug"]},
}
## Gesterna: [främre handen, bakre handen], tomt = som förut
const GESTURES := {"nod": ["", ""], "shake": ["", ""], "sway": ["wing", "wing"], "shrug": ["open", "open"], "wave": ["wave", ""], "fist": ["fist", ""], "point": ["point", ""], "clap": ["clap", "clap"],
	"facepalm": ["", "face"], "scratch": ["", "scratch"], "knuckles": ["palm", "punch"], "belly": ["chest", ""], "cross": ["cross", "cross2"], "hips": ["hip", "hip"]}

var v: RivalVisual
var info: Dictionary
var st: Dictionary
var gesture := "" ## Pågår just nu
var stare := Vector3.INF ## Hit tittar hen, i världen. INF = dit hen åker
var _left := 0.0
var _t := 0.0
var _look := 0.0
var _yaw := 0.0
var _still := 0.0
var _next := 0.0
var _n := 0
var _hand := {} ## sida -> [plats, fingrar, handflata, armbåge, knuten, vikt]
var _body := {"spine": 0.0, "chest": 0.0, "neck": 0.0, "head": 0.0, "lift": 0.0, "back": 0.0, "turn": 0.0}


func _init(visual: RivalVisual, i: Dictionary) -> void:
	v = visual; info = i; st = STYLE.get(i.name, STYLE["Ragge"])
	_t = 1.7 * hash(i.name) / 4294967296.0 * TAU
	_next = 2.0 + fposmod(_t, 2.5)


func act(g: String, time := 1.6) -> void:
	gesture = g; _left = time


## Står hen still och väntar, före start eller efter mål?
func idle() -> bool:
	var r := v.rider
	return r.state == RiderBody.State.GROUND and r.recover <= 0.0 and (r.waiting or r is Rival and (r as Rival).done and r.speed() < 1.2)


## Vikterna innan de blandas: mindre tuck på dem som inte är där för farten, mer på Lill-Jocke
func pose(g: Dictionary) -> void:
	var r := v.rider
	if r.state != RiderBody.State.GROUND or r.waiting: return
	var sx := "" if v.lead_left() else "_sw"
	var n := "tuck" + sx
	if st.has("deep"): # rakt fram och ner i bygeln, vad som än händer
		var straight := smoothstep(0.5, 0.1, absf(r.lean)) * (1.0 - r.crouch) * (1.0 - r.brake) * smoothstep(3.0, 7.0, r.speed()) * (1.0 if not r.butter and r.recover <= 0.0 else 0.0)
		v._mix(g, n, straight * st.deep)
	elif g.has(n):
		var w: float = g[n]; g[n] = w * st.tuck; g["ride" + sx] = g.get("ride" + sx, 0.0) + w * (1.0 - st.tuck)
	if idle(): v._mix(g, "idle" + sx, 1.0)


## Hur fri kroppen är att föra sig: noll när den gör något viktigare
func _free(idle_: bool) -> float:
	var r := v.rider
	if v._rag and v._rag.active: return 0.0
	match r.state:
		RiderBody.State.GROUND:
			if idle_: return 1.0
			return (1.0 - 0.85 * r.crouch) * (1.0 - r.laid) * (1.0 - 0.6 * r.brake) * (1.0 - 0.8 * v._land) * (1.0 - v._wobble) * (1.0 - smoothstep(0.0, 0.25, r.recover)) * (1.0 - 0.45 * smoothstep(0.45, 1.0, absf(r.lean)))
		RiderBody.State.AIR: return 0.0 if r.grab != RiderInput.Grab.NONE else 0.22
		RiderBody.State.GRIND: return st.get("grind", 0.4) * (1.0 - smoothstep(0.45, 0.9, absf(r.grind.balance))) * (1.0 - 0.7 * r.crouch)
	return 0.0


func body(dt: float) -> void:
	_t += dt
	_left = maxf(0.0, _left - dt)
	if _left <= 0.0: gesture = ""
	var still := idle()
	_still = lerpf(_still, 1.0 if still else 0.0, 1.0 - exp(-6.0 * dt))
	if still and gesture == "":
		_next -= dt
		if _next <= 0.0:
			_n += 1; _next = 3.2 + fposmod(_t * 1.3, 2.8)
			act(st.does[_n % st.does.size()], 1.9)
	var f := _free(still)
	var k := 1.0 - exp(-7.0 * dt)
	var slump: float = st.slump
	for n: String in _body:
		var go: float = st.get(n, 0.0)
		if n in ["spine", "chest"]: go = lerpf(go, slump * 0.5, _still)
		elif n == "head": go = lerpf(go, -slump * 0.45, _still)
		else: go *= 1.0 - _still
		_body[n] = lerpf(_body[n], go * f, k)
	var lead := "L" if v.lead_left() else "R"; var side := 1.0 if lead == "L" else -1.0
	v._hips.y += _body.lift
	v._hips.z += _body.back * side # främre foten ligger mot minus z när vänster är främst
	if st.has("bounce"): v._hips.y += _still * (absf(sin(_t * 5.2)) * 0.05 - 0.06)
	if gesture == "sway" and still: v._hips.z += sin(_t * 1.6) * 0.05
	v._add("spine", Vector3.RIGHT, _body.spine); v._add("chest", Vector3.RIGHT, _body.chest)
	v._add("neck", Vector3.RIGHT, _body.neck); v._add("head", Vector3.RIGHT, _body.head + _nod() * f)
	v._add("chest", Vector3.UP, _body.turn * side); v._add("head", Vector3.UP, _shake() * f - _body.turn * side * 0.7)
	if v.far: return
	_stare(dt, f)
	var own: Array = st.idle if still else st.hands
	var g: Array = GESTURES.get(gesture, ["", ""])
	for i in 2:
		var s := lead if i == 0 else ("R" if lead == "L" else "L")
		var n: String = g[i] if g[i] != "" else own[i]
		_arm(s, n, side, f, dt)


func _nod() -> float:
	return sin(_t * 9.0) * 0.16 if gesture == "nod" else (sin(_t * 4.4) * 0.05 if gesture in ["clap", "knuckles", "fist"] else 0.0)


func _shake() -> float:
	return sin(_t * 7.5) * 0.30 if gesture in ["shake", "facepalm"] else 0.0


## Huvudet vänds mot den hen talar till, så långt nacken räcker
func _stare(dt: float, f: float) -> void:
	_look = lerpf(_look, f if stare != Vector3.INF else 0.0, 1.0 - exp(-6.0 * dt))
	if _look < 0.01: return
	var h: int = v._b["head"]
	var head := v._global(h); var chest := v._global(v._b["chest"]).basis.z
	if stare != Vector3.INF:
		var to := v.global_transform.affine_inverse() * stare - head.origin
		if Vector2(to.x, to.z).length() > 0.3:
			var c := atan2(chest.x, chest.z)
			_yaw = c + clampf(angle_difference(c, atan2(to.x, to.z)), -1.15, 1.15)
	var now := atan2(head.basis.z.x, head.basis.z.z)
	v._set_global_rot(h, Quaternion(Vector3.UP, clampf(angle_difference(now, _yaw), -1.3, 1.3) * _look) * head.basis.get_rotation_quaternion())
	v._set_global_rot(h, JointLimits.clamped("neck", v._global(v._b["chest"]).basis.get_rotation_quaternion(), v._global(h).basis.get_rotation_quaternion()))


func _arm(s: String, n: String, side: float, f: float, dt: float) -> void:
	var out := 1.0 if s == "L" else -1.0
	if not _hand.has(s): _hand[s] = [Vector3.ZERO, Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, 0.4, 0.0]
	var h: Array = _hand[s]
	h[5] = lerpf(h[5], f if n != "" else 0.0, 1.0 - exp(-8.0 * dt))
	if n != "":
		var a: Array = HANDS[n]; var x := side if n.ends_with(">") else out
		var k := 1.0 if h[5] < 0.05 else 1.0 - exp(-9.0 * dt)
		var m := Vector3(x, 1, 1)
		var p: Vector3 = a[0] * m
		p += _beat(n, out)
		var aim := Vector3.INF
		if n == "point" and stare != Vector3.INF: # rakt mot den det gäller, så långt axeln räcker
			var ch := v.global_transform * v._global(v._b["chest"])
			aim = ch.affine_inverse() * stare - Vector3(out * 0.18, 0.2, 0.0)
			aim = Vector3(aim.x if aim.x * out > 0.0 else aim.x * 0.4, clampf(aim.y, -0.5, 0.6), maxf(aim.z, 0.25 * absf(aim.x))).normalized()
			p = Vector3(out * 0.18, 0.2, 0.0) + aim * 0.5
		h[0] = (h[0] as Vector3).lerp(p, k); h[1] = (h[1] as Vector3).lerp(aim if aim != Vector3.INF else a[1] * m, k); h[2] = (h[2] as Vector3).lerp(a[2] * m, k); h[3] = (h[3] as Vector3).lerp(a[3] * m, k); h[4] = lerpf(h[4], a[4], k)
	if h[5] > 0.01: _reach(s, h)


## Rörelsen i gesten
func _beat(n: String, out: float) -> Vector3:
	match n:
		"wave": return Vector3(sin(_t * 8.0) * 0.07, 0, 0)
		"fist": return Vector3(0, sin(_t * 10.0) * 0.06, 0)
		"clap": return Vector3(out * absf(sin(_t * 5.0)) * 0.11, 0, 0)
		"punch": return Vector3(out * maxf(0.0, sin(_t * 5.5)) * 0.10, 0.02, 0) if gesture == "knuckles" else Vector3.ZERO
		"scratch": return Vector3(0, sin(_t * 15.0) * 0.018, 0)
		"chest": return Vector3(sin(_t * 6.0) * 0.05, -0.16 + cos(_t * 6.0) * 0.05, 0.02) # klappar magen
		"open": return Vector3(0, sin(_t * 6.0) * 0.015, 0)
	if v.rider.waiting: return Vector3.ZERO
	var a: float = st.get("sway", 0.0); var w := 5.2 * float(st.get("slow", 1.0))
	return Vector3(sin(_t * w * 0.7 + out) * 0.4, sin(_t * w + out * 1.4), cos(_t * w * 0.8 + out) * 0.7) * a


## Armen läggs på plats i bröstets rum, med armbågen åt ett bestämt håll
func _reach(s: String, h: Array) -> void:
	var a: int = v._b["uarm_" + s]; var b: int = v._b["farm_" + s]; var c: int = v._b["hand_" + s]
	var ch := v._global(v._b["chest"])
	var from := v._global(a).origin
	var to: Vector3 = ch * (h[0] as Vector3) - from
	var l1 := RiderVisual.UARM; var l2 := RiderVisual.FARM
	var l := clampf(to.length(), absf(l1 - l2) + 0.09, (l1 + l2) * 0.985)
	var d := to.normalized()
	var pole: Vector3 = ch.basis * (h[3] as Vector3); pole = (pole - d * pole.dot(d)).normalized()
	var co := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	var mid := d * l1 * co + pole * l1 * sqrt(1.0 - co * co)
	var w: float = smoothstep(0.0, 1.0, h[5])
	var was := [v._rot[a], v._rot[b], v._rot[c]]
	var y1 := mid.normalized(); var y2 := (d * l - mid).normalized()
	var x := y1.cross(pole).normalized()
	v._set_global_rot(a, Basis(x, y1, x.cross(y1)).get_rotation_quaternion())
	v._set_global_rot(b, Basis(x, y2, x.cross(y2)).get_rotation_quaternion())
	var fy: Vector3 = (ch.basis * (h[1] as Vector3)).normalized(); var fz: Vector3 = ch.basis * (h[2] as Vector3); fz = (fz - fy * fz.dot(fy)).normalized()
	v._set_global_rot(c, Basis(fy.cross(fz), fy, fz).get_rotation_quaternion())
	var i := 0
	for q: int in [a, b, c]:
		v._rot[q] = (was[i] as Quaternion).slerp(v._rot[q], w); i += 1
	for q: Array in [["fing_", 0.25, 1.35], ["fing2_", 0.15, 1.45]]:
		var f: int = v._b[q[0] + s]
		v._rot[f] = v._rot[f].slerp(Quaternion(Vector3.RIGHT, lerpf(q[1], q[2], h[4])), w)
