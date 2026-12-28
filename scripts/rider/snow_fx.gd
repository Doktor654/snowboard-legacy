class_name SnowFx
extends Node3D
## Spår i snön, snösprut i tre lager (fint puder, klumpar, dis), landningsmoln, gnistor och lätta flingor i luften.
## Sprutets rörelse räknas i spray_move.gdshader och ritas av spray.gdshader.

const JOINT := 0.05 ## Meter mellan spårets tvärsnitt
const HALF := 0.62 ## Halva effektiva kanten
## Lagren i det löpande sprutet och i landningen: antal, livstid och shadervärden
const LAYERS := {
	"fine": {"n": 9000, "burst_n": 3600, "life": 0.95, "move": {"size": Vector2(0.0035, 0.0085), "density": 0.95, "drag": 2.6, "gravity": 8.2, "scatter": 0.34, "lift": 0.8},
		"draw": {"streak": 0.010, "soft": 0.02, "near_fade": Vector2(0.8, 1.9), "fill": 0.85, "glow": 1.6}},
	"lump": {"n": 700, "burst_n": 240, "life": 0.95, "move": {"size": Vector2(0.008, 0.028), "density": 1.0, "drag": 0.5, "gravity": 10.5, "scatter": 0.30, "bounce": 0.35, "lift": 0.55},
		"draw": {"soft": 0.012, "near_fade": Vector2(0.7, 1.5), "fill": 0.45, "glow": 0.3}},
	"haze": {"n": 420, "burst_n": 180, "life": 1.5, "move": {"size": Vector2(0.10, 0.24), "grow": 3.0, "density": 0.27, "fade": 0.05, "drag": 3.4, "gravity": 0.5, "scatter": 0.42, "swirl": 0.32, "lift": 0.35},
		"draw": {"soft": 0.35, "near_fade": Vector2(1.0, 3.2), "erode": 0.85, "fill": 0.72, "glow": 1.2}},
}

## Det som ändras i djupsnö
const DEEP := {
	"fine": {"many": 1.5, "life": 1.35, "move": {"size": Vector2(0.004, 0.012), "drag": 2.2, "gravity": 7.0, "scatter": 0.42}, "draw": {"near_fade": Vector2(1.4, 3.4)}},
	"lump": {"many": 2.0, "life": 1.2, "move": {"size": Vector2(0.012, 0.050), "scatter": 0.36, "bounce": 0.1}},
	"haze": {"many": 2.0, "life": 1.35, "move": {"size": Vector2(0.14, 0.36), "grow": 3.2, "density": 0.26, "gravity": 0.9}, "draw": {"near_fade": Vector2(2.4, 5.2)}},
}

signal tracked(a: Dictionary, b: Dictionary) ## Ny bit spår mellan två tvärsnitt

var rider: RiderBody
var terrain: Terrain
var vis: RiderVisual
var _jet := {} ## Löpande sprut, lagernamn -> GPUParticles3D
var _bursts: Array[Dictionary] = [] ## Två uppsättningar, så att en ny puff inte raderar den förra, och två till för kroppens smällar
var _burst_i := 0
var _slam_i := 2
var _burst_t := 0.0
var _spark: GPUParticles3D
var _flakes: GPUParticles3D
var _joint := {} ## Spårets senaste tvärsnitt
var _run := 0.0 ## Meter sedan spåret började
var _dent := 0.0 ## Djupare spår precis efter en landning
var _last := Vector3.INF
var _amt := 0.0
var _deep := 0.0 ## Banan är djupsnö: större korn, mer rök och bredare fåror
var thin := 1.0 ## Mindre än 1 = glesare snörök, så att graffitin syns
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
	_deep = t.field.deep if t and t.field else 0.0
	for i in 4:
		_bursts.append({})
	for k: String in ["haze", "fine", "lump"]:
		_jet[k] = _layer(k, false)
		for b in _bursts:
			b[k] = _layer(k, true)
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
	r.bailed.connect(func(_c: String) -> void: if r.near_snow(): _puff(clampf(r.bail_from.length() / 40.0, 0.1, 0.45) * (1.0 - 0.8 * smoothstep(28.0, 44.0, r.bail_from.length())))) # kanten hugger, resten kommer med slam()
	r.slammed.connect(slam)
	r.reverted.connect(func() -> void: _puff(0.35))
	r.teleported.connect(func() -> void: _joint = {}; _last = Vector3.INF; _burst_t = 0.0)


