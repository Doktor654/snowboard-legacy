class_name RiderVisual
extends Node3D
## Ritar åkaren: blandar Blender-poser, lägger på fjädring och släng, låser sedan fötter
## och grepphand med IK. Läser bara av RiderBody.

const MODEL := "res://assets/models/rider.glb"
const THIGH := 0.43
const SHIN := 0.40
const UARM := 0.285
const FARM := 0.265
const GRABS: Array[String] = ["nose", "tail", "melon", "indy", "method", "mute", "stalefish", "seatbelt"]
const SIDES: Array[String] = ["L", "R"]

var rider: RiderBody
var skel: Skeleton3D
var body: MeshInstance3D
var mats := {}
var force_pose := "" ## För bildscenarier och garderoben
var force_wind := 0.0

static var _lib := {} ## namn -> [PackedVector4 rotationer, höftposition]
static var _meta := {}

var _b := {} ## bennamn -> index
var _w := {} ## posnamn -> vikt
var _rot: Array[Quaternion] = []
var _hips := Vector3.ZERO
var _foot := {} ## vristens målposition och rotation i brädans rum
var _sink := 0.0 ## knäfjädring, negativt = ihoptryckt
var _sink_v := 0.0
var _hit := 0.0 ## landningsstöt som väntar på att gå in i knäna
var _push := 0.0
var _last_vy := 0.0
var _twist := 0.0
var _twist_v := 0.0
var _last_steer := 0.0
var _pivot := 0.0
var _edge := 0.0
var _land := 0.0
var _wobble := 0.0
var _stoked := 0.0
var _pop := 0.0
var _grab_w := 0.0
var _grab_hand := ""
var _grab_pt := Vector3.ZERO
var _rag: Ragdoll
var _anim_rot: Array[Quaternion] = []
var _anim_hips := Vector3.ZERO
var _rag_rot: Array[Quaternion] = []
var _rag_hips := Vector3.ZERO
var _rag_xf := Transform3D.IDENTITY
var _t := 0.0


var _base: Array[Quaternion] = []
var _base_hips := Vector3.ZERO
var _vy_s := 0.0
var _arm_go := 0.0
var _dip := 0.0
var _dip_go := 0.0
var _arm_v := 0.0
var _up_f := Vector3.UP
var _grab_go := 0.0
var _q_t := 1.0
var _wind := 0.0
var _wind_v := 0.0
var _q_off := Quaternion.IDENTITY ## Skillnad som får glida ut vid lägesbyte
var _q_last := Quaternion.IDENTITY
var _q_state := -1
var _rag_off := Vector3.ZERO ## Ragdollens avstånd till åkaren när den släppte


static func free_shared() -> void:
	_lib = {}; _meta = {}


func _ready() -> void:
	var root: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(root)
	skel = root.find_children("*", "Skeleton3D")[0]
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		if m.name.begins_with("Body"):
			body = m
	for i in skel.get_bone_count():
		_b[skel.get_bone_name(i).replace(".", "_")] = i
	if _lib.is_empty():
		_read_poses(root)
	var ap := root.find_children("*", "AnimationPlayer")
	if ap.size():
		ap[0].queue_free()
	for i in skel.get_bone_count():
		_rot.append(skel.get_bone_rest(i).basis.get_rotation_quaternion())
	_rag_rot = _rot.duplicate()
	for s in SIDES:
		_foot[s] = skel.get_bone_global_rest(_b["foot_" + s])
	body.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	_setup_materials(root)
	apply_look(Game.data.look)
	if rider:
		_connect()


