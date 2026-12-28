class_name Atmosphere
extends Node3D
## Sol, himmel, dimma och bildfilter. Hur bilden ser ut väljs i inställningarna, se LOOKS.

const SUN := Vector3(-21, 128, 0) ## Solens vinkel i grader
const EXTRA_GRAIN := 0.0425 ## kornet som läggs till när inställningen går över 10

## Grunden: utseendet från runda 2. De andra skriver bara över det som skiljer.
## Nycklarna env_ hör till Environment, sky_ till sky.gdshader och post_ till post.gdshader.
const BASE := {
	"name": "Classic", "sun": Color("ffd9a0"), "sun_energy": 1.9,
	"env_ambient_light_color": Color("7f9bd0"), "env_ambient_light_energy": 0.78,
	"env_tonemap_mode": Environment.TONE_MAPPER_FILMIC, "env_tonemap_white": 2.3, "env_tonemap_exposure": 1.0,
	"env_fog_light_color": Color("e6c096"), "env_fog_light_energy": 0.95, "env_fog_density": 0.88,
	"env_fog_depth_begin": 30.0, "env_fog_depth_end": 620.0, "env_fog_depth_curve": 0.9, "env_fog_sun_scatter": 0.18,
	"env_glow_intensity": 0.55, "env_glow_bloom": 0.0, "env_glow_hdr_threshold": 1.05,
	"sky_zenith": Color(0.30, 0.46, 0.70), "sky_mid": Color(0.74, 0.73, 0.72), "sky_horizon": Color(0.98, 0.80, 0.58),
	"sky_haze": Color(0.90, 0.74, 0.57), "sky_haze_amount": 1.0, "sky_sun_glow": Vector3(1.0, 0.72, 0.38),
	"sky_cloud": Vector3(1.0, 0.86, 0.70), "sky_clouds": 0.55,
	"sky_peak_lit": Vector3(1.0, 0.86, 0.70), "sky_peak_shade": Vector3(0.42, 0.45, 0.58),
	"post_sharpen": 0.8, "post_saturation": 0.90, "post_contrast": 0.35, "post_dark": Vector3(0.10, 0.12, 0.17),
	"post_light": Vector3(1.0, 0.955, 0.86), "post_tint": 0.27, "post_vignette": 0.42, "post_grain": 0.0425,
}
## Natten i Slaskköping läggs ovanpå den valda looken: mörk lila himmel, blått månljus och varmt sken från staden
const MOON := Vector3(-40, 197, 0)
const KEY := Vector3(-38, -35, 0) ## På natten: ett eget ljus snett bakifrån som bara åkaren får
const NIGHT := {
	"sun": Color("9db4ff"), "sun_energy": 0.40, "env_ambient_light_color": Color("5b52c9"), "env_ambient_light_energy": 0.40,
	"env_fog_light_color": Color("43288a"), "env_fog_light_energy": 0.85, "env_fog_depth_begin": 70.0, "env_fog_depth_end": 560.0, "env_fog_depth_curve": 1.4, "env_fog_density": 0.80, "env_fog_sun_scatter": 0.0,
	"env_glow_intensity": 0.75, "env_glow_bloom": 0.02, "env_glow_hdr_threshold": 1.0,
	"sky_zenith": Color(0.055, 0.050, 0.20), "sky_mid": Color(0.17, 0.11, 0.42), "sky_horizon": Color(0.80, 0.33, 0.50), "sky_haze": Color(0.44, 0.24, 0.56), "sky_haze_amount": 0.6,
	"sky_cloud": Vector3(0.105, 0.060, 0.24), "sky_clouds": 0.75, "sky_peak_lit": Vector3(0.10, 0.07, 0.25), "sky_peak_shade": Vector3(0.050, 0.026, 0.14), "sky_night": 1.0,
	"post_dark": Vector3(0.02, 0.0, 0.10), "post_light": Vector3(1.0, 0.98, 0.98), "post_vignette": 0.20,
}
## Tid på dygnet, väljs med banan. Läggs ovanpå den valda looken. "day" är spelet som det alltid sett ut.
## at = solens (eller månens) vinkel, rim = kantljuset, raster = prickarna i snöns skuggor
const HOURS := {
	"morning": {"name": "Morning", "at": Vector3(-15, -138, 0), "rim": Vector3(1.35, 0.62, 0.48), "raster": Vector3(0.16, 0.18, 0.40), "look": {
		"sun": Color("ffb488"), "sun_energy": 1.85, "env_ambient_light_color": Color("7f9ff0"), "env_ambient_light_energy": 0.72,
		"env_fog_light_color": Color("d8b8e8"), "env_fog_light_energy": 0.95, "env_fog_depth_begin": 40.0, "env_fog_depth_end": 640.0, "env_fog_depth_curve": 1.3, "env_fog_density": 0.90, "env_fog_sun_scatter": 0.10,
		"sky_zenith": Color(0.22, 0.42, 0.82), "sky_mid": Color(0.66, 0.66, 0.94), "sky_horizon": Color(1.0, 0.70, 0.62), "sky_haze": Color(0.88, 0.72, 0.90), "sky_haze_amount": 0.8,
		"sky_sun_glow": Vector3(1.0, 0.55, 0.42), "sky_cloud": Vector3(1.0, 0.74, 0.70), "sky_clouds": 0.7, "sky_peak_lit": Vector3(1.0, 0.72, 0.66), "sky_peak_shade": Vector3(0.32, 0.34, 0.70),
		"sky_sun_size": 0.034, "sky_sun_color": Vector3(1.0, 0.86, 0.66)}},
	"day": {"name": "Day", "at": SUN, "look": {}},
	# tjock dimma: himlen och bergen är borta, backen kommer fram ur det vita
	"fog": {"name": "Fog", "at": SUN, "rim": Vector3(0.62, 0.70, 0.82), "raster": Vector3(0.24, 0.32, 0.46), "murk": true, "look": {
		"sun": Color("fff2dc"), "sun_energy": 0.92, "env_ambient_light_color": Color("a9bfde"), "env_ambient_light_energy": 0.92,
		"env_fog_light_color": Color("cdd9e6"), "env_fog_light_energy": 1.0, "env_fog_depth_begin": 9.0, "env_fog_depth_end": 150.0, "env_fog_depth_curve": 0.75, "env_fog_density": 1.0, "env_fog_sun_scatter": 0.0,
		"sky_clouds": 0.0, "sky_haze_amount": 1.0, "sky_veil": Color("cdd9e6"), "sky_veil_low": 1.0, "sky_veil_high": 0.88, "sky_sun_glow": Vector3(0.9, 0.8, 0.6)}},
	"sunset": {"name": "Sunset", "at": Vector3(-12, 163, 0), "rim": Vector3(1.6, 0.52, 0.10), "raster": Vector3(0.20, 0.10, 0.36), "look": {
		"sun": Color("ffa24a"), "sun_energy": 2.0, "env_ambient_light_color": Color("6a68d0"), "env_ambient_light_energy": 0.62,
		"env_fog_light_color": Color("d07a8c"), "env_fog_light_energy": 0.90, "env_fog_depth_begin": 50.0, "env_fog_depth_end": 620.0, "env_fog_depth_curve": 1.3, "env_fog_density": 0.90, "env_fog_sun_scatter": 0.10,
		"env_glow_intensity": 0.7, "sky_zenith": Color(0.16, 0.14, 0.46), "sky_mid": Color(0.80, 0.30, 0.46), "sky_horizon": Color(1.0, 0.56, 0.16), "sky_haze": Color(0.86, 0.42, 0.44), "sky_haze_amount": 0.85,
		"sky_sun_glow": Vector3(1.0, 0.42, 0.10), "sky_cloud": Vector3(1.0, 0.42, 0.34), "sky_clouds": 0.85, "sky_peak_lit": Vector3(1.0, 0.44, 0.28), "sky_peak_shade": Vector3(0.24, 0.10, 0.36),
		"sky_sun_size": 0.052, "sky_sun_color": Vector3(1.0, 0.74, 0.26)}},
	"night": {"name": "Night", "at": MOON_WILD, "rim": Vector3(0.45, 0.85, 1.45), "raster": Vector3(0.035, 0.05, 0.16), "look": {
		"sun": Color("9fc0ff"), "sun_energy": 0.27, "env_ambient_light_color": Color("3f5cc4"), "env_ambient_light_energy": 0.20,
		"env_fog_light_color": Color("22386f"), "env_fog_light_energy": 0.80, "env_fog_depth_begin": 50.0, "env_fog_depth_end": 560.0, "env_fog_depth_curve": 1.2, "env_fog_density": 0.88, "env_fog_sun_scatter": 0.0,
		"env_glow_intensity": 0.75, "env_glow_bloom": 0.02, "env_glow_hdr_threshold": 1.0,
		"sky_zenith": Color(0.020, 0.045, 0.16), "sky_mid": Color(0.055, 0.13, 0.34), "sky_horizon": Color(0.14, 0.34, 0.56), "sky_haze": Color(0.10, 0.20, 0.44), "sky_haze_amount": 0.7,
		"sky_cloud": Vector3(0.045, 0.085, 0.22), "sky_clouds": 0.6, "sky_peak_lit": Vector3(0.11, 0.18, 0.40), "sky_peak_shade": Vector3(0.022, 0.042, 0.15), "sky_night": 1.0, "sky_wild": 1.0,
		"post_dark": Vector3(0.0, 0.01, 0.08), "post_light": Vector3(0.96, 0.99, 1.0), "post_vignette": 0.22}},
	# mulen natt utan måne: allt utanför pannlampans ljus försvinner i mörkret. key = åkarens eget ljus, lamp = lampan når längre
	"black": {"name": "Pitch black", "at": MOON_WILD, "rim": Vector3(0.10, 0.15, 0.26), "raster": Vector3(0.002, 0.003, 0.010), "murk": true, "key": 0.16, "lamp": true, "look": {
		"sun": Color("8fb0ff"), "sun_energy": 0.014, "env_ambient_light_color": Color("4a66c0"), "env_ambient_light_energy": 0.022,
		"env_fog_light_color": Color("04060d"), "env_fog_light_energy": 1.0, "env_fog_depth_begin": 10.0, "env_fog_depth_end": 85.0, "env_fog_depth_curve": 0.9, "env_fog_density": 1.0, "env_fog_sun_scatter": 0.0,
		"env_glow_intensity": 0.75, "env_glow_bloom": 0.02, "env_glow_hdr_threshold": 1.0,
		"sky_clouds": 0.0, "sky_haze_amount": 1.0, "sky_veil": Color("04060d"), "sky_veil_low": 1.0, "sky_veil_high": 1.0, "sky_night": 1.0, "sky_wild": 1.0,
		"post_dark": Vector3(0.0, 0.0, 0.02), "post_light": Vector3(1.0, 0.99, 0.96), "post_vignette": 0.30}},
}
const MOON_WILD := Vector3(-16, 158, 0)
const DEFAULT := "punchy"
const LOOKS := {
	"punchy": { # spelomslag från tidigt 2000-tal: varm sol, knallblå skuggor
		"name": "Punchy", "sun": Color("ffe6a6"), "sun_energy": 2.0, "env_ambient_light_color": Color("6596de"), "env_ambient_light_energy": 0.84,
		"env_fog_light_color": Color("8fb8f0"), "env_fog_depth_begin": 60.0, "env_fog_depth_end": 640.0, "env_fog_depth_curve": 1.8, "env_fog_density": 0.95, "env_fog_sun_scatter": 0.25,
		"sky_zenith": Color(0.05, 0.24, 0.72), "sky_mid": Color(0.26, 0.58, 0.94), "sky_horizon": Color(0.98, 0.84, 0.60), "sky_haze": Color(0.60, 0.76, 0.96), "sky_haze_amount": 0.65,
		"sky_cloud": Vector3(1.0, 0.95, 0.86), "sky_clouds": 0.8, "sky_peak_lit": Vector3(1.0, 0.90, 0.74), "sky_peak_shade": Vector3(0.16, 0.30, 0.66),
		"post_saturation": 1.30, "post_contrast": 0.55, "post_dark": Vector3(0.0, 0.04, 0.12), "post_light": Vector3(1.0, 1.0, 0.98), "post_tint": 0.30, "post_vignette": 0.12, "post_grain": 0.0,
	},
	"classic": {},
	"clean": { # dagsljus utan filter
		"name": "Clean", "sun": Color("fff0d2"), "env_ambient_light_color": Color("9bb3d2"), "env_ambient_light_energy": 0.80,
		"env_fog_light_color": Color("c9d6e6"), "env_fog_depth_begin": 60.0, "env_fog_depth_end": 640.0, "env_fog_depth_curve": 1.7, "env_fog_density": 0.96, "env_fog_sun_scatter": 0.05,
		"sky_zenith": Color(0.24, 0.44, 0.74), "sky_mid": Color(0.60, 0.74, 0.88), "sky_horizon": Color(0.86, 0.90, 0.93), "sky_haze": Color(0.78, 0.84, 0.91), "sky_haze_amount": 0.75,
		"sky_sun_glow": Vector3(1.0, 0.86, 0.62), "sky_cloud": Vector3(0.95, 0.96, 1.0), "sky_clouds": 0.6, "sky_peak_lit": Vector3(0.95, 0.94, 0.95), "sky_peak_shade": Vector3(0.36, 0.46, 0.64),
		"post_saturation": 1.04, "post_contrast": 0.22, "post_tint": 0.0, "post_vignette": 0.0, "post_grain": 0.0,
	},
	"tape": { # videokamera 2001: grönkall, urblekt, lyfta svärtor
		"name": "Skate tape", "sun": Color("fff0cc"), "sun_energy": 2.0, "env_ambient_light_color": Color("86aab4"), "env_ambient_light_energy": 0.80,
		"env_fog_light_color": Color("bccac4"), "env_fog_depth_begin": 50.0, "env_fog_depth_end": 620.0, "env_fog_depth_curve": 1.5, "env_fog_density": 0.95, "env_fog_sun_scatter": 0.05,
		"sky_zenith": Color(0.38, 0.54, 0.62), "sky_mid": Color(0.62, 0.72, 0.73), "sky_horizon": Color(0.82, 0.86, 0.80), "sky_haze": Color(0.72, 0.78, 0.75), "sky_haze_amount": 0.8,
		"sky_sun_glow": Vector3(0.9, 0.88, 0.62), "sky_cloud": Vector3(0.88, 0.94, 0.88), "sky_clouds": 0.5, "sky_peak_lit": Vector3(0.88, 0.92, 0.86), "sky_peak_shade": Vector3(0.36, 0.45, 0.48),
		"post_saturation": 0.72, "post_contrast": 0.70, "post_dark": Vector3(0.14, 0.20, 0.19), "post_light": Vector3(0.96, 1.0, 0.91), "post_tint": 0.36, "post_vignette": 0.25, "post_grain": 0.028,
	},
	"bluebird": { # kall klar morgon, inga moln
		"name": "Bluebird", "sun": Color("fcf4e8"), "sun_energy": 1.9, "env_ambient_light_color": Color("689fe6"), "env_ambient_light_energy": 0.84,
		"env_fog_light_color": Color("a9caf0"), "env_fog_depth_begin": 70.0, "env_fog_depth_end": 640.0, "env_fog_depth_curve": 2.0, "env_fog_density": 0.96, "env_fog_sun_scatter": 0.0,
		"sky_zenith": Color(0.04, 0.21, 0.58), "sky_mid": Color(0.22, 0.52, 0.88), "sky_horizon": Color(0.68, 0.85, 0.98), "sky_haze": Color(0.66, 0.80, 0.95), "sky_haze_amount": 0.6,
		"sky_sun_glow": Vector3(0.85, 0.92, 1.0), "sky_clouds": 0.0, "sky_peak_lit": Vector3(0.90, 0.95, 1.0), "sky_peak_shade": Vector3(0.24, 0.40, 0.68),
		"post_saturation": 1.0, "post_contrast": 0.30, "post_dark": Vector3(0.0, 0.05, 0.12), "post_light": Vector3(0.92, 0.98, 1.0), "post_tint": 0.18, "post_vignette": 0.0, "post_grain": 0.0,
	},
}

