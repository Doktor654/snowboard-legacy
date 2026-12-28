class_name Comic
extends MeshInstance3D
## Tecknad stil på hela spelet: tusch, solkant, raster i skuggor (comic.gdshader och snow.gdshader), tvåfärgade granar och saker
## (prop_toon.gdshader) och tecknade berg och moln (sky.gdshader). Slås av och på med Cartoon i inställningarna.

const STYLE := {"ink": 1.0, "ink_world": 0.9, "rim": 0.9, "cel": 0.8, "dots": 0.7, "ink_width": 3.4}
const KEYS := ["ink", "ink_world", "rim", "cel", "dots", "burst", "ink_width"]

var rider: RiderBody
var vis: RiderVisual
var atmo: Atmosphere
var terrain: Terrain
var scenery: Scenery
var mat: ShaderMaterial


func setup(r: RiderBody, v: RiderVisual, a: Atmosphere, t: Terrain, sc: Scenery) -> void:
	rider = r; vis = v; atmo = a; terrain = t; scenery = sc
	process_mode = PROCESS_MODE_ALWAYS
	mesh = QuadMesh.new()
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/comic.gdshader")
	mat.render_priority = -128
	mat.set_shader_parameter("noise_tex", _noise())
	material_override = mat
	extra_cull_margin = 16000.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.set_shader_parameter("deep", 1.0 if t.field.deep > 0.0 else 0.0)
	mat.set_shader_parameter("rim_dir", Atmosphere.sun_dir())
	mat.set_shader_parameter("sun_dir", Atmosphere.key_dir())
	if not Atmosphere.city and Atmosphere.hour != "day":
		mat.set_shader_parameter("rim_color", Atmosphere.HOURS[Atmosphere.hour].rim)
		terrain.set_snow("raster_color", Atmosphere.HOURS[Atmosphere.hour].raster)
		if Atmosphere.night: terrain.set_snow("lamp_calm", 1.0)
		if Atmosphere.HOURS[Atmosphere.hour].has("murk"):
			var e := atmo.env; var murk := Vector4(e.fog_depth_begin, e.fog_depth_end, e.fog_depth_curve, e.fog_density)
			var inks: Array[ShaderMaterial] = [mat]
			for i: MeshInstance3D in [scenery.ink] + scenery.ink.find_children("*", "MeshInstance3D", true, false):
				if i.material_override is ShaderMaterial: inks.append(i.material_override)
			for m in inks:
				m.set_shader_parameter("murk", murk)
				if Atmosphere.hour == "black": m.set_shader_parameter("ink_col", Vector3(0.0003, 0.0004, 0.001)) # annars lyser tuschen mot mörkret
	elif Atmosphere.city:
		mat.set_shader_parameter("rim_color", Vector3(0.45, 0.85, 1.45))
		terrain.set_snow("raster_color", Vector3(0.10, 0.09, 0.30))
	var roof: ShaderMaterial = Scenery._mats.get("cave_top") # snön ovanpå tunneln har ett eget material
	if roof and not Atmosphere.city:
		roof.set_shader_parameter("raster_color", Atmosphere.HOURS[Atmosphere.hour].get("raster", Vector3(0.10, 0.20, 0.42)))
		roof.set_shader_parameter("lamp_calm", 1.0 if Atmosphere.night else 0.0)
	set_style(STYLE)
	enable(Game.data.toon)


## Slumptal i två kanaler, för linjernas vingel
func _noise() -> ImageTexture:
	var r := RandomNumberGenerator.new(); r.seed = 3
	var b := PackedByteArray(); b.resize(64 * 64 * 2)
	for i in b.size(): b[i] = r.randi() % 256
	return ImageTexture.create_from_image(Image.create_from_data(64, 64, false, Image.FORMAT_RG8, b))


func enable(on: bool) -> void:
	visible = on
	set_process(on)
	atmo.sky.set_shader_parameter("toon", 1.0 if on else 0.0)
	Scenery.set_toon(on)
	scenery.ink.visible = on
	terrain.set_snow("toon", 1.0 if on else 0.0)
	atmo.env.ssao_enabled = not on # syns inte bredvid tuschen
	if on: _process(0.0)


## De andra åkarna som är i bild får samma tusch, kantljus och skugga. Skärmplatsen räknas här, så att shadern bara
## gör det dyra i rutan runt var och en.
func crew(list: Array[Rival]) -> void:
	var n := mini(list.size(), Rivals.INK) if visible else 0
	var cam := get_viewport().get_camera_3d()
	if cam == null: n = 0
	mat.set_shader_parameter("crew_n", n)
	if n == 0: return
	var at := PackedVector4Array(); var on := PackedVector4Array(); var snow := PackedVector4Array()
	at.resize(Rivals.INK); on.resize(Rivals.INK); snow.resize(Rivals.INK)
	var size := get_viewport().get_visible_rect().size
	for i in n:
		var f := list[i].vis.global_position; var p := f + Vector3(0, 0.75, 0)
		var z := -(cam.global_transform.affine_inverse() * p).z
		var q := cam.unproject_position(p) / size
		at[i] = Vector4(p.x, p.y, p.z, z)
		on[i] = Vector4(q.x, q.y, 0.5 / tan(deg_to_rad(cam.fov * 0.5)) * 1.7 / maxf(z - 1.0, 0.4) if z > 0.0 else 0.0, 0.0)
		var g := list[i].field.normal(f.x, f.z)
		snow[i] = Vector4(g.x, g.y, g.z, g.dot(Vector3(f.x, list[i].field.height(f.x, f.z) - list[i].sunk, f.z)))
	mat.set_shader_parameter("crew_at", at); mat.set_shader_parameter("crew_on", on); mat.set_shader_parameter("crew_snow", snow)


func set_style(d: Dictionary) -> void:
	for k: String in KEYS:
		mat.set_shader_parameter(k, d.get(k, STYLE.ink_width if k == "ink_width" else 0.0))


func _process(_dt: float) -> void:
	var p := vis.global_position
	var cam := get_viewport().get_camera_3d()
	if cam: mat.set_shader_parameter("near_plane", cam.near)
	mat.set_shader_parameter("rider", p + Vector3(0, 0.75, 0))
	if rider.field:
		mat.set_shader_parameter("ground_p", Vector3(p.x, rider.field.height(p.x, p.z) - rider.sunk, p.z))
		mat.set_shader_parameter("ground_n", rider.field.normal(p.x, p.z))