func _read_poses(root: Node3D) -> void:
	_meta = JSON.parse_string(FileAccess.get_file_as_string("res://data/poses.json"))
	var ap: AnimationPlayer = root.find_children("*", "AnimationPlayer")[0]
	var anim := ap.get_animation(ap.get_animation_list()[0])
	for k in _meta.poses.size():
		var t: float = k / float(_meta.fps)
		var rots: Array[Quaternion] = []
		for i in skel.get_bone_count():
			rots.append(skel.get_bone_rest(i).basis.get_rotation_quaternion())
		var hp := skel.get_bone_rest(_b["hips"]).origin
		for tr in anim.get_track_count():
			var bone := skel.find_bone(anim.track_get_path(tr).get_concatenated_subnames())
			if bone < 0:
				continue
			if anim.track_get_type(tr) == Animation.TYPE_ROTATION_3D:
				rots[bone] = anim.rotation_track_interpolate(tr, t)
			elif anim.track_get_type(tr) == Animation.TYPE_POSITION_3D and bone == _b["hips"]:
				hp = anim.position_track_interpolate(tr, t)
		_lib[_meta.poses[k]] = [rots, skel.get_bone_rest(_b["root"]) * hp] # höften i brädans rum: y är uppåt
	_align()
	var rest := {"board": Quaternion.IDENTITY}
	for n: String in Ragdoll.BONES:
		rest[n] = skel.get_bone_global_rest(_b[n]).basis.get_rotation_quaternion()
	JointLimits.setup(rest)


func _setup_materials(root: Node3D) -> void:
	var sh: Shader = load("res://shaders/cloth.gdshader")
	var spec := { # färg, råhet, metall, fladder
		"jacket": ["5f6636", 0.92, 0.0, 0.0035], "pants": ["3a3835", 0.95, 0.0, 0.004], "skin": ["d3a07c", 0.6, 0.0, 0.0],
		"gaiter": ["b8442a", 0.95, 0.0, 0.002], "beanie": ["1d1d1f", 1.0, 0.0, 0.0], "lens": ["ef8420", 0.08, 0.75, 0.0],
		"frame": ["17171a", 0.5, 0.0, 0.0], "glove": ["26231f", 0.8, 0.0, 0.0], "boot": ["4a4038", 0.8, 0.0, 0.0],
		"sole": ["bdb29c", 0.9, 0.0, 0.0], "lace": ["d8ccb0", 0.9, 0.0, 0.0], "binding": ["1c1c1f", 0.45, 0.1, 0.0],
		"board_edge": ["8d9096", 0.3, 0.8, 0.0], "board_top": ["ffffff", 0.35, 0.0, 0.0], "board_base": ["ffffff", 0.3, 0.0, 0.0]}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		for i in m.mesh.get_surface_count():
			var n := m.mesh.surface_get_material(i).resource_name
			var s: Array = spec.get(n, ["ff00ff", 0.8, 0.0, 0.0])
			var mt := ShaderMaterial.new()
			mt.shader = sh
			mt.set_shader_parameter("tint", Color(s[0]))
			mt.set_shader_parameter("rough", s[1])
			mt.set_shader_parameter("metal", s[2])
			mt.set_shader_parameter("flutter", s[3])
			if n in ["lens", "board_top", "board_base", "board_edge", "binding", "skin"]:
				mt.set_shader_parameter("weave", 0.0)
			var tp := "res://assets/textures/%s.png" % n
			if ResourceLoader.exists(tp):
				mt.set_shader_parameter("tex", load(tp))
				mt.set_shader_parameter("use_tex", true)
			m.set_surface_override_material(i, mt)
			mats[n] = mt


func apply_look(look: Dictionary) -> void:
	for c: String in ["jacket", "pants", "beanie"]:
		mats[c].set_shader_parameter("tint", Color(Looks.ITEMS[c][clampi(look[c], 0, Looks.ITEMS[c].size() - 1)].color))
	mats["lens"].set_shader_parameter("tint", Color(Looks.ITEMS.goggles[look.goggles].color))
	for side: String in ["top", "base"]:
		var p := "res://assets/textures/board_%d_%s.png" % [look.board, side]
		if ResourceLoader.exists(p):
			mats["board_" + side].set_shader_parameter("tex", load(p))
			mats["board_" + side].set_shader_parameter("use_tex", true)


func _connect() -> void:
	_build_ragdoll()
	rider.landed.connect(func(q: RiderBody.Landing, impact: float) -> void:
		_hit += clampf(impact * 0.42, 0.0, 5.0)
		_land = clampf(impact / 9.0, 0.25, 1.0)
		if q == RiderBody.Landing.SLOPPY:
			_wobble = 1.0
		elif q == RiderBody.Landing.CLEAN and rider.air_time > 1.3:
			_stoked = 1.0)
	rider.popped.connect(func(p: float, _l: bool) -> void: _pop = clampf(p / 4.0, 0.4, 1.0))
	rider.bailed.connect(func(_c: String) -> void: _start_ragdoll())
	rider.recovered.connect(_end_ragdoll)
	rider.teleported.connect(func() -> void:
		_rag.stop(); _sink = 0.0; _sink_v = 0.0; _hit = 0.0; _push = 0.0; _pivot = 0.0; _wobble = 0.0; _stoked = 0.0; _w.clear(); _last_vy = 0.0)


