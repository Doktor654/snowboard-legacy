class_name MenuStage
extends Node3D
## Platsen i den riktiga banan där åkaren står i huvudmenyn, med egen kamera, eget ljus och en färgfläck bakom ryggen.

const ONLY := 1 << 10 ## lager som bara menyns åkare ligger på, för ljuset
## s, x: kamerans plats på banan. h: höjd över åkarens fötter. yaw, pitch: riktning i grader (0 = nerför).
## at: åkaren räknat från kameran (höger, framåt). turn: åkarens vridning bort från kameran. key: eget ljus (sett från kameran).
const SPOTS := {
	"street": {"s": 176.0, "x": -3.0, "h": 1.10, "yaw": -4.0, "pitch": 3.5, "fov": 44.0, "at": Vector2(0.47, 1.98), "turn": -0.16, "key": 0.35},
	"hill": {"s": 60.0, "x": 4.0, "h": 1.10, "yaw": 35.0, "pitch": 3.5, "fov": 44.0, "at": Vector2(0.47, 1.98), "turn": -0.16, "key": 1.7},
	"berget": {"s": 26.0, "x": 6.0, "h": 1.10, "yaw": -14.0, "pitch": 3.5, "fov": 44.0, "at": Vector2(0.47, 1.98), "turn": -0.16, "key": 1.7},
}
## Resultatet av en tävling: åkaren till vänster, tavlan till höger
const WIN := {
	"street": {"s": 300.0, "x": -2.0, "h": 1.10, "yaw": -4.0, "pitch": 5.6, "fov": 44.0, "at": Vector2(-0.70, 2.15), "turn": 0.10, "key": 0.35},
	"hill": {"s": 60.0, "x": 4.0, "h": 1.10, "yaw": 35.0, "pitch": 5.6, "fov": 44.0, "at": Vector2(-0.70, 2.15), "turn": 0.10, "key": 1.7},
	"berget": {"s": 1356.0, "x": 0.0, "h": 1.10, "yaw": 0.0, "pitch": 5.6, "fov": 44.0, "at": Vector2(-0.70, 2.15), "turn": 0.10, "key": 1.7},
}
## Närbilder i garderoben: höjd på åkaren, avstånd
const FRAMES := {"full": Vector2(0.98, 2.55), "head": Vector2(1.50, 1.05), "waist": Vector2(0.92, 1.45), "board": Vector2(0.92, 2.35), "feet": Vector2(0.42, 1.0)}

var cam: Camera3D
var rider: MenuRider
var field: SnowField
var spot: Dictionary
var frame := "" ## tom = huvudmenyns bild, left = åkaren till vänster om en tavla som på resultatsidan
var _back: MeshInstance3D
var _key: DirectionalLight3D
var _flakes: GPUParticles3D
var _t := 0.0
var _yaw := 0.0
var _face := 0.0
var _spin := 0.0
var _behind := false ## garderobens ryggflik: åkaren visar ryggen
var _swing := 0.0 ## så mycket är kvar att vrida
var _splat := 0.0
var _splat_v := 0.0
var _at: Vector3 ## kamerans plats nu, räknat från åkarens fötter
var _pitch := 0.0


func setup(c: Course, spot_: Dictionary = {}) -> void:
	field = c.field
	spot = spot_ if spot_ else SPOTS.get(c.id, SPOTS.hill)
	process_mode = PROCESS_MODE_ALWAYS
	var p := Vector3(field.center(spot.s) + spot.x, 0, -spot.s)
	_yaw = -deg_to_rad(spot.yaw)
	var fwd := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	var right := fwd.cross(Vector3.UP)
	var at: Vector3 = p + fwd * spot.at.y + right * spot.at.x
	rider = MenuRider.new()
	rider.ground = func(q: Vector3) -> float: return field.height(q.x, q.z)
	add_child(rider)
	var lamp := Headlamp.new(); lamp.setup(rider); lamp.lamp.visible = false # här räcker skenet
	for m: MeshInstance3D in rider.find_children("*", "MeshInstance3D", true, false):
		if m.layers: m.layers |= ONLY
	rider.global_position = Vector3(at.x, field.height(at.x, at.z), at.z)
	var to := p - at
	_face = atan2(-to.z, to.x) + spot.turn
	rider.rotation.y = _face
	_key = DirectionalLight3D.new()
	_key.light_cull_mask = ONLY; _key.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_key.light_color = Color("fff0d8"); _key.light_energy = spot.key
	_key.rotation = Vector3(deg_to_rad(-34), _yaw + deg_to_rad(-42), 0)
	add_child(_key)
	_backdrop(fwd, right)
	_snow(fwd)
	cam = Camera3D.new()
	cam.near = 0.08; cam.far = 2000.0
	add_child(cam)
	_goal(1.0)
	_aim()


