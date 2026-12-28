class_name RivalFx
extends Node3D
## Spår och ett litet snösprut bakom de andra åkarna. Samma shadrar som spelarens sprut, med en bråkdel av partiklarna.

const JOINT := 0.22
const JET := {"size": Vector2(0.006, 0.016), "density": 0.9, "drag": 2.4, "gravity": 8.2, "scatter": 0.36, "lift": 0.8}
const HAZE := {"size": Vector2(0.10, 0.22), "grow": 3.0, "density": 0.27, "fade": 0.05, "drag": 3.4, "gravity": 0.5, "scatter": 0.42, "lift": 0.35}

var rider: Rival
var terrain: Terrain
var near := true ## Bara de som är nära sprutar
var _jet: Array[GPUParticles3D] = []
var _joint := {}
var _run := 0.0
var _kick := 0.0 ## Extra moln efter landning och fall
var _last := Vector3.INF


func setup(r: Rival, t: Terrain) -> void:
	rider = r; terrain = t
	for h: bool in [false, true]:
		var p := GPUParticles3D.new()
		p.amount = 60 if h else 700; p.lifetime = 1.3 if h else 0.8
		p.local_coords = false; p.fixed_fps = 0; p.interpolate = false; p.use_fixed_seed = true; p.seed = 5
		p.visibility_aabb = AABB(Vector3(-10, -5, -10), Vector3(20, 10, 20))
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/spray_move.gdshader")
		var mv: Dictionary = HAZE if h else JET
		for k: String in mv: m.set_shader_parameter(k, mv[k])
		p.process_material = m
		var d := ShaderMaterial.new(); d.shader = load("res://shaders/spray.gdshader")
		d.set_shader_parameter("atlas", load("res://assets/textures/spray_cloud.png"))
		var dr: Dictionary = SnowFx.LAYERS["haze" if h else "fine"].draw
		for k: String in dr: d.set_shader_parameter(k, dr[k])
		var q := QuadMesh.new(); q.material = d
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emitting = false
		add_child(p); _jet.append(p)
	r.landed.connect(func(_q: int, impact: float) -> void: _kick = maxf(_kick, clampf(impact / 8.0, 0.0, 1.0)))
	r.bailed.connect(func(_c: String) -> void: _kick = 0.5)
	r.slammed.connect(func(h: Dictionary) -> void:
		_kick = maxf(_kick, h.size)
		get_tree().call_group("slam_sound", "other", h))
	r.teleported.connect(func() -> void: _joint = {}; _last = Vector3.INF; _kick = 0.0)


func _physics_process(_dt: float) -> void:
	var down := rider.state == RiderBody.State.GROUND or rider.state == RiderBody.State.BAIL
	if not down or rider.waiting:
		_joint = {}
		return
	var p := rider.global_position
	if _joint.is_empty() or _joint.pos.distance_to(p) > 2.5:
		_run = 0.0
		_joint = {"pos": p, "side": Vector3.ZERO, "half": 0.1, "depth": 0.0, "edge": 0.0, "churn": 0.3, "along": 0.0}
		return
	var d: Vector3 = p - _joint.pos; d.y = 0.0
	var l := d.length()
	if l < JOINT: return
	d /= l
	var side := Vector3(-d.z, 0, d.x)
	if _joint.side == Vector3.ZERO: _joint.side = side
	_run += l
	var bail := rider.state == RiderBody.State.BAIL
	var e := clampf(absf(rider.lean) / 0.8, 0.0, 1.0)
	var ax := -Basis(rider.cur_q).z
	var across := clampf(absf(ax.x * d.z - ax.z * d.x), 0.0, 1.0)
	var half := 0.32 if bail else clampf(lerpf(0.125, 0.05, smoothstep(0.1, 0.7, e)) + SnowFx.HALF * across, 0.045, 0.66)
	var b := {"pos": p, "side": side, "half": lerpf(_joint.half, half, 0.6), "depth": clampf(0.22 + 0.5 * e + 0.3 * rider.brake, 0.0, 1.0) * smoothstep(0.0, 0.5, _run),
		"edge": signf(rider.lean) * smoothstep(0.08, 0.5, e) * (1.0 - smoothstep(0.3, 0.8, across)), "churn": 1.0 if bail else clampf(across * 1.6 + 0.4 * rider.brake, 0.0, 1.0),
		"along": fposmod(_joint.along + l, 24.0)}
	if rider.deep > 0.0:
		b.half = lerpf(_joint.half, clampf(0.20 + 0.10 * e + SnowFx.HALF * across, 0.18, 0.72), 0.6)
		b.depth = clampf(rider.sunk / SnowTracks.DEEPEST, 0.0, 1.0) * smoothstep(0.0, 0.5, _run); b.churn *= 0.6
	if b.along >= _joint.along: terrain.paint(_joint, b)
	_joint = b


func _process(dt: float) -> void:
	_kick = move_toward(_kick, 0.0, dt * 4.0)
	var p := rider.vis.global_position + Vector3.UP * rider.sunk
	var v := rider.velocity; var spd := v.length()
	var low := rider.state == RiderBody.State.GROUND or (rider.state == RiderBody.State.BAIL and p.y < rider.field.height(p.x, p.z) + 0.6)
	var amt := 0.0
	if near and low and spd > 1.0:
		var ax := -Basis(rider.cur_q).z
		var m := ax.cross(rider.ground_n).normalized()
		var plow := m.dot(v)
		var e := clampf(absf(rider.lean) / 0.8, 0.0, 1.0)
		var throw := absf(plow) * 0.62 + e * e * spd * 0.26 + _kick * 4.0
		m *= signf(plow) if absf(plow) > 1.2 else -signf(rider.lean + 0.0001)
		amt = clampf(absf(plow) * 0.085 + e * e * spd * 0.045 + _kick + (0.4 if rider.state == RiderBody.State.BAIL else 0.0), 0.0, 1.0)
		if amt > 0.02:
			for j in _jet:
				var mat := j.process_material as ShaderMaterial
				j.global_position = p
				mat.set_shader_parameter("path_a", _last if _last != Vector3.INF and _last.distance_to(p) < 3.0 else p); mat.set_shader_parameter("path_b", p)
				mat.set_shader_parameter("axis", ax * SnowFx.HALF); mat.set_shader_parameter("ground_n", rider.ground_n)
				mat.set_shader_parameter("out_dir", m); mat.set_shader_parameter("carry", v * 0.42)
				mat.set_shader_parameter("out_speed", Vector2(0.15, 0.7 + throw)); mat.set_shader_parameter("up_speed", Vector2(0.2, 0.6 + throw * 0.5))
				mat.set_shader_parameter("both", 0.5 * _kick)
	for j in _jet:
		j.amount_ratio = clampf(amt, 0.001, 1.0)
		j.emitting = amt > 0.02
	_last = p
