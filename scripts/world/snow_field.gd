class_name SnowField
extends RefCounted
## Hela backens form som en enda funktion. Mesh, kollision, fysik och kamera läser samma
## höjd, så det finns inga skarvar. s = meter nedför (s = -z), x = sidled (+x = åkarens höger).

class Kicker:
	var s0: float; var x: float; var ramp: float; var height: float
	var deck: float; var deck_h: float; var land: float
	var width: float; var land_width: float; var side: float
	var lip: float; var end: float; var reach: float
	var title := "" ## Bara megahoppen har ett namn
	var ride_on := false ## Planar ut före läppen: man glider upp på railet

## Ett språng neråt tvärs över banan: takkant, kaj eller trappa. Med `ease` finns en snöramp på höger sida.
class Drop:
	var id := ""
	var s: float; var fall: float; var run: float ## run = trappans längd, 0 = tvärt stup
	var steps := 0
	var u0 := INF; var u1 := INF; var ease_run := 0.0

	func run_at(u: float) -> float:
		return maxf(run if u0 == INF else lerpf(run, ease_run, smoothstep(u0, u1, u)), 0.004)

	func at(s_: float, u: float) -> float:
		return -fall * clampf((s_ - s) / run_at(u), 0.0, 1.0)

## En form i terrängen på ett opistat berg. u = meter från banans mitt, svaret är meter upp eller ner.
class Shape:
	var s0 := 0.0; var s1 := INF ## Här gäller den. INF = resten av banan ligger lägre
	func at(_s: float, _u: float) -> float: return 0.0

## Snökudde på en sten: lång mjuk rygg uppför, rund framsida nedför
class Pillow extends Shape:
	var s: float; var u: float; var back: float; var front: float; var w: float; var h: float
	func at(s_: float, u_: float) -> float:
		var b := (u_ - u) / w; var side := 1.0 - b * b
		if side <= 0.0: return 0.0
		var a := (s_ - s) / (back if s_ < s else front)
		if s_ < s:
			var k := side - a * a
			return h * k * k * (3.0 - 2.0 * k) if k > 0.0 else 0.0
		var d := a * a / side # framsidan börjar i samma höjd som ryggen slutar, annars står det en vägg tvärs över
		return h * side * side * (3.0 - 2.0 * side) * (1.0 - d * d * d) if d < 1.0 else 0.0

## Ravin: en naturlig halfpipe som svänger sig neråt
class Gully extends Shape:
	var u: float; var amp: float; var wave: float; var flat: float; var w: float; var depth: float; var ease := 26.0
	func mid(s_: float) -> float: return u + amp * sin((s_ - s0) / wave * TAU)
	func env(s_: float) -> float: return smoothstep(s0, s0 + ease, s_) * (1.0 - smoothstep(s1 - ease, s1, s_))
	func at(s_: float, u_: float) -> float:
		var a := absf(u_ - mid(s_))
		if a > w + 5.0: return 0.0
		var q := clampf((a - flat) / (w - flat), 0.0, 1.0) * 0.88
		var rim := 0.55 * exp(-pow((a - w - 1.3) / 1.3, 2.0)) # vinden har lagt upp en vall längs kanten
		return env(s_) * (depth * ((1.0 - sqrt(1.0 - q * q)) / 0.525 - 1.0) + (rim if a > w else rim * smoothstep(w - 0.5, w, a)))

## Klippa med ojämn kant. Utanför `u0` till `u1` finns en snöbacke förbi.
class Cliff extends Shape:
	var id := ""; var s: float; var fall: float; var run := 0.5
	var u0 := -INF; var u1 := INF; var soft := 8.0; var way := 40.0 ## vägen runt: så bred är övergången och så lång är backen
	var amp := 1.2; var phase := 0.0
	func edge(u_: float) -> float: return s + amp * (sin(u_ * 0.31 + phase) + 0.45 * sin(u_ * 0.83 + phase * 2.0))
	func run_at(u_: float) -> float:
		return lerpf(run, way, smoothstep(0.0, soft, maxf(u0 - u_, u_ - u1)))
	func at(s_: float, u_: float) -> float:
		var r := run_at(u_)
		var k := clampf((s_ - edge(u_)) / r, 0.0, 1.0)
		return -fall * (k if r < 3.0 else k * k * (3.0 - 2.0 * k))

