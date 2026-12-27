class_name Graffiti
extends Node3D
## Sprayfärg efter brädan när combon är riktigt lång. Motivet blir vildare ju fler tricks, och färgen försvinner
## efter en stund. Bandet läggs i bitar tätt mot snön; bara den sista biten byggs om medan man åker.
## Färgerna hör till brädan. Slås av i inställningarna. Gränsen och tiden ligger i RideTuning.

const STEP := 0.22 ## Meter mellan bandets tvärsnitt
const BIT := 22 ## Tvärsnitt per bit
const ACROSS := 6 ## Dubbelt så tätt i djupsnö
const WIDE: Array[float] = [0.95, 1.25, 1.50] ## Hela motivets bredd i meter, dis och droppar inräknat
## Färg, kontur och detalj per bräda, i samma ordning som Looks "board"
const PALETTE := [["f04a26", "1b181a", "ffb81c"], ["ffc800", "17151a", "ee3524"], ["ff6f12", "4b2170", "ffc52e"], ["e8500f", "4a1f10", "ffb020"], ["ff2f70", "17131a", "2ec9ee"], ["ffb70f", "2f1f7c", "f0452a"], ["0c9a55", "123a26", "ffb81a"],
	["ff8512", "2b2a2d", "ffd23c"], ["5a55ff", "121016", "b9c6ff"], ["10b3a4", "17151a", "ff86b4"], ["ff9420", "5b2d12", "34b6e6"], ["ffbe12", "24324d", "ee3f2a"], ["f0301f", "17151a", "46bfea"], ["6fdc12", "42208f", "ff3f92"],
	["f2441f", "17151a", "ffd9a0"], ["35b2ee", "16264f", "ffe14a"], ["ff8a1f", "1c181a", "ffd54a"], ["ffc21c", "123f2c", "ff7a2e"], ["f22a20", "141216", "8fdcff"], ["12b8a6", "0f3b46", "ffcf3a"], ["2f62ff", "121a4a", "ff4a34"], ["ff3a2a", "17131a", "ffd23c"],
	["f0701e", "4a2614", "ffc12e"], ["1fa3a0", "123a3c", "f2b632"], ["f0648c", "2b3f6b", "7fdc7a"], ["ffc21c", "17151a", "ee2f22"]]
## Brädor med egna motiv, ritade av tools/graffiti_brands.py. Resten delar på paint_art
const SHEETS := {14: "paint_slask", 15: "paint_hagel", 16: "paint_gnag", 17: "paint_duva", 18: "paint_fan", 19: "paint_slask", 20: "paint_hagel", 21: "paint_gnag",
	22: "paint_tray", 23: "paint_door", 24: "paint_iron", 25: "paint_sign"}

var rider: RiderBody
var terrain: Terrain
var tracker: TrickTracker
var fx: SnowFx
var on := true
var stage := -1 ## -1 = ingen färg, 0-2 = motiv
var now := 0.0
var mat: ShaderMaterial
var bits: Array[Dictionary] = [] ## {node, born}: det som ligger på snön
var _pts: Array[Dictionary] = [] ## Tvärsnitten i biten som byggs just nu
var _node: MeshInstance3D
var _along := 0.0 ## Plats i motivet, i ark
var _run := 0.0
var _splat := false
var _board := -1
var _asked := -1 ## Brädan vars motiv senast hämtades
var _wait := "" ## Arket som läses i bakgrunden
var _art: Texture2D
var _rng := RandomNumberGenerator.new() ## Eget slumptal, så att spelets inte påverkas
var _drops: GPUParticles3D
var _mist: GPUParticles3D
var _pop: GPUParticles3D