## Ett lager snösprut
func _layer(k: String, burst: bool) -> GPUParticles3D:
	var c: Dictionary = LAYERS[k].duplicate(true)
	if _deep > 0.0:
		var b: Dictionary = DEEP[k]
		c.n *= b.many; c.burst_n *= b.many; c.life *= b.life
		c.move.merge(b.move, true); c.draw.merge(b.get("draw", {}), true)
		if Game.data.quality == 0: c.n *= 0.5; c.burst_n *= 0.5
	var p := GPUParticles3D.new()
	p.amount = int(c.burst_n if burst else c.n)
	p.lifetime = c.life * (1.25 if burst else 1.0)
	p.local_coords = false; p.fixed_fps = 0; p.interpolate = false
	p.use_fixed_seed = true; p.seed = hash(k) + int(burst) # utan eget frö drar varje omstart ett tal ur spelets slump
	p.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/spray_move.gdshader")
	for n: String in c.move:
		m.set_shader_parameter(n, c.move[n])
	p.process_material = m
	var q := QuadMesh.new()
	var d := ShaderMaterial.new()
	d.shader = load("res://shaders/spray.gdshader")
	d.set_shader_parameter("atlas", load("res://assets/textures/spray_%s.png" % ("lump" if k == "lump" else "cloud")))
	for n: String in c.draw:
		d.set_shader_parameter(n, c.draw[n])
	d.render_priority = 0 if k == "haze" else 1
	q.material = d
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount_ratio = 0.0
	p.emitting = false
	if burst:
		p.one_shot = true; p.explosiveness = 0.88
	add_child(p)
	return p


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
	if s1 > 0.031: # inga stora suddiga prickar mot linsen
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 1.2; mat.distance_fade_max_distance = 3.6
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount_ratio = 0.0
	add_child(p)
	return p


## Brädans riktning längs snön
func _axis() -> Vector3:
	return -Basis(rider.cur_q).z


# ---------------------------------------------------------------- spår

func _physics_process(dt: float) -> void:
	if rider == null:
		return
	var p := rider.global_position
	_dent = move_toward(_dent, 0.0, dt * 3.0)
	if rider.state == RiderBody.State.GROUND and not rider.waiting:
		var e := clampf(absf(rider.lean) / 0.8, 0.0, 1.0)
		var ax := _axis(); ax.y = 0; ax = ax.normalized()
		var v := Vector3(rider.velocity.x, 0, rider.velocity.z)
		var across := absf(ax.cross(v.normalized()).y) if v.length() > 0.5 else 0.0 # hur mycket brädan ligger på tvären
		var half := clampf(lerpf(0.125, 0.05, smoothstep(0.1, 0.7, e)) + HALF * across, 0.045, 0.66)
		var depth := clampf(0.20 + 0.50 * e + 0.30 * rider.brake + 0.55 * rider.in_powder + 0.5 * _dent, 0.0, 1.0)
		var churn := clampf(across * 1.6 + rider.brake * 0.4 + rider.in_powder * 0.3 + _dent * 0.6, 0.0, 1.0)
		var side := Vector3(-ax.z, 0, ax.x) * signf(rider.lean) * e * 0.10
		var press := clampf(rider.flex, 0.0, 1.0) if rider.butter else 0.0
		if press > 0.0: # bara änden som bär ritar spår: smalt och djupt
			half = lerpf(half, 0.055 + 0.12 * across, smoothstep(0.0, 0.4, press))
			depth = clampf(depth + 0.3 * press, 0.0, 1.0)
			churn = clampf(churn * (1.0 - 0.6 * press) + 0.15 * press, 0.0, 1.0)
		if rider.deep > 0.0: # brädan plöjer en bred ränna, och djupet är precis det åkaren ligger på
			half = lerpf(half, clampf(0.20 + 0.10 * e + HALF * across, 0.18, 0.72), rider.deep)
			depth = lerpf(depth, clampf(rider.sunk / SnowTracks.DEEPEST, 0.0, 1.0), rider.deep)
			churn = lerpf(churn, clampf(across * 0.9 + rider.brake * 0.4 + _dent * 0.6 + 0.12, 0.0, 1.0), rider.deep)
		_track(p + side + rider.focus, half, depth, signf(rider.lean) * smoothstep(0.08, 0.5, e) * (1.0 - smoothstep(0.3, 0.8, across)), churn)
	elif rider.state == RiderBody.State.BAIL and p.y < rider.field.height(p.x, p.z) + 0.1:
		_track(p, 0.32, 0.65, 0.0, 1.0)
	else:
		_joint = {}