## Vinddriva eller klipphylla på ena sidan: en lång rygg som reser sig ur backen, en sista spark uppåt och så en skarp kant.
## Allt ligger ovanpå backen, så den som åker bredvid märker inget. Räcker `l` ut förbi kanten växer den ut ur dalsidan.
class Drift extends Shape:
	var id := ""; var s: float; var u: float; var l: float; var r: float ## s = kanten i mitten, u = mitten, l och r = så långt åt sidorna
	var up := 0.0; var back := 20.0 ## ryggens höjd och längd
	var kick := 2.0; var ramp := 12.0 ## sparken: höjd och längd
	var bow := 1.2; var soft := 4.0 ## så mycket böjer sig kanten bakåt i sidorna, och så breda är flankerna
	var skew := 0.0 ## -1..1: vinden kom snett. Den ena axeln är längre, lägre och mer bakåtböjd än den andra. Mitten, där man åker, är orörd
	func edge(u_: float) -> float:
		var d := u_ - u; var b := clampf((absf(d) - 1.5) / maxf(r - 1.5, 1.0), 0.0, 1.4)
		return s - bow * (1.25 + 0.75 * skew * signf(d)) * b * b + 0.55 * sin(u_ * 0.9 + s) * smoothstep(0.15, 0.7, b)
	## Så långt ut når ryggen på den sidan. Läsidan är lång och låg, vindsidan kort och brant
	func far(dir: float) -> float:
		var lim := r if dir > 0.0 else l
		return lim if lim > 20.0 else lim * (1.15 + 0.55 * skew * dir)
	## 1 mitt på ryggen, 0 utanför: ett rundat, snett krön som flyter ut i backen, inte en plan platta
	func side(u_: float) -> float:
		var d := u_ - u; var q := absf(d); var dir := signf(d); var lim := far(dir)
		if q >= lim: return 0.0
		var wave := 0.05 * sin(q * 0.72 + s) * smoothstep(2.0, 5.0, q)
		if lim > 20.0: return (1.0 - smoothstep(lim - soft, lim, q)) * (1.0 - smoothstep(2.5, 9.0, q) * 0.12 + wave)
		var k := clampf((q - 1.8) / (lim - 1.8), 0.0, 1.0)
		return clampf(1.0 - pow(k, 1.55 - 0.35 * skew * dir) + wave * (1.0 - k), 0.0, 1.0) * (1.0 - smoothstep(0.6, 1.0, k))
	func run_() -> float: return 0.45
	var fall: float: ## Så hög är kanten
		get: return up + kick
	func at(s_: float, u_: float) -> float:
		var k := side(u_)
		if k <= 0.0: return 0.0
		var a := s_ - edge(u_)
		if a > 0.0: return (up + kick) * k * (1.0 - minf(a / run_(), 1.0))
		var t := maxf(1.0 + a / ramp, 0.0)
		return k * (up * smoothstep(-back, 0.0, a) + kick * t * t)

## Stranden på andra sidan sjön: marken reser sig
class Shore extends Shape:
	var top := 0.0
	func at(s_: float, u_: float) -> float: return top * smoothstep(s0, s1 - 200.0, s_ - 7.0 + 7.0 * sin(u_ * 0.06))

## Hemliga tunneln: en gång från ravinens botten, under klippan och ut i skogen. `bottom` är golvets djup under den ursprungliga marken.
class Cave extends Shape:
	var way := PackedVector2Array(); var bottom := PackedVector2Array(); var w := 4.0
	var roof := Vector2.ZERO ## Från s till s är det tak
	var others: Array[Shape] = []
	static func along(p: PackedVector2Array, s_: float) -> float:
		for i in range(1, p.size()):
			if s_ < p[i].x: return lerpf(p[i - 1].y, p[i].y, smoothstep(p[i - 1].x, p[i].x, s_))
		return p[-1].y
	func mid(s_: float) -> float: return along(way, s_)
	## Hur brant sidan är: lodrät under taket, mjukare utanför så att man leds in och ut
	func side(s_: float) -> float:
		return 1.0 + 0.6 * smoothstep(roof.x - 1.0, roof.x - 8.0, s_) + 4.0 * smoothstep(roof.y + 2.0, roof.y + 18.0, s_)
	## 0 vid mynningarna, 1 i salen i mitten
	func hall(s_: float) -> float: return smoothstep(roof.x + 8.0, roof.x + 24.0, s_) * (1.0 - smoothstep(roof.y - 36.0, roof.y - 6.0, s_))
	func wide(s_: float) -> float: return w + 2.2 * hall(s_) - 1.0 * smoothstep(roof.x - 2.0, roof.x - 20.0, s_)
	func tall(s_: float) -> float: return lerpf(4.5, 5.4, smoothstep(roof.x, roof.y, s_)) + 3.3 * hall(s_)
	## Är man uppe på snötaket? floor_ = golvets höjd där
	func on_roof(s_: float, u_: float, y: float, floor_: float) -> bool: return s_ > roof.x and s_ < roof.y and absf(u_ - mid(s_)) < wide(s_) + 1.9 and y > floor_ + 3.5
	func at(s_: float, u_: float) -> float:
		var a := absf(u_ - mid(s_)); var e := side(s_); var b := wide(s_) + (0.9 if s_ > roof.x and s_ < roof.y else 0.0) # lite rum bakom snöväggen
		if a > b + e: return 0.0
		var y := along(bottom, s_)
		for o in others:
			if s_ > o.s0 and s_ < o.s1: y -= o.at(s_, u_)
		return minf(y, 0.0) * (1.0 - smoothstep(b, b + e, a))