# ------------------------------------------------------------------ val av pose

func _targets() -> Dictionary:
	var g := {}
	if force_pose != "":
		return {force_pose: 1.0}
	var lead_l := rider.switch_stance == bool(Game.data.goofy) # vänster fot främst
	var sx := "" if lead_l else "_sw"
	match rider.state:
		RiderBody.State.GROUND:
			if rider.waiting:
				g["idle" + sx] = 1.0
				return g
			var ln := clampf(rider.lean / deg_to_rad(rider.t.lean_max_deg), -1.2, 1.2)
			var toe := (ln > 0.0) == lead_l
			var a := absf(ln)
			var deep := smoothstep(0.62, 1.05, a)
			g["ride" + sx] = maxf(0.0, 1.0 - a * 1.6)
			g[("carve_toe" if toe else "carve_heel") + sx] = clampf(a * 1.6, 0.0, 1.0) * (1.0 - deep)
			g[("deep_toe" if toe else "deep_heel") + sx] = deep
			_mix(g, "tuck" + sx, rider.tuck * 0.9)
			if rider.brake > 0.05:
				_mix(g, ("carve_heel" if (rider.brake_side > 0.0) == lead_l else "carve_toe") + sx, rider.brake)
			_mix(g, "stoked" + sx, smoothstep(0.0, 0.3, _stoked) * smoothstep(1.0, 0.85, _stoked) * (1.0 - a) * 0.9)
			_mix(g, "crouch" + sx, rider.crouch)
			_mix(g, "land" + sx, _land * 0.8)
			_mix(g, "wobble" + sx, _wobble * (0.6 + 0.4 * sin(_t * 9.0)))
			_mix(g, "getup" + sx, smoothstep(0.25, 0.9, rider.recover))
		RiderBody.State.AIR:
			g["air" + sx] = 1.0
			var sr := clampf(rider.spin_rate / 6.0, -1.0, 1.0)
			_mix(g, ("spin_l" if (sr > 0.0) == lead_l else "spin_r") + sx, absf(sr) * 0.9)
			_mix(g, "flip" + sx, clampf(absf(rider.flip_rate) / 5.0, 0.0, 1.0) * 0.85)
			_mix(g, "pop" + sx, _pop)
			if rider.grab != RiderInput.Grab.NONE:
				g.clear()
				var n: String = "grab_" + GRABS[rider.grab]
				var tw := rider.tweak
				g[n + sx] = 1.0 - absf(tw)
				if absf(tw) > 0.01:
					g[n + ("_a" if (tw < 0.0) == lead_l else "_b") + sx] = absf(tw)
			elif rider.land_eta < 0.35: # sträck ut benen och möt snön
				_mix(g, "ride" + sx, (0.35 - rider.land_eta) / 0.35 * 0.7)
		RiderBody.State.GRIND:
			var sl := absf(sin(rider.grind.turn))
			g["grind" + sx] = 1.0 - sl
			g["slide" + sx] = sl
			_mix(g, "crouch" + sx, rider.crouch * 0.8)
			_mix(g, "wobble" + sx, smoothstep(0.55, 1.0, absf(rider.grind.balance)) * 0.8)
		RiderBody.State.BAIL:
			g["getup" + sx] = 1.0
	return g


func _mix(g: Dictionary, n: String, w: float) -> void:
	if w <= 0.001:
		return
	w = minf(w, 1.0)
	for k: String in g:
		g[k] *= 1.0 - w
	g[n] = g.get(n, 0.0) + w