func setup(r: RiderBody, t: Terrain, k: TrickTracker, f: SnowFx) -> void:
	rider = r; terrain = t; tracker = k; fx = f
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/graffiti.gdshader")
	mat.render_priority = -128 # under åkarens tuschlinje
	mat.set_shader_parameter("grain_tex", t.material.get_shader_parameter("fine_tex"))
	_drops = _particles("drop", 260, 0.75, false)
	_mist = _particles("mist", 150, 0.9, false)
	_pop = _particles("drop", 150, 1.05, true)
	f.tracked.connect(_on_track)
	k.combo_changed.connect(func() -> void: _splat = k.combo.size() >= start())
	r.teleported.connect(func() -> void: _close(); stage = -1; _splat = false)
	t.wiped.connect(wipe)
	enable(Game.data.graffiti)
	_fetch()


func enable(v: bool) -> void:
	on = v
	if not v:
		wipe(); stage = -1; _splat = false


func start() -> int:
	return int(rider.t.graffiti_streak)


## Motivet för combon just nu: nytt vid gränsen, två tricks till och fyra till
func goal() -> int:
	var n := tracker.combo.size() - start()
	return -1 if not on or n < 0 else mini(n / 2, 2)


static func palette(board: int) -> Array:
	return PALETTE[posmod(board, PALETTE.size())].map(func(h: String) -> Color: return Color(h))


static func sheet(board: int) -> String:
	return "res://assets/textures/%s.png" % SHEETS.get(board, "paint_art")


