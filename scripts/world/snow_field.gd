class_name SnowField
extends RefCounted
## Hela backens form som en enda funktion. Mesh, kollision, fysik och kamera läser samma
## höjd, så det finns inga skarvar. s = meter nedför (s = -z), x = sidled (+x = åkarens höger).

class Kicker:
	var s0: float; var x: float; var ramp: float; var height: float
	var deck: float; var deck_h: float; var land: float
	var width: float; var land_width: float; var side: float
	var lip: float; var end: float; var reach: float
	var ride_on := false ## Planar ut före läppen: man glider upp på railet

var length := 800.0
var half_width := 22.0
var kickers: Array[Kicker] = []
var path := PackedVector2Array() ## Vector2(s, x): banans mittlinje
var bumps := 1.0
var _h := PackedFloat32Array()
var _g := PackedFloat32Array()
const PRE := 60.0 ## Meter ovanför start som också finns


## knots: Vector2(s, lutning i grader)
func setup(knots: PackedVector2Array, len_m: float) -> void:
	length = len_m
	var n := int(length + PRE) + 122
	_h.resize(n); _g.resize(n)
	var y := 0.0
	var k := 0
	for i in n:
		var s := float(i) - PRE
		while k < knots.size() - 2 and s > knots[k + 1].x:
			k += 1
		var a := knots[k]; var b := knots[k + 1]
		var t := smoothstep(a.x, b.x, s)
		var g := -tan(deg_to_rad(lerpf(a.y, b.y, t)))
		if i > 0:
			y += (g + _g[i - 1]) * 0.5
		_h[i] = y; _g[i] = g
	var off := _h[int(PRE)]
	for i in n:
		_h[i] -= off


func add_kicker(s0: float, x: float, ramp: float, height: float, deck: float, land: float,
		width: float, deck_ratio := 0.62, side := 1.6, land_width := -1.0) -> Kicker:
	var k := Kicker.new()
	k.s0 = s0; k.x = x; k.ramp = ramp; k.height = height; k.deck = deck
	k.deck_h = height * deck_ratio; k.land = land; k.width = width * 0.5; k.side = side
	k.land_width = k.width + 2.0 if land_width < 0.0 else land_width * 0.5
	k.lip = s0 + ramp; k.end = k.lip + deck + land
	k.reach = maxf(k.width, k.land_width) + side + 2.0
	kickers.append(k)
	return k


func center(s: float) -> float:
	for i in range(1, path.size()):
		if s < path[i].x:
			return lerpf(path[i - 1].y, path[i].y, smoothstep(path[i - 1].x, path[i].x, s))
	return path[-1].y if path.size() else 0.0


func base(s: float) -> float:
	var f := clampf(s + PRE, 0.0, float(_h.size() - 2))
	var i := int(f)
	var t := f - i
	var t2 := t * t; var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * _h[i] + (t3 - 2.0 * t2 + t) * _g[i] \
		+ (3.0 * t2 - 2.0 * t3) * _h[i + 1] + (t3 - t2) * _g[i + 1]


func height(x: float, z: float) -> float:
	var s := -z
	var y := base(s)
	var u := x - center(s)
	var au := absf(u)
	# mjuka vågor, svaga i pisten och större i skogen
	var wild := smoothstep(half_width - 2.0, half_width + 22.0, au)
	y += bumps * (0.07 + 1.1 * wild) * (sin(x * 0.21 + s * 0.09) * sin(s * 0.13 - 0.7) + 0.5 * sin(x * 0.11 - s * 0.17))
	if au > half_width: # vallar längs kanterna
		var e := au - half_width
		y += 0.03 * e * e / (1.0 + 0.07 * e)
	for k in kickers:
		if s > k.s0 and s < k.end:
			var du := absf(x - k.x)
			if du < k.reach:
				y += _kick(k, s, du)
	return y


func _kick(k: Kicker, s: float, du: float) -> float:
	if s <= k.lip:
		var t := (s - k.s0) / k.ramp
		if k.ride_on:
			t = sqrt(smoothstep(0.0, 1.0 - 0.6 / k.ramp, t))
		return k.height * t * t * (1.0 - smoothstep(k.width, k.width + k.side, du))
	var d := s - k.lip
	var w := lerpf(k.width, k.land_width, smoothstep(0.0, k.deck + 2.0, d))
	var f := 1.0 - smoothstep(w, w + k.side + 1.5, du)
	if d > k.deck:
		f *= 1.0 - smoothstep(0.0, k.land, d - k.deck)
	return k.deck_h * f


func normal(x: float, z: float) -> Vector3:
	const E := 0.12
	var c := height(x, z)
	var dx := (height(x + E, z) - height(x - E, z)) / (2.0 * E)
	var down := height(x, z - E); var up := height(x, z + E)
	var dz: float
	if down < c - 0.3: # precis före en läpp: luta som rampen, inte som stupet
		dz = (up - c) / E
	elif up > c + 0.3:
		dz = (c - down) / E
	else:
		dz = (up - down) / (2.0 * E)
	return Vector3(-dx, 1.0, -dz).normalized()


## Meter utanför pisten (0 = på pisten)
func off_piste(x: float, z: float) -> float:
	return maxf(0.0, absf(x - center(-z)) - half_width)


## Är det en läpp inom dist meter längs färdriktningen?
func lip_ahead(p: Vector3, dir: Vector3, dist: float) -> bool:
	for k in kickers:
		var d := k.lip + p.z
		if d >= 0.0 and -dir.z > 0.1 and d / -dir.z <= dist and absf(p.x - k.x) < k.width + 0.5:
			return true
	return false