func _process(dt: float) -> void:
	_t += dt
	_land = move_toward(_land, 0.0, dt * 2.6)
	_wobble = move_toward(_wobble, 0.0, dt * 1.3)
	_stoked = move_toward(_stoked, 0.0, dt * 0.75) if _land < 0.2 else _stoked
	_pop = move_toward(_pop, 0.0, dt * 3.4)
	var tg := _targets()
	var rate := 13.0
	if rider and rider.state == RiderBody.State.AIR:
		rate = rider.t.grab_speed if rider.grab != RiderInput.Grab.NONE else 9.0
	elif rider and rider.state == RiderBody.State.GROUND:
		rate = 15.0
	var k := 1.0 if _w.is_empty() or force_pose != "" else 1.0 - exp(-rate * dt)
	var sum := 0.0
	for n: String in tg:
		if not _w.has(n):
			_w[n] = 0.0
	for n: String in _w.keys():
		_w[n] = lerpf(_w[n], tg.get(n, 0.0), k)
		if _w[n] < 0.002 and not tg.has(n):
			_w.erase(n)
		else:
			sum += _w[n]
	_blend(sum, dt)
	if rider and force_pose == "":
		_place(dt)
		_springs(dt)
		_grab_target(dt)
	_feet()
	if _grab_w > 0.01:
		_reach(_grab_hand, _grab_pt, smoothstep(0.0, 1.0, _grab_w))
	if rider and ((_rag and _rag.active) or rider.recover > 0.0) and force_pose == "":
		_ragdoll_layer(dt)
	_commit()
	var wind := force_wind if rider == null else clampf(rider.speed() / 16.0, 0.12, 1.6)
	mats["jacket"].set_shader_parameter("wind", wind)
	mats["pants"].set_shader_parameter("wind", wind)
	mats["gaiter"].set_shader_parameter("wind", wind)


## Vägd summa av alla poser. Poserna ligger på samma halvklot (_align), så summan är alltid
## kontinuerlig och oberoende av ordning: ingen led kan slå runt när vikterna ändras.
func _blend(sum: float, dt: float) -> void:
	var out: Array[Quaternion] = []
	out.resize(_rot.size()); out.fill(Quaternion(0, 0, 0, 0))
	var hp := Vector3.ZERO
	for n: String in _w:
		var w: float = _w[n] / maxf(sum, 0.001)
		var src: Array = _lib[n]
		for i in out.size():
			out[i] += (src[0][i] as Quaternion) * w
		hp += (src[1] as Vector3) * w
	var k := 1.0 if force_pose != "" or _base.is_empty() else 1.0 - exp(-26.0 * dt)
	if _base.is_empty():
		_base = out.duplicate(); _base_hips = hp
	_base_hips = _base_hips.lerp(hp, k)
	for i in out.size(): # ett andra led ger mjuk start och mjukt stopp
		_base[i] = _base[i].normalized().slerp(out[i].normalized(), k).normalized()
		_rot[i] = _base[i]
	_hips = _base_hips


## Samma halvklot som viloläget "ride" för varje ben
static func _align() -> void:
	var ref: Array = _lib["ride"][0]
	for n: String in _lib:
		var r: Array = _lib[n][0]
		for i in r.size():
			if (r[i] as Quaternion).dot(ref[i]) < 0.0:
				r[i] = -(r[i] as Quaternion)


# ------------------------------------------------------------------ placering