## Läser motiven i bakgrunden när man byter bräda, så att inget hackar när färgen kommer
func _fetch() -> void:
	var b: int = Game.data.look.board
	if b != _asked:
		if _wait != "": ResourceLoader.load_threaded_get(_wait)
		_asked = b; _wait = sheet(b)
		ResourceLoader.load_threaded_request(_wait)
	if _wait != "" and (stage >= 0 or ResourceLoader.load_threaded_get_status(_wait) != ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		_art = ResourceLoader.load_threaded_get(_wait); _wait = ""


func wipe() -> void:
	_pts = []; _node = null; _run = 0.0
	for b in bits: b.node.queue_free()
	bits = []


func _physics_process(dt: float) -> void:
	if rider == null or not on:
		return
	now += dt
	var g := goal()
	if g != stage:
		_close()
		stage = g
	var tu: RideTuning = rider.t
	if bits.size():
		mat.set_shader_parameter("now", now)
		mat.set_shader_parameter("life", tu.graffiti_life); mat.set_shader_parameter("fade", tu.graffiti_fade)
		while bits.size() and now - bits[0].born > tu.graffiti_life + tu.graffiti_fade + 0.2 and bits[0].node != _node:
			bits.pop_front().node.queue_free()
	_fetch()
	var b: int = Game.data.look.board
	if stage >= 0 and b != _board:
		_board = b
		_colors(palette(b)); mat.set_shader_parameter("art", _art)
	if rider.state != RiderBody.State.GROUND:
		_close()
	elif _splat and stage >= 0: # färgen smäller i snön där tricket landade
		_splat = false
		_land()
	if stage < 0:
		_splat = false


func _colors(c: Array) -> void:
	for m: ShaderMaterial in [mat, (_drops.draw_pass_1 as QuadMesh).material, (_pop.draw_pass_1 as QuadMesh).material]:
		for i in 3: m.set_shader_parameter("c%d" % (i + 1), c[i])
	((_mist.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("color", c[0])


# ---------------------------------------------------------------- bandet

func _on_track(_a: Dictionary, b: Dictionary) -> void:
	if stage < 0 or rider.state != RiderBody.State.GROUND:
		_close()
		return
	var p: Vector3 = b.pos
	if _pts.size() and _pts[-1].pos.distance_to(p) > 2.0:
		_close()
	if _pts.size() < 2 or _pts[-2].pos.distance_to(p) >= STEP:
		if _pts.size() > BIT: # biten är full: nästa tar vid där den slutar
			_build(false)
			_pts = [_pts[-1]]; _node = null
		_pts.append({})
	var from: Dictionary = _pts[-2] if _pts.size() > 1 else {}
	var l: float = 0.0 if from.is_empty() else from.pos.distance_to(p)
	var side: Vector3 = b.side if from.is_empty() else (from.side as Vector3).lerp(b.side, 0.35).normalized()
	_run += l if _pts.size() > 1 and _pts[-1].is_empty() else 0.0
	_pts[-1] = {"pos": p, "side": side, "born": now, "along": _along if from.is_empty() else from.along + l / (WIDE[stage] * 4.0), "grow": smoothstep(0.0, 0.8, _run),
		"half": b.half, "deep": b.depth * SnowTracks.DEEPEST * 0.92 if terrain.field.deep > 0.0 else 0.0}
	if _pts.size() > 1:
		_build(false)


## Avslutar bandet med en spets, som när man lyfter burken
func _close() -> void:
	if _pts.size() > 1:
		_along = fposmod(_pts[-1].along, 1.0)
		_build(true)
	_pts = []; _node = null; _run = 0.0


func _build(end: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Vector3 = _pts[-1].pos
	var base := floorf(_pts[0].along); var across := ACROSS * 2 if terrain.field.deep > 0.0 else ACROSS
	for q in _pts:
		var w: float = WIDE[stage] * q.grow * (smoothstep(0.0, 0.7, q.pos.distance_to(last)) if end else 1.0)
		for i in across + 1:
			var t := float(i) / across
			var at: Vector3 = q.pos + q.side * (t - 0.5) * w
			at.y = terrain.field.height(at.x, at.z)
			if q.deep > 0.0: # följer fåran ner och vallarna upp
				var o: float = absf(t - 0.5) * w - q.half
				at.y += q.deep * (0.62 * exp(-pow((o - 0.14) / 0.17, 2.0)) - 1.0 + smoothstep(-0.06, 0.10, o))
			st.set_normal(terrain.field.normal(at.x, at.z) if i % 3 == 0 else Vector3.UP)
			st.set_color(Color(1, 1, 1)); st.set_uv(Vector2(q.along - base, (stage + 0.004 + t * 0.992) * 0.25)); st.set_uv2(Vector2(q.born, 0))
			st.add_vertex(at)
	_faces(st, across, _pts.size() - 1)
	if _node == null:
		_node = _lay(0.0)
	_node.mesh = st.commit()
	bits[-1].born = now


func _faces(st: SurfaceTool, across: int, rows: int) -> void:
	for r in rows:
		for i in across:
			var a := r * (across + 1) + i
			for v: int in [a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1]: st.add_index(v)


func _lay(offset: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.sorting_offset = offset
	add_child(n)
	bits.append({"node": n, "born": now})
	return n


# ---------------------------------------------------------------- landningen

func _land() -> void:
	var p := rider.global_position
	var size := 1.9 + 0.35 * stage
	var turn := _rng.randf() * TAU
	var which := _rng.randi_range(0, 1) * 2 + (1 if stage > 0 else 0) # stjärnan kommer från andra nivån
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in 9:
		for i in 9:
			var q := Vector2(i, r) / 8.0
			var o := (q - Vector2(0.5, 0.5)).rotated(turn) * size
			var x := p.x + o.x; var z := p.z + o.y
			st.set_normal(terrain.field.normal(x, z)); st.set_color(Color(1, 1, 1))
			st.set_uv(Vector2((which + 0.004 + q.x * 0.992) * 0.25, (3.004 + q.y * 0.992) * 0.25)); st.set_uv2(Vector2(now, 0))
			st.add_vertex(Vector3(x, terrain.field.height(x, z), z))
	_faces(st, 8, 8)
	_close()
	_lay(4.0).mesh = st.commit()
	var n := rider.field.normal(p.x, p.z)
	var m := _pop.process_material as ShaderMaterial
	m.set_shader_parameter("path_a", p); m.set_shader_parameter("path_b", p + rider.velocity * 0.06)
	m.set_shader_parameter("ground_n", n); m.set_shader_parameter("carry", rider.velocity * 0.72)
	m.set_shader_parameter("axis", -Basis(rider.cur_q).z * 0.6); m.set_shader_parameter("out_dir", (-Basis(rider.cur_q).z).cross(n).normalized())
	_stars(_pop)
	_pop.amount_ratio = 0.5 + 0.25 * stage
	_pop.global_position = p
	_pop.restart()


# ---------------------------------------------------------------- partiklar

func _particles(kind: String, n: int, life: float, pop: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n; p.lifetime = life; p.local_coords = false; p.fixed_fps = 0; p.interpolate = false
	p.use_fixed_seed = true; p.seed = 77 + n
	p.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/spray_move.gdshader")
	var d := ShaderMaterial.new(); d.shader = load("res://shaders/%s.gdshader" % ("paint_drop" if kind == "drop" else "spray"))
	var move := {"size": Vector2(0.014, 0.052), "drag": 0.7, "gravity": 9.8, "scatter": 0.42, "bounce": 0.45, "lift": 0.7, "both": 0.5, "out_speed": Vector2(0.4, 2.6), "up_speed": Vector2(1.0, 3.4)}
	if kind == "drop":
		d.set_shader_parameter("atlas", load("res://assets/textures/paint_drops.png"))
	else: # sprejdimman ur burken
		move = {"size": Vector2(0.05, 0.13), "grow": 2.4, "density": 0.26, "fade": 0.05, "drag": 3.0, "gravity": 0.3, "scatter": 0.35, "swirl": 0.3, "lift": 0.4, "both": 0.5, "out_speed": Vector2(0.2, 1.3), "up_speed": Vector2(0.2, 1.2)}
		d.set_shader_parameter("atlas", load("res://assets/textures/spray_cloud.png"))
		for k: Array in [["soft", 0.25], ["near_fade", Vector2(0.8, 2.4)], ["erode", 0.9], ["fill", 0.9], ["glow", 0.4]]: d.set_shader_parameter(k[0], k[1])
	if pop:
		move.merge({"size": Vector2(0.018, 0.075), "scatter": 0.55, "out_speed": Vector2(0.8, 5.2), "up_speed": Vector2(1.6, 5.4)}, true)
		p.one_shot = true; p.explosiveness = 0.95
	for k: String in move: m.set_shader_parameter(k, move[k])
	p.process_material = m
	var q := QuadMesh.new(); q.material = d
	d.render_priority = 2 if kind == "drop" else 1
	p.draw_pass_1 = q
	p.emitting = false
	add_child(p)
	return p


func _stars(p: GPUParticles3D) -> void:
	((p.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("stars", [0.0, 0.10, 0.24][maxi(stage, 0)])


func _process(_dt: float) -> void:
	if rider == null:
		return
	var v := rider.velocity
	var spray := stage >= 0 and rider.state == RiderBody.State.GROUND and v.length() > 1.5
	for p: GPUParticles3D in [_drops, _mist]:
		p.emitting = spray
		if spray:
			var ax := -Basis(rider.cur_q).z
			var at := fx.vis.global_position + rider.focus
			p.global_position = at
			p.amount_ratio = [0.45, 0.72, 1.0][stage]
			var m := p.process_material as ShaderMaterial
			m.set_shader_parameter("path_a", at - v * _dt); m.set_shader_parameter("path_b", at)
			m.set_shader_parameter("axis", ax * 0.5); m.set_shader_parameter("ground_n", rider.ground_n)
			m.set_shader_parameter("out_dir", v.cross(rider.ground_n).normalized())
			m.set_shader_parameter("carry", v * (0.62 if p == _drops else 0.35))
	fx.thin = 0.3 if stage >= 0 else 1.0
	if spray: _stars(_drops)
	for p: GPUParticles3D in [_drops, _mist, _pop]:
		((p.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("seen_from", v)
