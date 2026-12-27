class_name RideTape
extends RefCounted
## Ett inspelat åk: kroppens färdiga pose och det som snön behöver, i packade fält med fast storlek per bild.
## Vet inget om fysiken, så uppspelningen blir alltid exakt likadan. Delas av filmaren och spöket, och kan sparas på disk.

enum F {X, Y, Z, QX, QY, QZ, QW, HX, HY, HZ, FLEX, END, VX, VY, VZ, LEAN, BRAKE, SLASH, LAID, POWDER, DEEP, SUNK, FX, FY, FZ, BITS, RAIL, SCORE, GRAB, BOARD, N}
const CUT := 8 ## Hopp i tiden eller rummet före den här bilden: glid inte dit
const SWITCH := 16
const BUTTER := 32
const SLIDE := 64
const WAIT := 128
const STATE := 7
const MAGIC := 0x48474c53 ## SLGH
const VERSION := 1
const SNAP := 1 ## Version på en ensam bild i byte, se pack
const SNAP_HEAD := 11 ## version, ben, längd, tid
const MOST := 6000 ## Fler bilder än så läses aldrig från en fil
const SAVED: Array[int] = [F.X, F.Y, F.Z, F.QX, F.QY, F.QZ, F.QW, F.HX, F.HY, F.HZ, F.FLEX, F.END, F.BITS, F.SCORE, F.GRAB, F.BOARD] ## Det som sparas på disk

## En bild mellan två inspelade
class Frame:
	var pos := Vector3.ZERO
	var q := Quaternion.IDENTITY
	var hips := Vector3.ZERO
	var rot: Array[Quaternion] = []
	var flex := 0.0
	var end := -1.0
	var vel := Vector3.ZERO
	var focus := Vector3.ZERO
	var state := 0
	var bits := 0
	var i := 0 ## Bilden före
	var k := 0.0

var bones := 0
var limit := 0 ## Mer än noll = ring med plats för så många bilder
var count := 0
var time := PackedFloat64Array()
var info := PackedFloat32Array() ## F.N tal per bild
var rot := PackedVector4Array() ## bones vridningar per bild
var _head := 0 ## Ringens nästa plats
var _at := 0 ## Senast lästa bilden


func _init(bones_ := 0, limit_ := 0) -> void:
	bones = bones_; limit = limit_
	if limit: _room(limit)


func _room(n: int) -> void:
	time.resize(n); info.resize(n * F.N); rot.resize(n * bones)


func clear() -> void:
	count = 0; _head = 0; _at = 0


func bytes() -> int:
	return time.size() * 8 + info.size() * 4 + rot.size() * 16


## Platsen i fälten för bild i, den äldsta är 0
func slot(i: int) -> int:
	return i if limit == 0 or count < limit else (_head + i) % limit


func t(i: int) -> float:
	return time[slot(i)]


func get_f(i: int, f: int) -> float:
	return info[slot(i) * F.N + f]


func pos(i: int) -> Vector3:
	var o := slot(i) * F.N
	return Vector3(info[o], info[o + 1], info[o + 2])


func quat(i: int) -> Quaternion:
	var o := slot(i) * F.N + F.QX
	return Quaternion(info[o], info[o + 1], info[o + 2], info[o + 3])


func bits(i: int) -> int:
	return int(info[slot(i) * F.N + F.BITS])


func state(i: int) -> int:
	return bits(i) & STATE


func first() -> float:
	return t(0) if count else 0.0


func last() -> float:
	return t(count - 1) if count else 0.0


## Lägger till en bild. row har F.N tal, r är benens vridningar.
func add(at: float, row: PackedFloat32Array, r: Array[Quaternion]) -> void:
	var s := count
	if limit:
		s = _head; _head = (_head + 1) % limit; count = mini(count + 1, limit)
	else:
		if count >= time.size(): _room(count + 512)
		count += 1
	time[s] = at
	var o := s * F.N
	for i in F.N: info[o + i] = row[i]
	o = s * bones
	for i in bones:
		var q := r[i]
		rot[o + i] = Vector4(q.x, q.y, q.z, q.w)


## Sista bilden vid eller före tiden at
func find(at: float) -> int:
	if count < 2: return 0
	_at = clampi(_at, 0, count - 1)
	if t(_at) > at or (_at + 40 < count and t(_at + 40) < at): # långt bort: halvera
		var a := 0; var b := count - 1
		while b - a > 1:
			var m := (a + b) / 2
			if t(m) <= at: a = m
			else: b = m
		_at = a
	while _at < count - 1 and t(_at + 1) <= at: _at += 1
	return _at


