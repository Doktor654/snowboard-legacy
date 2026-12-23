class_name TownMesh
extends RefCounted
## Samlar många små former till ett enda nät. at = den lokala ramen: x åt höger, y uppåt, z ut mot betraktaren.

enum {FLAT, BRICK, PLASTER, GLASS, TOWER, SNOW, AWNING, TILES, SHOP, METAL, WOOD}
static var atlas := {}
var at := Transform3D()
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
var u := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array()


## Hörnen moturs sett utifrån med början nere till vänster
func quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, pat := 0, seed_ := 0.0, uv := Rect2(0, 0, 1, 1)) -> void:
	var i := v.size()
	var nn := (at.basis * (p1 - p0).cross(p3 - p0)).normalized()
	v.append(at * p0); v.append(at * p1); v.append(at * p2); v.append(at * p3)
	var s := Vector2(pat, seed_)
	for k in 4: n.append(nn); c.append(col); u2.append(s)
	u.append(uv.position); u.append(uv.position + Vector2(uv.size.x, 0)); u.append(uv.end); u.append(uv.position + Vector2(0, uv.size.y))
	ix.append(i); ix.append(i + 3); ix.append(i + 2); ix.append(i); ix.append(i + 2); ix.append(i + 1)


func tri(p0: Vector3, p1: Vector3, p2: Vector3, col: Color, pat := 0, seed_ := 0.0) -> void:
	var i := v.size()
	var nn := (at.basis * (p1 - p0).cross(p2 - p0)).normalized()
	for p: Vector3 in [p0, p1, p2]:
		v.append(at * p); n.append(nn); c.append(col); u2.append(Vector2(pat, seed_)); u.append(Vector2(p.x, p.y))
	ix.append(i); ix.append(i + 2); ix.append(i + 1)


## Låda från hörnet a till hörnet b. skip: "b" baksida, "u" undersida, "t" ovansida, "s" sidor. Mönstret följer meter med y = 0 i ramens botten.
func box(a: Vector3, b: Vector3, col: Color, pat := 0, seed_ := 0.0, skip := "") -> void:
	var w := b.x - a.x; var h := b.y - a.y; var d := b.z - a.z
	quad(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), b, Vector3(a.x, b.y, b.z), col, pat, seed_, Rect2(a.x, a.y, w, h))
	if not skip.contains("b"): quad(Vector3(b.x, a.y, a.z), a, Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), col, pat, seed_, Rect2(0, a.y, w, h))
	if not skip.contains("s"):
		quad(Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), b, col, pat, seed_, Rect2(0, a.y, d, h))
		quad(a, Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z), col, pat, seed_, Rect2(0, a.y, d, h))
	if not skip.contains("t"): quad(Vector3(a.x, b.y, b.z), b, Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), col, SNOW if pat == SNOW else 0, seed_)
	if not skip.contains("u"): quad(a, Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), col, SNOW if pat == SNOW else 0, seed_)


## Stående rör eller kon mellan två höjder
func cyl(p: Vector3, r0: float, r1: float, h: float, k: int, col: Color, pat := 0, top := true) -> void:
	for i in k:
		var a := TAU * i / k; var b := TAU * (i + 1) / k
		var d0 := Vector3(sin(a), 0, cos(a)); var d1 := Vector3(sin(b), 0, cos(b)); var up := Vector3.UP * h
		if r1 <= 0.001: tri(p + d0 * r0, p + d1 * r0, p + up, col, pat)
		else:
			quad(p + d0 * r0, p + d1 * r0, p + d1 * r1 + up, p + d0 * r1 + up, col, pat, 0.0, Rect2(a * r0, 0, (b - a) * r0, h))
			if top: tri(p + d0 * r1 + up, p + d1 * r1 + up, p + up, col, SNOW if pat == SNOW else 0)


## Rak balk mellan två punkter i ramen
func beam(a: Vector3, b: Vector3, r: float, col: Color, pat := 0) -> void:
	var f := (b - a).normalized()
	var side := f.cross(Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT).normalized() * r; var up := side.cross(f).normalized() * r
	var o := [-side - up, side - up, side + up, -side + up]
	for i in 4: quad(b + o[i], b + o[(i + 1) % 4], a + o[(i + 1) % 4], a + o[i], col, pat)


## Mjuk vall längs punkterna p med radien r, halvrund uppåt
func ridge(p: Array[Vector3], r: Array[float], col: Color, pat := 0) -> void:
	var k := 8; var i0 := v.size()
	for i in p.size():
		var f := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]); f.y = 0.0; var side := f.normalized().cross(Vector3.UP)
		for j in k + 1:
			var a := PI * j / k; var d := side * cos(a) + Vector3.UP * sin(a) * 0.72
			v.append(at * (p[i] + d * r[i])); n.append((at.basis * (side * cos(a) + Vector3.UP * (sin(a) + 0.15))).normalized()); c.append(col); u.append(Vector2(i, j)); u2.append(Vector2(pat, 0))
			if i > 0 and j > 0:
				var q := i0 + i * (k + 1) + j; var o := q - k - 1
				ix.append_array([o - 1, q, q - 1, o - 1, o, q])


## Åttahörning, till lampor och glober
func gem(p: Vector3, r: float, col: Color) -> void:
	for q in 4:
		var a := q * PI / 2.0; var d0 := Vector3(sin(a), 0, cos(a)) * r; var d1 := Vector3(cos(a), 0, -sin(a)) * r
		tri(p + d0, p + d1, p + Vector3.UP * r, col); tri(p + d1, p + d0, p - Vector3.UP * r, col)


## Bild ur skyltarket, mitt i p, w meter bred, vänd längs ramens z
func pic(id: String, p: Vector3, w: float, glow := 0.0, flick := 0.0, tint := Color.WHITE) -> void:
	if atlas.is_empty(): atlas = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_atlas.json"))
	var r: Array = atlas[id]
	var hw := w * 0.5; var hh: float = hw / r[4]
	quad(p + Vector3(-hw, -hh, 0), p + Vector3(hw, -hh, 0), p + Vector3(hw, hh, 0), p + Vector3(-hw, hh, 0), Color(tint, glow / 4.0), 0, flick, Rect2(r[0], r[1] + r[3], r[2], -r[3]))


static func aspect(id: String) -> float:
	if atlas.is_empty(): atlas = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_atlas.json"))
	return atlas[id][4]


## Sken: en ruta som alltid vänder sig mot kameran, se town_glow.gdshader
func glow(p: Vector3, size: Vector2, col: Color) -> void:
	var i := v.size()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		v.append(at * p); n.append(Vector3.UP); c.append(col); u.append(q); u2.append(size)
	ix.append(i); ix.append(i + 3); ix.append(i + 2); ix.append(i); ix.append(i + 2); ix.append(i + 1)


func commit(parent: Node3D, m: Material, shadow := false) -> MeshInstance3D:
	if v.is_empty(): return null
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 2 # åkarens eget ljus träffar bara lager 1
	parent.add_child(mi)
	return mi
