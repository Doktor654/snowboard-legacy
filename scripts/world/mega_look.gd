class_name MegaLook
extends Node3D
## Klär megahoppen på The Hill, diskret: namnet sprejat på rampen och en gubbe i fåtölj bredvid landningen.
## Hopp med `name` i bandatan räknas som mega. Texturerna ritas av tools/make_mega.py.

const MEN: Array[String] = ["MORFAR", "GAMMELMORFAR"] ## Vilka som sitter där. Tom lista tar bort dem, inget annat hänger på dem
const SCALE := {"MORFAR": 5.2, "GAMMELMORFAR": 6.4} ## Gubbens storlek mot en människa
const SEAT := {"MORFAR": Vector2(-30.0, -7.0), "GAMMELMORFAR": Vector2(-32.0, -7.0)} ## Fåtöljen: meter i sidled från mitten, meter efter läppen. På hyllan, där det är som plattast. Till vänster: på högra sidan går liften framför
const PRINT := {"MORFAR": Rect2(0.298, 0.0, 0.404, 0.5), "GAMMELMORFAR": Rect2(0.095, 0.5, 0.81, 0.5)} ## Namnet i mega_snow
var s: Scenery
var f: SnowField


## Granar får inte stå där gubbarna sitter, inte heller skymma dem för den som kommer uppifrån
static func keeps(c: Course, x: float, at: float) -> bool:
	for k in c.field.kickers:
		if k.title in MEN:
			var p := Vector2(k.x + SEAT[k.title].x, k.lip + SEAT[k.title].y)
			if absf(at - p.y) < 9.0 and absf(x - p.x) < 9.0: return true
			if at > p.y - 45.0 and at < p.y and absf(x - lerpf(p.x, k.x, (p.y - at) / 90.0)) < 6.0: return true
	return false


static func mat(n: String) -> ShaderMaterial:
	if not Scenery._mats.has(n):
		var m := ShaderMaterial.new(); m.resource_name = n
		m.shader = load("res://shaders/prop_toon.gdshader" if Scenery._toon else "res://shaders/prop.gdshader")
		m.set_shader_parameter("tex", load(Scenery.TEX + n + ".png")); m.set_shader_parameter("rough", 0.75); m.set_shader_parameter("frost", 0.0)
		m.set_shader_parameter("bold", true); m.set_shader_parameter("glow", 0.42 if n == "mega_sign" else 0.22) # de vänder sig uppåt backen och sitter i skugga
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
		_name(k)
		if k.title in MEN: _man(k, mesh[k.title.to_lower()])


func _man(k: SnowField.Kicker, m: Mesh) -> void:
	var seat: Vector2 = SEAT[k.title]; var size: float = SCALE[k.title]; var at := k.lip + seat.y; var x := k.x + seat.x
	var p := Vector3(x, f.height(x, -at), -at)
	for q: Vector2 in [Vector2(-0.6, -0.6), Vector2(0.6, -0.6), Vector2(-0.6, 0.6), Vector2(0.6, 0.6)]: p.y = minf(p.y, f.height(p.x + q.x * size, p.z + q.y * size) + 0.05) # inga ben i luften
	var look := Vector3(k.x, 0, -k.lip + 60.0) - p # han tittar mot den som kommer
	var n := MeshInstance3D.new(); n.mesh = m; add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, atan2(look.x, look.z)).scaled_local(Vector3.ONE * size), p)
	s.solid(p, Vector3(1.2, 1.4, 1.2) * size, atan2(look.x, look.z))


## Namnet på rampen, lagt tätt mot snön och utdraget på längden som text på en väg
func _name(k: SnowField.Kicker) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: Rect2 = PRINT[k.title]; var w := k.width - 1.6
	var long := w * 2.0 * r.size.y * 0.25 / r.size.x * (1.9 if k.title == "MORFAR" else 2.7); var from := k.s0 + k.ramp * 0.46
	var nx := int(w * 4.0); var ns := int(long * 2.0)
	for i in nx:
		for j in ns:
			for c: Vector2 in [Vector2(i, j + 1), Vector2(i + 1, j + 1), Vector2(i + 1, j), Vector2(i, j + 1), Vector2(i + 1, j), Vector2(i, j)]:
				var x := k.x + lerpf(-w, w, c.x / nx); var z := -(from + long * c.y / ns)
				st.set_normal(f.normal(x, z)); st.set_uv(r.position + r.size * Vector2(c.x / nx, 1.0 - c.y / ns))
				st.add_vertex(Vector3(x, f.height(x, z) + 0.05, z))
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(Scenery.TEX + "mega_snow.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 1.0; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = m; add_child(n)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