## När det senaste hoppet i rummet före tiden at var, annars bandets början
func last_cut(at: float) -> float:
	var i := find(at)
	while i > 0 and not (bits(i) & CUT): i -= 1
	return t(i)


## Bilden vid tiden at. Läget rundas av över fyra bilder, så att slow motion inte hackar.
func read(at: float, f: Frame) -> void:
	if count == 0: return
	var i := find(at); var j := mini(i + 1, count - 1)
	var span := t(j) - t(i)
	var k := clampf((at - t(i)) / span, 0.0, 1.0) if span > 0.00001 else 0.0
	if bits(j) & CUT: k = 0.0; j = i
	f.i = i; f.k = k
	var a := slot(i) * F.N; var b := slot(j) * F.N
	f.bits = int(info[a + F.BITS]); f.state = f.bits & STATE
	var pa := pos(i); var pb := pos(j)
	var h := maxi(i - 1, 0); var l := mini(j + 1, count - 1)
	if k > 0.0 and h < i and l > j and not (f.bits & CUT) and not (bits(l) & CUT):
		f.pos = pa.cubic_interpolate_in_time(pb, pos(h), pos(l), k, span, t(h) - t(i), t(l) - t(i))
	else: f.pos = pa.lerp(pb, k)
	f.q = quat(i).normalized().slerp(quat(j).normalized(), k)
	f.hips = Vector3(info[a + F.HX], info[a + F.HY], info[a + F.HZ]).lerp(Vector3(info[b + F.HX], info[b + F.HY], info[b + F.HZ]), k)
	f.vel = Vector3(info[a + F.VX], info[a + F.VY], info[a + F.VZ]).lerp(Vector3(info[b + F.VX], info[b + F.VY], info[b + F.VZ]), k)
	f.focus = Vector3(info[a + F.FX], info[a + F.FY], info[a + F.FZ]).lerp(Vector3(info[b + F.FX], info[b + F.FY], info[b + F.FZ]), k)
	f.flex = lerpf(info[a + F.FLEX], info[b + F.FLEX], k); f.end = info[a + F.END]


## Benen tas för sig: den som är långt bort behöver dem inte varje bild
func read_bones(f: Frame) -> void:
	if f.rot.size() != bones: f.rot.resize(bones)
	var j := mini(f.i + 1, count - 1)
	var a := slot(f.i) * bones; var b := slot(j) * bones
	for n in bones:
		var p := rot[a + n]; var q := rot[b + n]
		f.rot[n] = Quaternion(p.x, p.y, p.z, p.w).normalized().slerp(Quaternion(q.x, q.y, q.z, q.w).normalized(), f.k)


func mixed(f: Frame, what: int) -> float:
	return lerpf(get_f(f.i, what), get_f(mini(f.i + 1, count - 1), what), f.k)


## En rak kopia av en bit, som inte ändras när inspelningen går vidare
func clip(from: float, to: float) -> RideTape:
	var o := RideTape.new(bones)
	if count == 0: return o
	var a := find(from); var b := mini(find(to) + 1, count - 1)
	var sa := slot(a); var sb := slot(b)
	for r: Array in ([[sa, sb + 1]] if sa <= sb else [[sa, limit], [0, sb + 1]]):
		o.time.append_array(time.slice(r[0], r[1]))
		o.info.append_array(info.slice(r[0] * F.N, r[1] * F.N))
		o.rot.append_array(rot.slice(r[0] * bones, r[1] * bones))
	o.count = b - a + 1
	return o


# ---------------------------------------------------------------- en bild för sig

## En bild som fristående byte: version, tid, alla F-tal och benen som 32 bitar var. Uppspelningen läser bara ett band, så
## den bryr sig inte om bilderna spelades in här, kom från en fil eller skickades av någon annan.
func pack(i: int) -> PackedByteArray:
	var o := PackedByteArray(); o.resize(SNAP_HEAD + F.N * 4 + bones * 4)
	o[0] = SNAP; o[1] = bones; o[2] = F.N
	o.encode_double(3, t(i))
	var c := SNAP_HEAD
	for f in F.N: o.encode_float(c, get_f(i, f)); c += 4
	var s := slot(i) * bones
	for n in bones: o.encode_u32(c, small_q(rot[s + n])); c += 4
	return o


## Lägger till en bild från pack. Falskt om den är trasig, från en annan version eller äldre än den senaste.
func push(b: PackedByteArray) -> bool:
	if b.size() < SNAP_HEAD or b[0] != SNAP or b[2] != F.N or b.size() != SNAP_HEAD + F.N * 4 + b[1] * 4: return false
	if bones == 0: bones = b[1]
	var at := b.decode_double(3)
	if b[1] != bones or not is_finite(at) or (count and at <= last()): return false
	var row := b.slice(SNAP_HEAD, SNAP_HEAD + F.N * 4).to_float32_array()
	for v in row:
		if not is_finite(v): return false
	var r: Array[Quaternion] = []
	for n in bones: r.append(big_q(b.decode_u32(SNAP_HEAD + F.N * 4 + n * 4)))
	add(at, row, r)
	return true


