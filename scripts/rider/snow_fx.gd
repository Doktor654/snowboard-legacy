class_name SnowFx
extends Node3D
## Spår i snön, sprut från kanten, landningsmoln, gnistor och lätta flingor i luften.

var rider: RiderBody
var terrain: Terrain
var vis: RiderVisual
var _spray: GPUParticles3D
var _cloud: GPUParticles3D
var _clump: GPUParticles3D
var _burst: GPUParticles3D
var _spark: GPUParticles3D
var _flakes: GPUParticles3D
var _prev := Vector3.INF
static var _soft: Texture2D


static func free_shared() -> void:
	_soft = null


func setup(r: RiderBody, t: Terrain, v: RiderVisual) -> void:
	rider = r; terrain = t; vis = v
	if _soft == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var gt := GradientTexture2D.new()
		gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64; gt.height = 64
		_soft = gt
	_spray = _emitter(2600, 0.8, 0.016, 0.030, Color(0.97, 0.98, 1.0, 1.0), 9.8, 26.0)
	_clump = _emitter(260, 0.75, 0.04, 0.075, Color(0.93, 0.95, 1.0, 0.95), 11.0, 22.0)
	_cloud = _emitter(170, 0.95, 0.16, 0.60, Color(0.86, 0.90, 0.99, 0.15), 2.2, 34.0)
	_burst = _emitter(420, 0.9, 0.03, 0.13, Color(0.90, 0.93, 1.0, 0.55), 7.0, 80.0)
	_burst.one_shot = true; _burst.explosiveness = 0.95; _burst.emitting = false
	_spark = _emitter(120, 0.35, 0.012, 0.03, Color(1.0, 0.62, 0.22, 1.0), 9.8, 30.0)
	((_spark.draw_pass_1 as QuadMesh).material as StandardMaterial3D).emission_enabled = true
	((_spark.draw_pass_1 as QuadMesh).material as StandardMaterial3D).emission = Color(4.0, 1.9, 0.5)
	_flakes = _emitter(420, 5.0, 0.014, 0.032, Color(1, 0.98, 0.94, 0.8), 0.5, 180.0)
	var fm := _flakes.process_material as ParticleProcessMaterial
	fm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fm.emission_box_extents = Vector3(16, 8, 16)
	fm.turbulence_enabled = true; fm.turbulence_noise_strength = 0.6
	fm.initial_velocity_min = 0.2; fm.initial_velocity_max = 0.8
	_flakes.amount_ratio = 1.0
	r.landed.connect(_on_land)
	r.bailed.connect(func(_c: String) -> void: _puff(1.0))
	r.reverted.connect(func() -> void: _puff(0.35))
	r.teleported.connect(func() -> void: _prev = Vector3.INF)