## Mot ljuset, för den tecknade skuggningen
func light_dir() -> Vector3:
	return _key.global_basis.z


## Färgfläcken hänger i luften bakom åkaren, så att hen alltid är framför
func _backdrop(fwd: Vector3, right: Vector3) -> void:
	_back = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(2.75, 2.57)
	_back.mesh = q; _back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load("res://assets/textures/menu/back.png"); m.disable_fog = true; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.albedo_color = Color(0.92, 0.92, 0.92) if not Atmosphere.night else Color(0.86, 0.86, 0.86)
	_back.material_override = m
	add_child(_back)
	_back.global_position = rider.global_position + fwd * 0.95 + right * 0.34 + Vector3.UP * 1.28
	_back.rotation = Vector3(0, _yaw, 0)


## Fläcken smäller fast bakom ryggen
func splash() -> void:
	_splat = 0.05; _splat_v = 9.0


## Lugnt snöfall. Gatan har sitt eget.
func _snow(fwd: Vector3) -> void:
	if Atmosphere.city: return
	_flakes = GPUParticles3D.new()
	_flakes.amount = 260; _flakes.lifetime = 9.0; _flakes.preprocess = 9.0; _flakes.fixed_fps = 0; _flakes.interpolate = false
	_flakes.visibility_aabb = AABB(Vector3(-12, -8, -12), Vector3(24, 16, 24))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(7, 3.5, 5)
	m.direction = Vector3(0.6, -1, 0.1); m.spread = 25.0; m.initial_velocity_min = 0.25; m.initial_velocity_max = 0.6; m.gravity = Vector3(0, -0.02, 0)
	m.scale_min = 0.4; m.scale_max = 1.0
	_flakes.process_material = m
	var q := QuadMesh.new(); q.size = Vector2.ONE * 0.034
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); g.width = 32; g.height = 32
	g.gradient = Gradient.new(); g.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); g.gradient.offsets = PackedFloat32Array([0.0, 0.72, 0.95])
	var d := StandardMaterial3D.new(); d.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; d.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; d.albedo_texture = g
	d.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; d.distance_fade_min_distance = 0.7; d.distance_fade_max_distance = 1.4
	q.material = d; _flakes.draw_pass_1 = q; _flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flakes)
	_flakes.global_position = rider.global_position + fwd * 2.0 + Vector3.UP * 2.2


## Garderoben: höger spak vrider åkaren
func turn(x: float, dt: float) -> void:
	_spin += x * 2.6 * dt


func behind(on: bool) -> void:
	if on == _behind: return
	_behind = on
	_swing += 2.45 if on else -2.45


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_t += dt
	var part := _swing * (1.0 - exp(-6.0 * dt)); _swing -= part; _spin += part
	if not FRAMES.has(frame): _behind = false; _swing = 0.0; _spin = lerp_angle(_spin, WIN.hill.turn - spot.turn if frame == "left" else 0.0, 1.0 - exp(-6.0 * dt))
	rider.rotation.y = _face + _spin
	_splat_v += ((1.0 - _splat) * 260.0 - _splat_v * 17.0) * dt
	_splat += _splat_v * dt
	_back.scale = Vector3.ONE * maxf(_splat, 0.01)
	_goal(1.0 - exp(-7.0 * dt))
	_aim()


func _goal(k: float) -> void:
	var fwd := Vector3.FORWARD.rotated(Vector3.UP, _yaw)
	var right := fwd.cross(Vector3.UP)
	var view: Dictionary = WIN.hill if frame == "left" else spot
	var to: Vector3 = -fwd * view.at.y - right * view.at.x + Vector3.UP * view.h
	var pitch := deg_to_rad(view.pitch)
	if FRAMES.has(frame):
		var f: Vector2 = FRAMES[frame]
		to = -fwd * f.y - right * f.y * 0.27 + Vector3.UP * f.x
		pitch = deg_to_rad(-15.0) if frame == "feet" else 0.0
	var g := rider.global_position + to
	to.y = maxf(to.y, field.height(g.x, g.z) + 0.30 - rider.global_position.y)
	_at = _at.lerp(to, k); _pitch = lerpf(_pitch, pitch, k)


func _aim() -> void:
	var drift := Vector3(sin(_t * 0.23) * 0.030, sin(_t * 0.31 + 1.0) * 0.016, 0.0)
	cam.fov = spot.fov
	cam.global_position = rider.global_position + _at + drift.rotated(Vector3.UP, _yaw)
	cam.rotation = Vector3(_pitch + sin(_t * 0.19) * 0.004, _yaw + sin(_t * 0.23 + PI) * 0.010, 0.0)
