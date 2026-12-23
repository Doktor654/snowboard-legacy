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
	material_override = mat
	extra_cull_margin = 16000.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.set_shader_parameter("rim_dir", Atmosphere.sun_dir())
	mat.set_shader_parameter("sun_dir", Atmosphere.key_dir())
	if Atmosphere.night:
		mat.set_shader_parameter("rim_color", Vector3(0.45, 0.85, 1.45))
		terrain.set_snow("raster_color", Vector3(0.10, 0.09, 0.30))
	set_style(STYLE)
	enable(Game.data.toon)


func enable(on: bool) -> void:
	visible = on
	set_process(on)
	atmo.sky.set_shader_parameter("toon", 1.0 if on else 0.0)
	Scenery.set_toon(on)
	scenery.ink.visible = on
	terrain.set_snow("toon", 1.0 if on else 0.0)
	atmo.env.ssao_enabled = not on # syns inte bredvid tuschen
	if on: _process(0.0)


func set_style(d: Dictionary) -> void:
	for k: String in KEYS:
		mat.set_shader_parameter(k, d.get(k, STYLE.ink_width if k == "ink_width" else 0.0))


func _process(_dt: float) -> void:
	var p := vis.global_position
	var cam := get_viewport().get_camera_3d()
	if cam: mat.set_shader_parameter("near_plane", cam.near)
	mat.set_shader_parameter("rider", p + Vector3(0, 0.75, 0))
	if rider.field:
		mat.set_shader_parameter("ground_p", Vector3(p.x, rider.field.height(p.x, p.z), p.z))
		mat.set_shader_parameter("ground_n", rider.field.normal(p.x, p.z))