var shapes: Array[Shape] = []
var deep := 0.0 ## 1 = hela banan är orörd djupsnö
var swell := 0.0 ## Stora mjuka vågor i meter
var rim := 1.0 ## Hur brant det är utanför kanterna
var ice := Vector2(INF, INF) ## Från s till s ligger det is
var length := 800.0
var drops: Array[Drop] = []
var widths := PackedVector2Array() ## Vector2(s, halv bredd). Tom = half_width överallt
var sink := 0.0 ## Stadens bana: marken utanför gatan ligger så här långt ner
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


## Halva banans bredd
func half(s: float) -> float:
	for i in range(1, widths.size()):
		if s < widths[i].x:
			return lerpf(widths[i - 1].y, widths[i].y, smoothstep(widths[i - 1].x, widths[i].x, s))
	return widths[-1].y if widths.size() else half_width


## Marken med kanter och trappor men utan hopp och gupp
func ground(x: float, s: float) -> float:
	var y := base(s)
	for d in drops:
		if s > d.s:
			y += d.at(s, x - center(s))
	return y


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
	var y := ground(x, s) if drops.size() else base(s)
	var u := x - center(s)
	var au := absf(u)
	var half_ := half(s)
	# mjuka vågor, svaga i pisten och större i skogen
	var wild := smoothstep(half_ - 2.0, half_ + 22.0, au) if sink == 0.0 else 0.0
	y += bumps * (0.07 + 1.1 * wild) * (sin(x * 0.21 + s * 0.09) * sin(s * 0.13 - 0.7) + 0.5 * sin(x * 0.11 - s * 0.17))
	if sink > 0.0:
		y -= sink * smoothstep(half_ + 9.0, half_ + 11.0, au)
	elif au > half_: # vallar längs kanterna
		var e := au - half_
		y += rim * 0.03 * e * e / (1.0 + 0.07 * e)
	if swell > 0.0: y += _wild(x, s, au - half_)
	for o in shapes:
		if s > o.s0 and s < o.s1: y += o.at(s, u)
	for k in kickers:
		if s > k.s0 and s < k.end:
			var du := absf(x - k.x)
			if du < k.reach:
				y += _kick(k, s, du)
	return y


## Samma som height() för en hel rad punkter på samma s, mycket snabbare. Används när marken byggs.
func heights(xs: PackedFloat32Array, s: float, dx := 0.0) -> PackedFloat32Array:
	var out := PackedFloat32Array(); out.resize(xs.size())
	var b := base(s); var c := center(s); var half_ := half(s)
	var ks: Array[Kicker] = []; var ds: Array[Drop] = []; var os: Array[Shape] = []
	for o in shapes:
		if s > o.s0 and s < o.s1: os.append(o)
	for k in kickers:
		if s > k.s0 and s < k.end: ks.append(k)
	for d in drops:
		if s > d.s: ds.append(d)
	var w1 := s * 0.09; var w2 := sin(s * 0.13 - 0.7); var w3 := s * 0.17
	for i in xs.size():
		var x := xs[i] + dx
		var u := x - c
		var au := absf(u)
		var y := b
		for d in ds:
			y += d.at(s, u)
		var wild := smoothstep(half_ - 2.0, half_ + 22.0, au) if sink == 0.0 else 0.0
		y += bumps * (0.07 + 1.1 * wild) * (sin(x * 0.21 + w1) * w2 + 0.5 * sin(x * 0.11 - w3))
		if sink > 0.0:
			y -= sink * smoothstep(half_ + 9.0, half_ + 11.0, au)
		elif au > half_:
			var e := au - half_
			y += rim * 0.03 * e * e / (1.0 + 0.07 * e)
		if swell > 0.0: y += _wild(x, s, au - half_)
		for o in os: y += o.at(s, u)
		for k in ks:
			var du := absf(x - k.x)
			if du < k.reach:
				y += _kick(k, s, du)
		out[i] = y
	return out