func _place(dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var pos := rider.prev_pos.lerp(rider.global_position, f)
	var q := rider.prev_q.slerp(rider.cur_q, f)
	if Game.data.goofy:
		q = q * Quaternion(Vector3.UP, PI)
	# landning, rail och avstamp byter räknesätt: låt vinkeln glida över i stället för att hoppa
	if _q_state != rider.state:
		_q_off = q.inverse() * _q_last if _q_state >= 0 and _q_state != RiderBody.State.BAIL and rider.state != RiderBody.State.BAIL else Quaternion.IDENTITY
		if _q_off.get_angle() > 1.2:
			_q_off = Quaternion.IDENTITY
		_q_state = rider.state; _q_t = 0.0
	_q_t += dt
	var left := (1.0 + 20.0 * _q_t) * exp(-20.0 * _q_t) # startar och slutar utan ryck
	q = q * Quaternion.IDENTITY.slerp(_q_off, left)
	var up0 := q * Vector3.UP
	_up_f = _up_f.lerp(up0, 1.0 - exp(-(30.0 if rider.state == RiderBody.State.GROUND else 90.0) * dt)).normalized()
	if up0.dot(_up_f) > 0.7:
		q = Quaternion(up0, _up_f) * q if up0.distance_squared_to(_up_f) > 1e-9 else q
	else:
		_up_f = up0
	_q_last = q
	var dip := 0.0
	if rider.state == RiderBody.State.GROUND: # nos eller svans tar i först
		for e_: float in [-0.7, 0.7]:
			var end := pos + q * Vector3(0, 0, e_)
			dip = maxf(dip, rider.field.height(end.x, end.z) - end.y)
	_dip_go = lerpf(_dip_go, minf(dip, 0.3), 1.0 - exp(-40.0 * dt))
	_dip = lerpf(_dip, _dip_go, 1.0 - exp(-40.0 * dt))
	pos.y += _dip
	var air := rider.state == RiderBody.State.AIR
	var goal := minf(clampf(rider.air_time / 0.18, 0.0, 1.0), clampf(rider.land_eta / 0.22, 0.0, 1.0)) if air else 0.0
	_pivot = lerpf(_pivot, goal, 1.0 - exp(-14.0 * dt))
	var up := q * Vector3.UP
	pos += (Vector3.UP - up) * RiderBody.COM * _pivot + up * maxf(0.0, 0.78 - _hips.y) * 0.75 * _pivot
	# kantning: brädan reser sig på kanten men skär aldrig ner i snön
	var e := rider.lean * 0.62 if rider.state == RiderBody.State.GROUND else (rider.grind.balance * 0.4 if rider.state == RiderBody.State.GRIND else 0.0)
	if rider.state == RiderBody.State.GROUND:
		e += rider.brake * rider.brake_side * -0.32 + rider.slip * 0.4
	_edge = lerpf(_edge, e, 1.0 - exp(-16.0 * dt))
	var travel := RiderBody.yaw_dir(rider.heading)
	var axis := (travel - up * travel.dot(up)).normalized() if rider.state != RiderBody.State.AIR else -Basis(q).z
	if absf(_edge) > 0.001:
		q = Quaternion(axis, _edge) * q
		pos += up * 0.135 * absf(sin(_edge))
	global_transform = Transform3D(Basis(q), pos)


func _springs(dt: float) -> void:
	# knän: kroppen har egen tröghet i höjdled och brädan rör sig under den
	_vy_s = lerpf(_vy_s, rider.velocity.y, 1.0 - exp(-32.0 * dt)) # fysiken går i egna steg: jämna ut
	var vy := _vy_s
	var gr := rider.state == RiderBody.State.GROUND
	var acc := clampf((vy - _last_vy) / maxf(dt, 0.001), -60.0, 60.0) if gr and rider.time_in_state > 0.05 else 0.0
	_last_vy = vy
	var h := minf(dt, 0.033)
	var push := _hit * (1.0 - exp(-38.0 * dt)) # stöten går in i knäna över några bilder
	_hit -= push
	_push = lerpf(_push, push / maxf(dt, 0.001), 1.0 - exp(-60.0 * dt))
	_sink_v -= _push * h
	_sink_v += (-acc * 0.55 - 150.0 * _sink - 17.0 * _sink_v) * h
	_sink = clampf(_sink + _sink_v * h, -0.30, 0.10)
	_arm_go = lerpf(_arm_go, _sink_v, 1.0 - exp(-22.0 * dt)) # armarna känner stöten lite efter benen
	_arm_v = lerpf(_arm_v, _arm_go, 1.0 - exp(-22.0 * dt))
	var room := maxf(0.0, _hips.y - 0.40)
	_hips.y += maxf(_sink, -room)
	# överkroppen släpar efter i svängarna
	var st := rider.steer_s
	var ds := clampf((st - _last_steer) / maxf(dt, 0.001), -8.0, 8.0)
	_last_steer = st
	_twist_v += (ds * 1.6 - 60.0 * _twist - 9.0 * _twist_v) * h
	_twist += _twist_v * h
	var bob := sin(_t * 2.1) * 0.012 + sin(_t * 5.3) * 0.006 * clampf(rider.speed() / 15.0, 0.0, 1.0)
	_hips.y += bob * (1.0 if gr else 0.0)
	# uppvridning: axlarna vrids emot och släpps lös i avstampet
	_wind_v += (120.0 * ((rider.wind if rider.state != RiderBody.State.BAIL else 0.0) - _wind) - 21.0 * _wind_v) * h
	_wind += _wind_v * h
	_add("spine", Vector3.UP, _wind * 0.30)
	_add("chest", Vector3.UP, _wind * 0.50)
	_add("head", Vector3.UP, -_wind * 0.45)
	_add("chest", Vector3.UP, _twist * 0.9)
	_add("spine", Vector3.UP, _twist * 0.5)
	_add("head", Vector3.UP, -_twist * 0.9)
	_add("chest", Vector3.RIGHT, -_sink * 0.9)
	for s in SIDES: # armarna gungar lite för sig
		var sg := 1.0 if s == "L" else -1.0
		if s != _grab_hand or _grab_w < 0.1:
			_add("uarm_" + s, Vector3.RIGHT, _arm_v * 0.10 + _twist * 0.4 * sg + sin(_t * 2.1 + sg) * 0.03)
			_add("farm_" + s, Vector3.RIGHT, _arm_v * 0.08 + sin(_t * 2.7 + sg * 2.0) * 0.04)


func _add(bone: String, axis: Vector3, a: float) -> void:
	_rot[_b[bone]] = _rot[_b[bone]] * Quaternion(axis, a)


# ------------------------------------------------------------------ IK i brädans rum

func _global(i: int) -> Transform3D:
	var p := skel.get_bone_parent(i)
	var org := skel.get_bone_rest(_b["root"]).affine_inverse() * _hips if i == _b["hips"] else skel.get_bone_rest(i).origin
	var x := Transform3D(Basis(_rot[i]), org)
	return x if p < 0 else _global(p) * x


func _set_global_rot(i: int, q: Quaternion) -> void:
	_rot[i] = (_global(skel.get_bone_parent(i)).basis.get_rotation_quaternion().inverse() * q).normalized()


## Vrider två ben så att kedjans ände hamnar i target, med leden kvar åt samma håll.
func _two_bone(a: int, b: int, l1: float, l2: float, target: Vector3) -> void:
	var ga := _global(a)
	var gb := _global(b)
	var d := target - ga.origin
	var l := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.9995)
	var dn := d.normalized()
	var pole := gb.origin - ga.origin
	pole += ga.basis.z.normalized() * 0.12 # benets z pekar dit leden böjs: stadigt även när benet är nästan rakt
	pole -= dn * pole.dot(dn)
	pole = pole.normalized()
	var c := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	var mid := ga.origin + dn * l1 * c + pole * l1 * sqrt(1.0 - c * c)
	var qa := ga.basis.get_rotation_quaternion()
	_set_global_rot(a, _arc(ga.basis.y.normalized(), (mid - ga.origin).normalized()) * qa)
	gb = _global(b)
	_set_global_rot(b, _arc(gb.basis.y.normalized(), (ga.origin + dn * l - mid).normalized()) * gb.basis.get_rotation_quaternion())


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(a, b) if a.dot(b) > -0.9999 and a.distance_squared_to(b) > 1e-10 else Quaternion.IDENTITY