func _emitter(n: int, life: float, s0: float, s1: float, col: Color, grav: float, spread: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n; p.lifetime = life; p.local_coords = false
	p.fixed_fps = 0; p.interpolate = false
	p.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0, -1); m.spread = spread
	m.gravity = Vector3(0, -grav, 0)
	m.scale_min = 0.5; m.scale_max = 1.0
	m.damping_min = 0.6; m.damping_max = 2.0
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.12, 0.03, 0.65)
	var c := Curve.new()
	c.add_point(Vector2(0, clampf(s0 / s1, 0.0, 1.0))); c.add_point(Vector2(1, 1))
	var ct := CurveTexture.new(); ct.curve = c
	m.scale_curve = ct
	var g := Gradient.new()
	g.colors = PackedColorArray([col, Color(col.r, col.g, col.b, col.a * 0.6), Color(col.r, col.g, col.b, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var gt := GradientTexture1D.new(); gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2.ONE * s1 * 2.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft
	mat.proximity_fade_enabled = s1 > 0.2; mat.proximity_fade_distance = 0.4
	if s1 > 0.05: # inga stora suddiga prickar mot linsen
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 1.2; mat.distance_fade_max_distance = 3.6
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount_ratio = 0.0
	add_child(p)
	return p


func _aim(p: GPUParticles3D, pos: Vector3, dir: Vector3, board: Vector3, v0: float, v1: float) -> void:
	p.global_position = pos
	var m := p.process_material as ParticleProcessMaterial
	m.direction = dir.normalized()
	m.initial_velocity_min = v0; m.initial_velocity_max = v1
	p.rotation.y = 0.0
	m.emission_box_extents = Vector3(absf(board.x) * 0.62 + 0.05, 0.03, absf(board.z) * 0.62 + 0.05)


func _physics_process(_dt: float) -> void:
	if rider == null:
		return
	var p := rider.global_position
	if rider.state == RiderBody.State.GROUND and not rider.waiting:
		var axis := -Basis(rider.cur_q).z
		axis.y = 0; axis = axis.normalized()
		if _prev != Vector3.INF and _prev.distance_to(p) < 2.0 and _prev.distance_to(p) > 0.001:
			var e := clampf(absf(rider.lean) / 0.8, 0.0, 1.0)
			var side := Vector3(-axis.z, 0, axis.x) * signf(rider.lean) * e * 0.09
			var depth := clampf(0.30 + 0.45 * e + 0.35 * rider.brake + 0.5 * rider.in_powder, 0.0, 1.0)
			terrain.paint(_prev + side, p + side, axis, 0.60, lerpf(0.135, 0.055, e), depth)
		_prev = p
	elif rider.state == RiderBody.State.BAIL and p.y < rider.field.height(p.x, p.z) + 0.1:
		if _prev != Vector3.INF and _prev.distance_to(p) < 2.0:
			terrain.paint(_prev, p, Vector3(1, 0, 0), 0.35, 0.35, 0.7)
		_prev = p
	else:
		_prev = Vector3.INF


func _process(_dt: float) -> void:
	if rider == null:
		return
	var p := vis.global_position
	var cam := get_viewport().get_camera_3d()
	if cam:
		_flakes.global_position = cam.global_position - cam.global_basis.z * 9.0
	var v := rider.velocity
	var spd := v.length()
	var amt := 0.0
	var cloud := 0.0
	if rider.state == RiderBody.State.GROUND and spd > 1.0:
		var e := clampf(absf(rider.lean) / 0.8, 0.0, 1.0)
		var sl := clampf(absf(rider.slip) * 3.0, 0.0, 1.0)
		amt = clampf((e * 0.55 + sl * 0.6 + rider.brake * 1.0 + rider.in_powder * 0.6) * spd / 13.0, 0.0, 1.0)
		cloud = clampf((sl * 0.5 + rider.brake + rider.in_powder * 0.9 + maxf(e - 0.6, 0.0)) * spd / 15.0, 0.0, 1.0)
		var axis := -Basis(rider.cur_q).z
		var out := v.normalized().cross(Vector3.UP) * -signf(rider.lean) # snön kastas utåt i svängen
		var dir := out * (0.5 + e) + Vector3.UP * (0.55 + 0.4 * rider.brake) + v.normalized() * (0.7 + rider.brake)
		var sd := v.normalized().cross(Vector3.UP) * signf(rider.lean) * 0.10
		_aim(_spray, p + sd + Vector3.UP * 0.04, dir, axis, spd * 0.18, spd * 0.52 + 0.8)
		_aim(_clump, p + sd + Vector3.UP * 0.04, dir, axis, spd * 0.15, spd * 0.42 + 0.6)
		_aim(_cloud, p + Vector3.UP * 0.1, dir + Vector3.UP * 0.3, axis, spd * 0.08, spd * 0.32)
	elif rider.state == RiderBody.State.BAIL:
		amt = clampf(spd / 14.0, 0.0, 0.6); cloud = amt * 0.45
		_aim(_clump, p, v.normalized() + Vector3.UP, Vector3(1, 0, 1), 1.0, spd * 0.4 + 1.0)
		_aim(_spray, p, v.normalized() + Vector3.UP, Vector3(1, 0, 1), 1.0, spd * 0.5 + 1.0)
		_aim(_cloud, p, v.normalized() + Vector3.UP, Vector3(1, 0, 1), 0.5, spd * 0.3 + 0.5)
	_spray.amount_ratio = maxf(amt, 0.001); _spray.emitting = amt > 0.02
	_clump.amount_ratio = maxf(amt * amt, 0.001); _clump.emitting = amt > 0.25
	_cloud.amount_ratio = maxf(cloud, 0.001); _cloud.emitting = cloud > 0.04
	var gr := rider.state == RiderBody.State.GRIND and rider.grind.rail != null and rider.grind.rail.kind == GrindRail.Kind.RAIL
	_spark.emitting = gr
	if gr:
		_spark.amount_ratio = 1.0 if rider.grind.is_slide() else 0.4
		_aim(_spark, p, -v.normalized() + Vector3.UP * 0.5, Vector3(0.2, 0, 0.2), 1.0, 4.0)


func _on_land(_q: int, impact: float) -> void:
	if impact > 2.0:
		_puff(clampf(impact / 10.0, 0.2, 1.0))


func _puff(a: float) -> void:
	var v := rider.velocity
	_burst.amount_ratio = a
	_aim(_burst, rider.global_position + Vector3.UP * 0.05, Vector3.UP * 0.8 + v.normalized() * 0.7, -Basis(rider.cur_q).z, 0.8, 2.0 + 4.0 * a)
	_burst.restart()