## De stora vågorna i orörd snö, och åsarna vid sidorna
func _wild(x: float, s: float, e: float) -> float:
	var calm := (1.0 - smoothstep(ice.x - 60.0, ice.x, s)) * smoothstep(20.0, 80.0, s)
	var y := swell * calm * (sin(s * 0.105 + x * 0.05) * sin(x * 0.085 - s * 0.021 + 1.0) + 0.45 * sin(s * 0.21 - x * 0.13))
	if e > 0.0: y += smoothstep(4.0, 34.0, e) * 3.6 * ((sin(s * 0.083 + x * 0.07) + 0.6 * sin(s * 0.19 - x * 0.11)) * lerpf(0.2, 1.0, 1.0 - smoothstep(ice.x - 90.0, ice.x - 20.0, s)) + 1.0) # vid sjön är sidorna släta, annars lyser enstaka knölar till i skuggan
	return y


## Hur djup lössnö det är här, 0..1
func powder(x: float, z: float) -> float:
	if deep > 0.0: return deep * (1.0 - smoothstep(ice.x - 2.0, ice.x + 5.0, -z))
	return smoothstep(0.0, 7.0, off_piste(x, z))


func _kick(k: Kicker, s: float, du: float) -> float:
	if s <= k.lip:
		var t := (s - k.s0) / k.ramp
		if k.ride_on:
			t = sqrt(smoothstep(0.0, 1.0 - 0.6 / k.ramp, t))
		return k.height * t * t * (1.0 - smoothstep(k.width, k.width + k.side + 1.5 * clampf(t, 0.0, 1.0), du)) # sidan breddas uppåt och möter det som kommer efter läppen, aldrig ett trappsteg
	var d := s - k.lip
	var w := lerpf(k.width, k.land_width, smoothstep(0.0, k.deck + 2.0, d))
	var f := 1.0 - smoothstep(w, w + k.side + 1.5, du)
	if d > k.deck:
		f *= 1.0 - smoothstep(0.0, k.land, d - k.deck)
	return k.deck_h * f


const E := 0.12

func normal(x: float, z: float) -> Vector3:
	return slant(height(x, z), height(x - E, z), height(x + E, z), height(x, z - E), height(x, z + E))


## Normalen ur höjden i mitten, vänster, höger, nedför och uppför
func slant(c: float, left: float, right: float, down: float, up: float) -> Vector3:
	var dx := (right - left) / (2.0 * E)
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
	return maxf(0.0, absf(x - center(-z)) - half(-z))


## På rampen upp till ett räcke? Den ska bära upp en på railet i vilken fart som helst, inte kasta iväg en.
func rail_ramp(p: Vector3) -> Kicker:
	for k in kickers:
		if k.ride_on and -p.z > k.s0 - 0.5 and -p.z < k.lip and absf(p.x - k.x) < k.width + 0.4: return k
	return null


## Är det en läpp inom dist meter längs färdriktningen?
func lip_ahead(p: Vector3, dir: Vector3, dist: float) -> bool:
	for k in kickers:
		var d := k.lip + p.z
		if d >= 0.0 and -dir.z > 0.1 and d / -dir.z <= dist and absf(p.x - k.x) < k.width + 0.5:
			return true
	for e in drops:
		var d := e.s + p.z
		if d >= 0.0 and -dir.z > 0.1 and d / -dir.z <= dist and e.run_at(p.x - center(e.s)) < e.fall * 3.0:
			return true
	if shapes.size():
		var q := p + dir * dist
		if height(p.x, p.z) - height(q.x, q.z) > 1.2 + maxf(0.0, -dir.y * dist) * 1.6: return true # klippa eller kudde
	return false
