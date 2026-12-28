class_name MegaLook
extends Node3D
## Klär megahoppen på The Hill. Hopp med `name` i bandatan räknas som mega: en uppblåst båge med namnet vid ansatsen,
## flaggor, meterstreck i landningen, och gubben själv i fåtölj bredvid med en skylt. Texturerna ritas av tools/make_mega.py.

const SCALE := {"MORFAR": 5.2, "GAMMELMORFAR": 6.4} ## Gubbens storlek mot en människa
const SEAT := {"MORFAR": Vector2(-29.0, 26.0), "GAMMELMORFAR": Vector2(31.0, 28.0)} ## Fåtöljen: meter i sidled från mitten, meter efter läppen
const PRINT := {"MORFAR": Rect2(0.35, 0.25, 0.405, 0.25), "GAMMELMORFAR": Rect2(0.095, 0.5, 0.81, 0.25)} ## Namnet i mega_snow
var s: Scenery
var f: SnowField


## Granar får inte stå där gubbarna sitter, inte heller skymma dem för den som kommer uppifrån
static func keeps(c: Course, x: float, at: float) -> bool:
	for k in c.field.kickers:
		if k.title in SEAT:
			var p := Vector2(k.x + SEAT[k.title].x, k.lip + SEAT[k.title].y)
			if absf(at - p.y) < 9.0 and absf(x - p.x) < 9.0: return true
			if at > p.y - 45.0 and at < p.y and absf(x - lerpf(p.x, k.x, (p.y - at) / 90.0)) < 6.0: return true
	return false


static func mat(n: String) -> ShaderMaterial:
	if not Scenery._mats.has(n):
		var m := ShaderMaterial.new(); m.resource_name = n
		m.shader = load("res://shaders/prop_toon.gdshader" if Scenery._toon else "res://shaders/prop.gdshader")
		m.set_shader_parameter("tex", load(Scenery.TEX + n + ".png")); m.set_shader_parameter("rough", 0.75); m.set_shader_parameter("frost", 0.0)
		m.set_shader_parameter("bold", true); m.set_shader_parameter("glow", 0.42 if n == "mega_sheet" else 0.22) # de vänder sig uppåt backen och står i skugga
		Scenery._mats[n] = m
	return Scenery._mats[n]


func build(sc: Scenery) -> void:
	s = sc; f = sc.field
	if not f.kickers.any(func(k: SnowField.Kicker) -> bool: return k.title != ""): return
	s.add_child(self)
	var root: Node3D = (load("res://assets/models/hill_mega.glb") as PackedScene).instantiate()
	var mesh := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		for i in mi.mesh.get_surface_count(): mi.mesh.surface_set_material(i, mat(mi.mesh.surface_get_material(i).resource_name))
		mesh[str(mi.name)] = mi.mesh
	root.free()
	for k in f.kickers:
		if k.title == "": continue
		_arch(k, mesh["arch"]); _man(k, mesh[k.title.to_lower()]); _flags(k); _snow(k)


func _spot(x: float, at: float) -> Vector3:
	return Vector3(x, f.height(x, -at), -at)


func _add(m: Mesh, p: Vector3, size: Vector3, yaw := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = m; add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), p)
	return n


## Bågen går över hela pisten, så att räckena och boxarna på sidorna också ligger innanför
func _arch(k: SnowField.Kicker, m: Mesh) -> void:
	var at := k.s0 - 5.0; var w := f.half(at) - 1.6; var c := _spot(k.x, at); var high := 15.0
	c.y = minf(_spot(k.x - w, at).y, _spot(k.x + w, at).y) - 0.4
	_add(m, c, Vector3(w, high, high))
	for side: float in [-1.0, 1.0]: s.solid(_spot(k.x + side * w, at), Vector3(1.4, 5.0, 1.4))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES) # banderollen, svagt hängande, läsbar från båda håll
	var row := 0.0 if k.title == "MORFAR" else 0.125
	var half_ := w * 0.60; const N := 12; var top := c.y + high * 0.86
	for i in N:
		for back: bool in [false, true]:
			var q: Array[Vector3] = []; var uv: Array[Vector2] = []
			for e: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
				var t := e.x / N; var sag := 1.0 - pow(2.0 * t - 1.0, 2.0)
				q.append(Vector3(k.x + lerpf(-half_, half_, t), top - sag * 0.8 - e.y * half_ * 0.25, c.z + (-0.03 if back else 0.03) + sin(t * 9.0) * 0.12))
				uv.append(Vector2(1.0 - t if back else t, row + 0.001 + e.y * 0.123))
			_quad(st, q, uv, back)
	_commit(st, mat("mega_sheet"))


func _man(k: SnowField.Kicker, m: Mesh) -> void:
	var seat: Vector2 = SEAT[k.title]; var size: float = SCALE[k.title]; var at := k.lip + seat.y
	var p := _spot(k.x + seat.x, at); p.y = minf(p.y, f.height(p.x, p.z + size * 0.4)) - 0.1
	var look := Vector3(k.x, 0, -k.s0 + 25.0) - p # han tittar mot den som kommer
	_add(m, p, Vector3.ONE * size, atan2(look.x, look.z))
	s.solid(p, Vector3(1.2, 1.4, 1.2) * size, atan2(look.x, look.z))