## Det största talet utelämnas, de tre andra får tio bitar var
static func small_q(v: Vector4) -> int:
	var a: Array[float] = [v.x, v.y, v.z, v.w]
	var m := 0
	for i in 4:
		if absf(a[i]) > absf(a[m]): m = i
	var sg := -1.0 if a[m] < 0.0 else 1.0
	var o := m
	for i in 4:
		if i != m: o = (o << 10) | clampi(roundi((a[i] * sg * 0.70710678 + 0.5) * 1023.0), 0, 1023)
	return o


static func big_q(o: int) -> Quaternion:
	var m := o >> 30; var a: Array[float] = [0.0, 0.0, 0.0, 0.0]; var sum := 0.0; var sh := 20
	for i in 4:
		if i == m: continue
		a[i] = (((o >> sh) & 1023) / 1023.0 - 0.5) * 1.41421356; sum += a[i] * a[i]; sh -= 10
	a[m] = sqrt(maxf(0.0, 1.0 - sum))
	return Quaternion(a[0], a[1], a[2], a[3]).normalized()


# ---------------------------------------------------------------- på disk

## Huvud, sedan ett packat block: tider, läge (SAVED) och benen som halva flyttal. extra följer med som json.
func save(path: String, extra: Dictionary, names: String) -> Error:
	if limit or count < 2 or bones == 0: return ERR_INVALID_DATA
	var small := PackedFloat32Array(); small.resize(count * (SAVED.size() + 1))
	var c := 0
	for i in count:
		small[c] = time[i]; c += 1
		for f in SAVED: small[c] = info[i * F.N + f]; c += 1
	var im := Image.create_from_data(bones, count, false, Image.FORMAT_RGBAF, rot.slice(0, count * bones).to_byte_array())
	im.convert(Image.FORMAT_RGBAH)
	var raw := small.to_byte_array(); raw.append_array(im.get_data())
	var body := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return FileAccess.get_open_error()
	for v: int in [MAGIC, VERSION, bones, count, SAVED.size(), names.hash(), raw.size(), body.size(), hash(body)]: f.store_32(v & 0xffffffff)
	f.store_pascal_string(JSON.stringify(extra))
	f.store_buffer(body)
	var err := f.get_error()
	f.close()
	if err != OK: return err
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path) # först när den nya ligger färdig bredvid
	return DirAccess.rename_absolute(tmp, path)


## Tomt lexikon när filen saknas, är trasig eller hör till ett annat skelett. Annars {tape, extra}.
static func open(path: String, bones_: int, names: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 44 or f.get_length() > 16_000_000: return {}
	var h: Array[int] = []
	for i in 9: h.append(f.get_32())
	var n := h[3]; var wide := SAVED.size() + 1
	if h[0] != MAGIC or h[1] != VERSION or h[2] != bones_ or h[4] != SAVED.size() or h[5] != (names.hash() & 0xffffffff): return {}
	if n < 2 or n > MOST or h[6] != n * (wide * 4 + bones_ * 8): return {}
	var text := f.get_32()
	if text > 20_000 or f.get_position() + text + h[7] != f.get_length(): return {}
	var said := f.get_buffer(text)
	var body := f.get_buffer(h[7])
	if (hash(body) & 0xffffffff) != h[8]: return {}
	var js := JSON.new()
	if js.parse(said.get_string_from_utf8()) != OK or not js.data is Dictionary: return {}
	var raw := body.decompress(h[6], FileAccess.COMPRESSION_ZSTD)
	if raw.size() != h[6]: return {}
	var o := RideTape.new(bones_)
	o.count = n; o._room(n)
	var small := raw.slice(0, n * wide * 4).to_float32_array()
	var c := 0
	for i in n:
		o.time[i] = small[c]; c += 1
		if i and o.time[i] < o.time[i - 1]: return {}
		for k in SAVED: o.info[i * F.N + k] = small[c]; c += 1
	for v in small:
		if not is_finite(v): return {}
	var im := Image.create_from_data(bones_, n, false, Image.FORMAT_RGBAH, raw.slice(n * wide * 4))
	im.convert(Image.FORMAT_RGBAF)
	o.rot = im.get_data().to_vector4_array()
	return {"tape": o, "extra": js.data}
