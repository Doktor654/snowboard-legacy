class_name BoardFlex
extends RefCounted
## Brädans böjning i en press. Samma kurva används av shadern, fötterna, spåret och (i Python) tools/blender/poses.py.
## Allt i modellens rum: x tvärs, y upp från snön, z längs brädan (minus = modellens nos).

const N := 33 ## Punkter längs brädan. Samma tal i shaders/board.gdshader
const SPAN := 0.8 ## Kurvan går från -SPAN till SPAN
const LEN := 0.785 ## Halva brädan
const CONTACT := 0.425 ## Här ligger den pressade änden mot snön, meter från mitten
const MID := 0.62 ## Böjens mitt, meter från den pressade spetsen
const HALF := 0.62 ## Hur utspridd böjen är
const STANCE := 0.265


## Hur stor del av böjen som är gjord vid u meter från den pressade spetsen, 0..1
static func _turn(u: float) -> float:
	var x := clampf((u - MID) / HALF, -1.0, 1.0)
	return 0.5 * (1.0 + x + sin(x * PI) / PI)


## Punkter (y, z, vinkel runt x). end: -1 = nosen (minus z) pressas, 1 = svansen. flex 0..1, lite under noll när den fjädrar tillbaka.
static func table(end: float, flex: float, bend: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	o.resize(N)
	var step := 2.0 * SPAN / (N - 1)
	var base := _turn(LEN - CONTACT)
	var ang := func(d: float) -> float: # d = meter från mitten, mot den fria änden
		return flex * bend * (_turn(d + LEN) - base)
	for dir: float in [1.0, -1.0]: # ut åt båda hållen från punkten som ligger kvar på snön
		var y := 0.0; var d := -CONTACT; var s := -CONTACT
		while true:
			var i := (floorf((s + SPAN) / step + 0.001) + 1.0 if dir > 0.0 else ceilf((s + SPAN) / step - 0.001) - 1.0)
			if i < 0.0 or i > N - 1:
				break
			var s2 := i * step - SPAN
			var a: float = ang.call((s + s2) * 0.5)
			d += cos(a) * (s2 - s); y += sin(a) * (s2 - s); s = s2
			var at: float = ang.call(s)
			o[int(i) if end < 0.0 else N - 1 - int(i)] = Vector3(y, d * -end, at * end)
	return o


## Lägsta punkten: under noll när brädan slår över åt andra hållet, då står ändarna på snön och mitten lyfter
static func low(tab: PackedVector3Array) -> float:
	var y := 0.0
	for p in tab:
		y = minf(y, p.x)
	return y


static func at(tab: PackedVector3Array, z: float) -> Vector3:
	var t := clampf((z + SPAN) / (2.0 * SPAN), 0.0, 1.0) * (N - 1)
	var i := mini(int(t), N - 2)
	return tab[i].lerp(tab[i + 1], t - i)


## Flyttar något som sitter fast på brädan vid z0 från den raka till den böjda brädan
static func xf(tab: PackedVector3Array, z0: float) -> Transform3D:
	var c := at(tab, z0)
	var b := Basis(Vector3.RIGHT, c.z)
	return Transform3D(b, Vector3(0, c.x, c.y) - b * Vector3(0, 0, z0))