func _feet() -> void:
	for s in SIDES:
		var ft: Transform3D = _foot[s]
		_two_bone(_b["thigh_" + s], _b["shin_" + s], THIGH, SHIN, ft.origin)
		_set_global_rot(_b["foot_" + s], ft.basis.get_rotation_quaternion())


func _grab_target(dt: float) -> void:
	var on := rider.state == RiderBody.State.AIR and rider.grab != RiderInput.Grab.NONE
	if on:
		var m: Dictionary = _meta.grabs[GRABS[rider.grab]]
		var lead_l := rider.switch_stance == bool(Game.data.goofy)
		var hand: String = m.hand if lead_l else ("R" if m.hand == "L" else "L")
		if hand != _grab_hand:
			_grab_w = 0.0; _grab_go = 0.0
		_grab_hand = hand
		_grab_pt = Vector3(m.point[0], m.point[1], m.point[2] if lead_l else -m.point[2])
	_grab_go = lerpf(_grab_go, 1.0 if on else 0.0, 1.0 - exp(-rider.t.grab_speed * 1.9 * dt))
	_grab_w = lerpf(_grab_w, _grab_go, 1.0 - exp(-rider.t.grab_speed * 1.9 * dt))


func _reach(s: String, pt: Vector3, w: float) -> void:
	var a: int = _b["uarm_" + s]; var b: int = _b["farm_" + s]; var h: int = _b["hand_" + s]
	var sh := _global(a).origin
	var hl: float = _meta.hand
	var wrist := pt - (pt - sh).normalized() * hl
	# når armen inte fram sänks kroppen, så att handen alltid är på brädan
	var gap := (wrist - sh).length() - (UARM + FARM) * 0.995
	gap = (gap + sqrt(gap * gap + 0.0009)) * 0.5 # mjuk övergång i stället för en skarp gräns
	_hips += (wrist - sh).normalized() * gap * w
	_feet()
	sh = _global(a).origin
	var ra := _rot[a]; var rb := _rot[b]; var rh := _rot[h]
	_two_bone(a, b, UARM, FARM, wrist)
	var gh := _global(h)
	var q := _arc(gh.basis.y.normalized(), (pt - gh.origin).normalized())
	_set_global_rot(h, q * gh.basis.get_rotation_quaternion())
	# glid från animationen till greppet led för led: armbågen kan aldrig slå runt
	_rot[a] = ra.slerp(_rot[a], w); _rot[b] = rb.slerp(_rot[b], w); _rot[h] = rh.slerp(_rot[h], w)