func _track(p: Vector3, half: float, depth: float, edge: float, churn: float) -> void:
	if _joint.is_empty() or _joint.pos.distance_to(p) > 2.0:
		_run = 0.0
		_joint = {"pos": p, "side": Vector3.ZERO, "half": half, "depth": 0.0, "edge": edge, "churn": churn, "along": 0.0}
		return
	var d: Vector3 = p - _joint.pos; d.y = 0
	var l := d.length()
	if l < JOINT:
		return
	d /= l
	var side := Vector3(-d.z, 0, d.x)
	if _joint.side == Vector3.ZERO:
		_joint.side = side
	_run += l
	var b := {"pos": p, "side": side, "half": lerpf(_joint.half, half, 0.5), "depth": depth * smoothstep(0.0, 0.35, _run),
		"edge": lerpf(_joint.edge, edge, 0.4), "churn": lerpf(_joint.churn, churn, 0.5), "along": _joint.along + l}
	terrain.paint(_joint, b)
	tracked.emit(_joint, b)
	if b.along > 24.0: # håll talet litet så att bruset i spåret blir jämnt
		b.along = 0.0
	_joint = b


# ---------------------------------------------------------------- sprut

func _process(dt: float) -> void:
	if rider == null:
		return
	var p := vis.global_position + Vector3.UP * rider.sunk # sprutet bryter upp genom ytan, även när brädan ligger under
	var cam := get_viewport().get_camera_3d()
	if cam:
		_flakes.global_position = cam.global_position - cam.global_basis.z * 9.0
	var v := rider.velocity
	var spd := v.length()
	if _last == Vector3.INF or _last.distance_to(p) > 3.0:
		_last = p
	var amt := 0.0; var wake := 0.0; var haze := 0.0; var lumps := 0.0
	var ground := rider.state == RiderBody.State.GROUND
	if ground and spd > 1.0:
		var n := rider.ground_n
		var ax := _axis()
		var vd := v / spd
		var e := clampf(absf(rider.lean) / 0.8, 0.0, 1.0)
		var m := (ax.cross(n)).normalized() # rakt ut från kanten
		var plow := m.dot(v) # så fort kanten skrapar i sidled
		var toside := signf(plow) if absf(plow) > 1.2 else -signf(rider.lean) # utåt i svängen
		m *= toside if toside != 0.0 else 1.0
		var scrape := absf(plow) + rider.slash * 9.0 + rider.laid * 3.0
		var cut := e * e * spd # ren carve: kanten skär och kastar mindre
		var pow_ := rider.in_powder * spd
		var throw := scrape * 0.62 + cut * 0.26 + pow_ * 0.16
		amt = clampf((scrape * 0.085 + cut * 0.040 + pow_ * 0.050) * smoothstep(1.0, 5.0, spd), 0.0, 1.0)
		haze = clampf((scrape * 0.075 + cut * 0.028 + pow_ * 0.055) * smoothstep(2.0, 9.0, spd), 0.0, 1.0)
		lumps = clampf(scrape * 0.075 + cut * 0.034 + pow_ * 0.018 - 0.08, 0.0, 1.0)
		if rider.deep > 0.0: # väggar av snö
			var body := rider.deep * smoothstep(5.0, 18.0, spd)
			throw += body * (1.0 + 3.4 * e + 0.25 * absf(plow))
			amt = clampf(body * (0.14 + 0.85 * e * e) + absf(plow) * 0.06, 0.0, 1.0); haze = clampf(body * (0.03 + 0.55 * e * e) + absf(plow) * 0.05, 0.0, 1.0); lumps = clampf(body * (0.08 + 0.7 * e * e) + absf(plow) * 0.05, 0.0, 1.0)
		wake = rider.in_powder * (1.0 - e) * (1.0 - clampf(scrape / 5.0, 0.0, 1.0)) * 0.5 # rakt i djupsnö: åt båda hållen
		var edge := m * (-0.11 if scrape < 2.0 else 0.10) * (1.0 - wake)
		var tail := Vector2(-1.0, 1.0) if scrape > 3.0 else Vector2(-1.0, 0.25)
		if ax.dot(vd) < 0.0:
			tail = Vector2(-tail.y, -tail.x)
		var up := 0.6 + throw * (0.48 + 0.18 * rider.brake)
		var carry := vd * spd * 0.42 - m * maxf(0.0, m.dot(vd) * spd * 0.42) * 0.4
		var press := clampf(rider.flex, 0.0, 1.0) if rider.butter else 0.0
		var reach := ax * HALF
		if press > 0.0: # sprutet kommer bara från änden som ligger mot snön
			var less := lerpf(1.0, 0.30, press)
			amt = clampf(amt * less + 0.10 * press * smoothstep(1.0, 10.0, spd), 0.0, 1.0)
			haze = haze * less + 0.03 * press * smoothstep(3.0, 12.0, spd); lumps *= less
			edge = edge * (1.0 - press) + rider.focus
			reach *= lerpf(1.0, 0.22, press); tail = tail.lerp(Vector2(-1.0, 1.0), press)
			wake = lerpf(wake, 0.5, press); up *= lerpf(1.0, 0.6, press); throw = throw * lerpf(1.0, 0.55, press) + 0.5 * press
		_feed(_jet, p + edge, reach, tail, n, carry, m, Vector2(0.15, 0.7 + throw), Vector2(0.2, up), wake)
	elif rider.state == RiderBody.State.BAIL and p.y < rider.field.height(p.x, p.z) + 0.6:
		amt = clampf(spd / 22.0, 0.0, 0.5); haze = amt * 0.25; lumps = amt * 0.8 # glidet mellan smällarna: tunt, så att kroppen syns
		var n := rider.field.normal(p.x, p.z)
		var g := Vector3(p.x, rider.field.height(p.x, p.z), p.z)
		_feed(_jet, g, Vector3(0.4, 0, 0), Vector2(-1, 1), n, v * 0.45, Vector3.RIGHT, Vector2(1.2, spd * 0.22 + 1.5), Vector2(0.3, spd * 0.20 + 0.8), 0.5)
	# mängden följer mjukt så att sprutet växer fram och dör ut i stället för att slås av och på
	_amt = lerpf(_amt, amt, 1.0 - exp(-(22.0 if amt > _amt else 14.0) * dt))
	_rate(_jet.fine, _amt * (0.4 + 0.6 * thin) if amt > 0.0 else 0.0)
	_rate(_jet.lump, lumps if amt > 0.0 else 0.0)
	_rate(_jet.haze, haze * thin)
	if _burst_t > 0.0: # molnet föds längs vägen medan åkaren glider ur det
		_burst_t -= dt
		for k: String in _bursts[_burst_i]:
			_path(_bursts[_burst_i][k], p, _last)
	if cam:
		for k: String in LAYERS:
			for i in 5:
				var q: GPUParticles3D = _jet[k] if i == 4 else _bursts[i][k]
				((q.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("seen_from", v * 0.8)
	_last = p
	var gr := rider.state == RiderBody.State.GRIND and rider.grind.rail != null and rider.grind.rail.kind == GrindRail.Kind.RAIL
	_spark.emitting = gr
	if gr:
		_spark.amount_ratio = 1.0 if rider.grind.is_slide() else 0.4
		_spark.global_position = p
		var m := _spark.process_material as ParticleProcessMaterial
		m.direction = (-v.normalized() + Vector3.UP * 0.5).normalized()
		m.initial_velocity_min = 1.0; m.initial_velocity_max = 4.0
		m.emission_box_extents = Vector3(0.17, 0.03, 0.17)


func _rate(p: GPUParticles3D, a: float) -> void:
	p.amount_ratio = clampf(a, 0.001, 1.0)
	p.emitting = a > 0.01


func _path(p: GPUParticles3D, at: Vector3, from: Vector3) -> void:
	p.global_position = at
	var m := p.process_material as ShaderMaterial
	m.set_shader_parameter("path_a", from)
	m.set_shader_parameter("path_b", at)


## Samma kast till alla lager. Klumpar flyger kortare, diset hänger kvar.
func _feed(set_: Dictionary, at: Vector3, axis: Vector3, along: Vector2, n: Vector3, carry: Vector3, out: Vector3, vo: Vector2, vu: Vector2, both: float) -> void:
	for k: String in set_:
		var p: GPUParticles3D = set_[k]
		_path(p, at, at + (_last - vis.global_position))
		var f: float = {"fine": 1.0, "lump": 0.82, "haze": 0.75}[k]
		var m := p.process_material as ShaderMaterial
		m.set_shader_parameter("axis", axis); m.set_shader_parameter("along", along)
		m.set_shader_parameter("ground_n", n); m.set_shader_parameter("out_dir", out)
		m.set_shader_parameter("carry", carry * (0.8 if k == "haze" else 1.0))
		m.set_shader_parameter("out_speed", vo * f); m.set_shader_parameter("up_speed", vu * f)
		m.set_shader_parameter("both", both)


func _on_land(q: int, impact: float) -> void:
	if impact > 2.0 and q != RiderBody.Landing.BAIL: # i en bail sprutar varje smäll för sig
		_dent = clampf(impact / 9.0, 0.2, 1.0)
		_puff(clampf(impact / 10.0, 0.2, 1.0))


## Landning, revert och fall: en krans av snö åt båda sidor om brädan
func _puff(a: float) -> void:
	_burst_i = 1 - _burst_i
	_burst_t = 0.25
	var v := rider.velocity
	var ax := _axis()
	var n := rider.field.normal(rider.global_position.x, rider.global_position.z)
	ax = (ax - n * ax.dot(n)).normalized()
	_last = vis.global_position if _last == Vector3.INF else _last
	_feed(_bursts[_burst_i], vis.global_position, ax * HALF * 1.15, Vector2(-1, 1), n, v * 0.58, ax.cross(n), Vector2(0.4, 1.6 + 4.6 * a), Vector2(0.5, 1.5 + 3.6 * a), 0.5)
	for k: String in _bursts[_burst_i]:
		var p: GPUParticles3D = _bursts[_burst_i][k]
		p.amount_ratio = lerpf(0.25, 1.0, a) * (thin if k == "haze" else 0.4 + 0.6 * thin)
		p.seed += 7
		p.restart()


## Kroppen slår i: snön sprutar precis där, åt sidorna och med farten, och det blir en grop
func slam(h: Dictionary) -> void:
	var a: float = clampf(h.size, 0.0, 1.0)
	if a < 0.08: return
	var at: Vector3 = h.at; var n: Vector3 = rider.field.normal(at.x, at.z); var v: Vector3 = h.v
	var hard: bool = h.hard != null
	if hard: at.y = rider.field.height(at.x, at.z); v = (h.n as Vector3) * 2.0 # stammen skakar av sig, inget moln genom väggen
	var way := v - n * v.dot(n)
	way = way.normalized() if way.length() > 0.5 else _axis().slide(n).normalized()
	if h.size > 1.2 and not hard and rider.ragdoll: # ett fall högt uppifrån: molnet följer med kroppen en bit, och kantens snö kommer här, inte uppe i luften
		var with := rider.ragdoll.velocity() * 1.45
		if with.length() > v.length(): v = with
		_puff(0.22)
	var both := 0.4 if _burst_t > 0.0 else 1.0 # kantens moln hänger redan i luften: två på varandra gömmer kroppen
	_slam_i = 5 - _slam_i
	_feed(_bursts[_slam_i], at, way * lerpf(0.2, 0.5, a), Vector2(-1, 1), n, v * 0.62, way.cross(n), Vector2(1.6 + 1.6 * a, 2.2 + 5.4 * h.size), Vector2(0.6, 1.0 + 4.2 * h.size), 0.5) # ut åt sidorna: kroppen ska synas i mitten
	for k: String in _bursts[_slam_i]:
		var p: GPUParticles3D = _bursts[_slam_i][k]
		_path(p, at, at)
		p.amount_ratio = lerpf(0.10, 1.0, a) * (0.35 * thin if k == "haze" else 0.4 + 0.6 * thin) * (0.5 if hard else 1.0) * both
		p.seed += 7
		p.restart()
	if hard or a < 0.25 or h.way == "limbs": return
	var g := {"pos": at - way * (0.2 + 0.3 * a), "side": way.cross(n), "half": 0.08, "depth": 0.0, "edge": 0.0, "churn": 1.0, "along": 0.0}
	var m := g.duplicate(); m.pos = at; m.half = 0.16 + 0.22 * a; m.depth = 0.5 + 0.5 * a; m.along = 0.4
	var e := g.duplicate(); e.pos = at + way * (0.3 + 0.5 * a); e.along = 1.0
	terrain.paint(g, m); terrain.paint(m, e)
