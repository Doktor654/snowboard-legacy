class_name Atmosphere
extends Node3D
## Sol, himmel, dimma och bildfilter

const SUN := Vector3(-21, 128, 0) ## Solens vinkel i grader
var post: ColorRect


## Riktningen mot solen, för snöns egna skuggor
static func sun_dir() -> Vector3:
	return Basis.from_euler(SUN * PI / 180.0).z


func _ready() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN
	sun.light_color = Color("ffd9a0")
	sun.light_energy = 1.9
	sun.light_angular_distance = 0.0 # halvskuggor blir korniga och hoppar mellan skuggkartorna
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1 = 0.055
	sun.directional_shadow_split_2 = 0.16
	sun.directional_shadow_split_3 = 0.42
	sun.shadow_blur = 2.2
	add_child(sun)
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("7f9bd0")
	e.ambient_light_energy = 0.78
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 2.3
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color("e6c096")
	e.fog_light_energy = 0.95
	e.fog_density = 0.88
	e.fog_depth_begin = 30.0
	e.fog_depth_end = 620.0
	e.fog_depth_curve = 0.9
	e.fog_sky_affect = 0.0
	e.fog_sun_scatter = 0.18
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.05
	e.ssao_enabled = true
	e.ssao_radius = 0.8
	e.ssao_intensity = 1.6
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var cl := CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/post.gdshader")
	post.material = pm
	cl.add_child(post)
	set_grain(Game.data.grain)
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_4X


func set_grain(v: float) -> void:
	(post.material as ShaderMaterial).set_shader_parameter("amount", v)