## Kroppsdelarnas vinklar i brädans rum, för ledgränserna
func body_rotations() -> Dictionary:
	var o := {"board": Quaternion.IDENTITY}
	for n: String in Ragdoll.BONES:
		o[n] = _global(_b[n]).basis.get_rotation_quaternion()
	return o


## Avstånd mellan handflatan och greppunkten i meter (för tester)
func grab_error() -> float:
	var g := _global(_b["hand_" + _grab_hand])
	return (g * Vector3(0, _meta.hand, 0)).distance_to(_grab_pt)


func foot_error() -> float:
	var e := 0.0
	for s in SIDES:
		e = maxf(e, _global(_b["foot_" + s]).origin.distance_to((_foot[s] as Transform3D).origin))
	return e


func _commit() -> void:
	for i in _rot.size():
		skel.set_bone_pose_rotation(i, _rot[i])
	skel.set_bone_pose_position(_b["hips"], skel.get_bone_rest(_b["root"]).affine_inverse() * _hips)


# ------------------------------------------------------------------ ragdoll

func _build_ragdoll() -> void:
	var rest := {}
	for n: String in Ragdoll.BONES:
		rest[n] = skel.get_bone_global_rest(_b[n])
	_rag = Ragdoll.new()
	_rag.name = "Ragdoll"
	add_child(_rag)
	_rag.build(rest, skel.get_bone_global_rest(_b["spine"]).origin, skel.get_bone_global_rest(_b["neck"]).origin,
		{"L": (_foot["L"] as Transform3D).origin, "R": (_foot["R"] as Transform3D).origin}, rider.field)
	rider.ragdoll = _rag


func _start_ragdoll() -> void:
	# exakt den pose som syntes på senaste bilden, flyttad till fysikens läge just nu
	var g := global_transform
	g.origin += rider.global_position - rider.prev_pos.lerp(rider.global_position, Engine.get_physics_interpolation_fraction())
	var pose := {"board": g}
	for n: String in Ragdoll.BONES:
		pose[n] = g * _global(_b[n])
	var spin := Vector3.UP * (rider.bail_spin.x) + rider.air_right * rider.bail_spin.y
	var v := rider.bail_from
	var flat := Vector3(v.x, 0, v.z)
	var tumble := Vector3.UP.cross(flat).limit_length(20.0) * 4.0 if rider.bail_ground else Vector3.ZERO
	_rag.start(pose, v, spin.limit_length(14.0), tumble)
	_anim_rot = _rot.duplicate(); _anim_hips = _hips


func _end_ragdoll() -> void:
	_rag.stop()