## Höga flaggor längs rampen, små vimplar längs landningen
func _flags(k: SnowField.Kicker) -> void:
	var cloth := SurfaceTool.new(); cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole := SurfaceTool.new(); pole.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var x := k.x + side * (k.width + k.side + 0.9); var at := lerpf(k.s0 + 3.0, k.lip - 0.5, i / 3.0)
			_flag(cloth, pole, _spot(x, at), 5.6, 1.35, (n * 3 + (0 if k.title == "MORFAR" else 4)) % 8, side); n += 1
		for i in 9:
			var at := k.lip + 20.0 + i * 10.0; var x := k.x + side * (k.land_width + 1.4)
			_flag(cloth, pole, _spot(x, at), 1.9, 0.42, (i + (0 if k.title == "MORFAR" else 3)) % 8, side)
	_commit(cloth, mat("mega_sheet")); _commit(pole, Scenery.material("steel"))


func _flag(cloth: SurfaceTool, pole: SurfaceTool, p: Vector3, h: float, w: float, brand: int, side: float) -> void:
	var r := h * 0.008 + 0.012
	for a in 4: # stången
		var u := Vector3(cos(a * PI * 0.5), 0, sin(a * PI * 0.5)) * r; var v := Vector3(cos((a + 1) * PI * 0.5), 0, sin((a + 1) * PI * 0.5)) * r
		_quad(pole, [p + v + Vector3.UP * h, p + u + Vector3.UP * h, p + u - Vector3.UP * 0.5, p + v - Vector3.UP * 0.5], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], false)
	const N := 7
	for i in N:
		for back: bool in [false, true]:
			var q: Array[Vector3] = []; var uv: Array[Vector2] = []
			for e: Vector2 in [Vector2(0, i), Vector2(1, i), Vector2(1, i + 1), Vector2(0, i + 1)]:
				var t := e.y / N; var wide := w * (0.35 + 0.65 * smoothstep(0.0, 0.42, t)) * (1.0 - 0.35 * smoothstep(0.8, 1.0, t)) # rundad topp som en fjäder
				q.append(p + Vector3(side * e.x * wide, h * (1.0 - t * 0.84), sin(t * 7.0 + brand) * 0.10 * e.x * w + (-0.004 if back else 0.004)))
				var along := e.x if side > 0.0 else 1.0 - e.x
				uv.append(Vector2((brand + 0.02 + 0.96 * (1.0 - along if back else along)) / 8.0, 0.2505 + t * 0.374))
			_quad(cloth, q, uv, back != (side < 0.0))


## Namnet på rampen, meterstreck med siffror i landningen
func _snow(k: SnowField.Kicker) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: Rect2 = PRINT[k.title]; var w := k.width - 1.4; var long := w * 2.0 * r.size.y * 0.5 / r.size.x * (1.9 if k.title == "MORFAR" else 2.7) # utdraget, som text på en väg
	_print(st, Rect2(k.x - w, k.s0 + k.ramp * 0.42, w * 2.0, long), r)
	for d in range(30, 120, 10):
		var i := (d - 30) / 10; var at := k.lip + d; var half_ := k.land_width - 0.6
		_print(st, Rect2(k.x - half_, at, half_ * 2.0, 0.34), Rect2(0.05 if d < 80 else 0.55, 0.80, 0.3, 0.15))
		for side: float in [-1.0, 1.0]:
			_print(st, Rect2(k.x + side * (half_ - 1.5) - 1.3, at - 2.9, 2.6, 2.6), Rect2((i % 8) * 0.125, (i / 8) * 0.25, 0.125, 0.25))
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(Scenery.TEX + "mega_snow.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 1.0; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_commit(st, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## En bild lagd tätt mot snön. at = x, s (nedåt backen), bredd, längd. Överkanten av bilden hamnar längst ner i backen, så att den går att läsa på väg ner.
func _print(st: SurfaceTool, at: Rect2, uv: Rect2) -> void:
	var nx := maxi(2, int(at.size.x * 2.0)); var ns := maxi(1, int(at.size.y * 2.0))
	for i in nx:
		for j in ns:
			var q: Array[Vector3] = []; var t: Array[Vector2] = []
			for c: Vector2 in [Vector2(i, j + 1), Vector2(i + 1, j + 1), Vector2(i + 1, j), Vector2(i, j)]:
				var x := at.position.x + at.size.x * c.x / nx; var z := -(at.position.y + at.size.y * c.y / ns)
				q.append(Vector3(x, f.height(x, z) + 0.05, z)); t.append(uv.position + uv.size * Vector2(c.x / nx, 1.0 - c.y / ns))
			_quad(st, q, t, false)


## Hörn: uppe vänster, uppe höger, nere höger, nere vänster, sett framifrån (+z)
func _quad(st: SurfaceTool, q: Array[Vector3], uv: Array[Vector2], back: bool) -> void:
	var n := (q[1] - q[0]).cross(q[3] - q[0]).normalized() * (1.0 if back else -1.0)
	for i: int in ([0, 2, 1, 0, 3, 2] if back else [0, 1, 2, 0, 2, 3]):
		st.set_normal(n); st.set_color(Color.WHITE); st.set_uv(uv[i]); st.add_vertex(q[i])


func _commit(st: SurfaceTool, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; add_child(n)
	return n