static var night := false ## Mörkt: lampor och egna ljus tänds. Sätts innan världen byggs, se choose
static var hour := "day" ## Nyckel i HOURS. Gatan är alltid natt och har sin egen
static var city := false
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var post: ColorRect
var look := {}
var rider: RiderBody ## Vid en krasch försvinner färgen tills hen är på benen igen
var numb := 0.0


## Riktningen mot solen, för snöns egna skuggor
## Ljuset åkaren formas av
static func key_dir() -> Vector3:
	return Basis.from_euler((KEY if night else sun_at()) * PI / 180.0).z


static func sun_dir() -> Vector3:
	return Basis.from_euler(sun_at() * PI / 180.0).z


static func sun_at() -> Vector3:
	return MOON if city else HOURS[hour].at


## Vilken tid banan har. Gatan går inte att ändra.
static func hour_of(course: String) -> String:
	if course == "street": return "night"
	var h := str((Game.data.hours as Dictionary).get(course, "day")) if Game.data.hours is Dictionary else "day"
	return h if HOURS.has(h) else "day"


## Anropas innan banan byggs
static func choose(course: String) -> void:
	hour = hour_of(course); city = course == "street"; night = hour in ["night", "black"]


func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = sun_at()
	sun.light_angular_distance = 0.0 # halvskuggor blir korniga och hoppar mellan skuggkartorna
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.055
	sun.directional_shadow_split_2 = 0.16
	sun.directional_shadow_split_3 = 0.42
	sun.shadow_blur = 2.2
	add_child(sun)
	if night:
		var k := DirectionalLight3D.new()
		k.rotation_degrees = KEY; k.light_color = Color("ffe2c4") if city else Color("c4d8ff"); k.light_energy = 1.2 if city else HOURS[hour].get("key", 0.75); k.light_cull_mask = 1; k.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		add_child(k)
	env = Environment.new()
	var s := Sky.new()
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cl := CanvasLayer.new()
	cl.layer = 5 # under HUD och menyer, så att deras färger aldrig ändras
	add_child(cl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/post.gdshader")
	post.material = pm
	cl.add_child(post)
	set_look(Game.data.picture)
	set_quality(Game.data.quality)
	get_viewport().size_changed.connect(_fit_scale)
	get_viewport().use_debanding = true # himlen är en mjuk övertoning, och de flesta lookerna saknar korn som döljer stegen


func _process(dt: float) -> void:
	if rider == null:
		return
	var down := rider.state == RiderBody.State.BAIL
	var was := numb
	numb = move_toward(numb, 1.0 if down else 0.0, dt / (0.10 if down else 0.9))
	if numb != was:
		(post.material as ShaderMaterial).set_shader_parameter("numb", smoothstep(0.0, 1.0, numb))


## Hur tungt spelet är för grafikkortet. High är spelets riktiga utseende, de andra är för svagare datorer.
## lines = så många rader 3D-bilden ritas med som mest (0 = skärmens egna), den skalas sedan upp skarpt. HUD och menyer är alltid i full upplösning.
## trees = hur långt bort granarna är riktiga modeller, längre bort är de impostorbilder (Scenery.plant).
const QUALITY: Array[Dictionary] = [
	{"name": "Low", "lines": 720, "msaa": Viewport.MSAA_2X, "shadow": 2048, "blur": 0.8, "filter": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "splits": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "far": 90.0, "lod": 2.0, "trees": 45.0},
	{"name": "Medium", "lines": 1080, "msaa": Viewport.MSAA_2X, "shadow": 4096, "blur": 1.2, "filter": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "far": 130.0, "lod": 1.0, "trees": 70.0},
	{"name": "High", "lines": 0, "msaa": Viewport.MSAA_4X, "shadow": 8192, "blur": 2.2, "filter": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "splits": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "far": 150.0, "lod": 1.0, "trees": 100.0},
]
var _lines := 0


func set_quality(i: int) -> void:
	var q := QUALITY[clampi(i, 0, QUALITY.size() - 1)]
	var vp := get_viewport()
	vp.msaa_3d = q.msaa; vp.mesh_lod_threshold = q.lod
	RenderingServer.directional_shadow_atlas_set_size(q.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(q.filter)
	sun.directional_shadow_mode = q.splits; sun.directional_shadow_max_distance = q.far; sun.shadow_blur = q.blur
	sun.directional_shadow_split_1 = 0.055 if q.splits == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS else 0.14
	Scenery.set_tree_range(get_tree(), q.trees)
	_lines = q.lines
	_fit_scale()


func _fit_scale() -> void:
	var vp := get_viewport()
	if vp == null: return
	var h := float((vp as Window).size.y) if vp is Window else vp.get_visible_rect().size.y
	var k := clampf(_lines / maxf(h, 1.0), 0.4, 1.0) if _lines else 1.0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if k < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.fsr_sharpness = 0.4
	vp.scaling_3d_scale = k if k < 0.99 else 1.0


## Byter utseende direkt. Okänt namn (gammal eller ändrad sparfil) ger standardlooken.
func set_look(id: String) -> void:
	var l: Dictionary = BASE.merged(LOOKS.get(id, LOOKS[DEFAULT]), true)
	apply(l.merged(NIGHT if city else HOURS[hour].look, true))
	if night and not city: sky.set_shader_parameter("moon_dir", sun_dir())


func apply(l: Dictionary) -> void:
	look = l
	sun.light_color = l.sun
	sun.light_energy = l.sun_energy
	for k: String in l:
		if k.begins_with("env_"): env.set(k.trim_prefix("env_"), l[k])
		elif k.begins_with("sky_"): sky.set_shader_parameter(k.trim_prefix("sky_"), l[k])
		elif k.begins_with("post_"): (post.material as ShaderMaterial).set_shader_parameter(k.trim_prefix("post_"), l[k])
	set_grain(Game.data.grain)


## 1.0 är lookens eget korn, 0 är inget. Över 1.0 läggs korn till även på en look som saknar det.
func set_grain(v: float) -> void:
	(post.material as ShaderMaterial).set_shader_parameter("grain", look.post_grain * minf(v, 1.0) + maxf(v - 1.0, 0.0) * EXTRA_GRAIN)


## Nästa eller föregående look i listan
static func step_look(id: String, d: int) -> String:
	var k := LOOKS.keys()
	return k[posmod(maxi(k.find(id), 0) + d, k.size())]


static func look_name(id: String) -> String:
	return BASE.merged(LOOKS.get(id, LOOKS[DEFAULT]), true).name