func _ragdoll_layer(_dt: float) -> void:
	if _rag.active:
		var f := Engine.get_physics_interpolation_fraction()
		var bx := _rag.bone("board", f)
		var q := {}
		for n: String in Ragdoll.BONES:
			q[n] = _rag.rel(n, f).basis.get_rotation_quaternion()
		for j: String in ["spine", "neck", "shoulder_L", "shoulder_R", "elbow_L", "elbow_R", "hip_L", "hip_R"]:
			var d: Array = JointLimits.JOINTS[j]
			q[d[1]] = JointLimits.clamped(j, q[d[0]], q[d[1]]) # fysiken kan ge efter någon grad, bilden aldrig
		_hips = _rag.rel("hips", f).origin - _rag.slack(f)
		var rest := func(n: String) -> Quaternion: return skel.get_bone_rest(_b[n]).basis.get_rotation_quaternion()
		var spine_rel: Quaternion = ((q.hips as Quaternion).inverse() * (q.chest as Quaternion) * (rest.call("chest") as Quaternion).inverse() * (rest.call("spine") as Quaternion).inverse()).normalized()
		_set_global_rot(_b["hips"], q.hips)
		_rot[_b["spine"]] = Quaternion.IDENTITY.slerp(spine_rel, 0.5) * rest.call("spine")
		_set_global_rot(_b["chest"], q.chest)
		_rot[_b["neck"]] = rest.call("neck")
		var hn := _global(_b["neck"]).basis.get_rotation_quaternion()
		var hd: Quaternion = (q.head as Quaternion) * (rest.call("head") as Quaternion).inverse()
		_set_global_rot(_b["neck"], hn.slerp(hd, 0.5))
		_set_global_rot(_b["head"], q.head)
		for s in SIDES:
			_rot[_b["shoulder_" + s]] = rest.call("shoulder_" + s)
			_set_global_rot(_b["uarm_" + s], q["uarm_" + s])
			_set_global_rot(_b["farm_" + s], q["farm_" + s])
			_rot[_b["hand_" + s]] = (rest.call("hand_" + s) as Quaternion) * Quaternion(Vector3.RIGHT, 0.15 * sin(_rag.time * 5.0 + _b["hand_" + s]))
			var lg := Ragdoll.leg(_global(_b["thigh_" + s]).origin, _rag.ankle(s, f) - _rag.slack(f), Basis(q["thigh_" + s] as Quaternion), THIGH, SHIN)
			var sh := JointLimits.clamped("ankle_" + s, Quaternion.IDENTITY, lg[1])
			if sh.angle_to(lg[1]) > 0.001: # vristen tar emot: knäet flyttas, inte foten
				var hip := _global(_b["thigh_" + s]).origin
				var y := (_rag.ankle(s, f) - _rag.slack(f) - sh * Vector3(0, SHIN, 0) - hip).normalized()
				var x := (sh * Vector3.RIGHT - y * y.dot(sh * Vector3.RIGHT)).normalized()
				lg = [Basis(x, y, x.cross(y)).get_rotation_quaternion(), sh]
			_set_global_rot(_b["thigh_" + s], lg[0])
			_set_global_rot(_b["shin_" + s], lg[1])
			_set_global_rot(_b["foot_" + s], (_foot[s] as Transform3D).basis.get_rotation_quaternion())
		var w := smoothstep(0.30, 0.0, _rag.time + (f - 1.0) / 120.0) # animationen glider över i fysiken
		if w > 0.0:
			for i in _rot.size():
				_rot[i] = _rot[i].slerp(_anim_rot[i], w)
			_hips = _hips.lerp(_anim_hips, w)
			_feet()
		_rag_rot = _rot.duplicate(); _rag_hips = _hips; _rag_xf = bx
		_rag_off = bx.origin - rider.prev_pos.lerp(rider.global_position, f)
		global_transform = bx
		return
	# res sig: blanda från sista ragdollposen till animationen
	var w := smoothstep(0.45, 1.0, lerpf(maxf(rider.prev_recover, rider.recover), rider.recover, Engine.get_physics_interpolation_fraction()))
	if w > 0.0:
		for i in _rot.size():
			_rot[i] = _rot[i].slerp(_rag_rot[i], w)
		_hips = _hips.lerp(_rag_hips, w)
		var gt := global_transform
		gt.origin += _rag_off.limit_length(2.5) * w
		gt.basis = Basis(gt.basis.get_rotation_quaternion().slerp(_rag_xf.basis.get_rotation_quaternion(), w))
		global_transform = gt
		_feet()
