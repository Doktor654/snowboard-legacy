class_name Spliff
extends BoneAttachment3D
## En spliff mellan läpparna. Då och då ett bloss: glöden lyser upp, hen håller andan lite och blåser ut ett moln som
## hänger kvar i luften när hen drar vidare. Däremellan ryker det inte alls.

const LONG := 0.112
const SIDE := 0.0135 ## i sidled från mitten, en bit in från mungipan
const MOUTH := 1.5822 ## springan mellan läpparna i modellens vila, samma på alla ansikten

const N := 360 ## bollar som mest
const GAP := 0.12 ## meter mellan bollarna i fart
const RATE := 48.0 ## bollar per sekund stillastående
const IN := 0.032 ## så långt in mellan läpparna
const DRAG := 0.9 ## bloss, sekunder
const HOLD := 0.35
const NONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

static var _at := {} ## ansikte -> munnens läge i huvudets rum
var _ember: StandardMaterial3D
var _mm: MultiMesh
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _born := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _next := 0
var _count := 0
var _owed := 0.0
var _was := Vector3.INF
var _blow := 1.15 ## hur lång utandningen blir, olika varje gång
var _deep := 1.0 ## och hur stort molnet blir
var _wait := 0.8 ## tid kvar till nästa bloss
var _beat := -1.0 ## tid in i bloss och utandning, eller -1
var _lips: Node3D
var _vel := Vector3.ZERO
var _go := 0.0 ## 0 = står still, 1 = full fart
var _t := 0.0


## vis har skelettet och ansiktet, face_i är vilket ansikte som är valt
func setup(vis: RiderVisual, face_i: int) -> void:
	if get_child_count() == 0: _build()
	var b := vis.skel.find_bone("head")
	bone_idx = b
	find(vis, face_i)
	var rest := vis.skel.get_bone_global_rest(b).basis.inverse()
	var out := (rest * Vector3(1.0, -0.07, 0.40)).normalized() # framåt, lite ut åt sidan och lite hängande
	var stick: Node3D = get_child(0)
	var up := (rest * Vector3.UP - out * (rest * Vector3.UP).dot(out)).normalized()
	stick.transform = Transform3D(Basis(up.cross(out).normalized() * -1.0, out, up).orthonormalized(), _at[face_i] - out * IN)
	var ahead := (rest * Vector3(1.0, -0.12, 0.0)).normalized(); var side := up.cross(ahead).normalized()
	_lips.transform = Transform3D(Basis(side, ahead, side.cross(ahead)), _at[face_i] + rest * Vector3(0.006, 0, -SIDE))


## Munnens läge i huvudets rum, räknas ut en gång per ansikte
static func find(vis: RiderVisual, face_i: int) -> Vector3:
	if not _at.has(face_i): _at[face_i] = vis.skel.get_bone_global_rest(vis.skel.find_bone("head")).affine_inverse() * _mouth(vis.parts.face, face_i)
	return _at[face_i]


## Mitt i springan mellan läpparna, vid läpparnas yta
static func _mouth(m: MeshInstance3D, face_i: int) -> Vector3:
	var best := Vector3(0.10, MOUTH, SIDE); var top := -INF
	var mesh: ArrayMesh = m.mesh
	for s in mesh.get_surface_count():
		var v: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		var form := PackedVector3Array()
		for i in mesh.get_blend_shape_count():
			if String(mesh.get_blend_shape_name(i)) == "f%d" % face_i: form = mesh.surface_get_blend_shape_arrays(s)[i][Mesh.ARRAY_VERTEX]
		var add := mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
		for i in v.size():
			var p := v[i]
			if form.size() == v.size(): p = p + form[i] if add else form[i]
			if absf(p.y - MOUTH) < 0.0015 and absf(p.z - SIDE) < 0.004 and p.x > top: top = p.x; best.x = p.x
	return best


func _build() -> void:
	var stick := Node3D.new(); add_child(stick)
	_part(stick, 0.0036, 0.0044, 0.044, 0.022, _mat("d8b98a")) # filtret
	_part(stick, 0.0044, 0.0078, LONG - 0.044, 0.044 + (LONG - 0.044) * 0.5, _mat("f1ead6"))
	_part(stick, 0.0079, 0.0070, 0.007, LONG - 0.003, _mat("4a4548")) # aska
	_ember = _mat("ff6a1a"); _ember.emission_enabled = true; _ember.emission = Color("ff5a10"); _ember.emission_energy_multiplier = 3.0
	_part(stick, 0.0071, 0.0045, 0.006, LONG + 0.003, _ember)
	_lips = Node3D.new(); add_child(_lips)
	_mm = MultiMesh.new(); _mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.use_custom_data = true
	var q := QuadMesh.new(); q.size = Vector2.ONE * 2.0
	_mm.mesh = q; _mm.instance_count = N
	for i in N: _mm.set_instance_custom_data(i, Color(randf(), 0, 0, 0)); _mm.set_instance_transform(i, NONE)
	_p.resize(N); _v.resize(N); _born.resize(N); _life.resize(N); _size.resize(N); _born.fill(-99.0)
	for i in 2: # först bläcket, sedan fyllningen ovanpå
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/smoke.gdshader"); m.set_shader_parameter("ink_pass", i == 0); m.render_priority = 3 + i
		var o := MultiMeshInstance3D.new(); o.multimesh = _mm; o.material_override = m; o.top_level = true
		o.custom_aabb = AABB(Vector3(-2000, -2000, -2000), Vector3(4000, 4000, 4000))
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(o)


static func _mat(col: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(col); m.roughness = 0.95
	return m


static func _part(to: Node3D, r0: float, r1: float, long: float, at: float, m: Material) -> void:
	var c := CylinderMesh.new(); c.bottom_radius = r0; c.top_radius = r1; c.height = long; c.radial_segments = 14; c.rings = 1; c.material = m
	var i := MeshInstance3D.new(); i.mesh = c; i.position.y = at; to.add_child(i)


func _process(dt: float) -> void:
	if not is_visible_in_tree() or dt <= 0.0: return
	_t += dt
	var lips := _lips.global_position
	if _was == Vector3.INF or lips.distance_to(_was) > maxf(3.0, 90.0 * dt): # flyttad till ett nytt ställe
		_was = lips; _vel = Vector3.ZERO; _go = 0.0; _born.fill(-99.0)
	_vel = _vel.lerp((lips - _was) / dt, 1.0 - exp(-14.0 * dt))
	_go = lerpf(_go, clampf(_vel.length() / 11.0, 0.0, 1.0), 1.0 - exp(-5.0 * dt))
	if _beat < 0.0:
		_wait -= dt
		if _wait <= 0.0: _beat = 0.0; _deep = randf_range(0.75, 1.1); _blow = 1.2 * _deep; _owed = 0.0
	else:
		_beat += dt
		if _beat > DRAG + HOLD + _blow: _beat = -1.0; _wait = randf_range(2.4, 5.2)
	var suck := sin(clampf(_beat / DRAG, 0.0, 1.0) * PI) if _beat >= 0.0 else 0.0
	_ember.emission_energy_multiplier = 1.4 + 5.2 * suck + 0.2 * sin(_t * 9.0)
	var f := (_beat - DRAG - HOLD) / _blow if _beat >= 0.0 else -1.0
	if f > 0.0: # börjar tvärt och tunnar ut
		var puff := smoothstep(0.0, 0.14, f) * pow(1.0 - minf(f, 1.0), 0.7)
		_emit(lips, dt, lerpf(0.075, 0.155, _go) * _deep * (0.18 + 0.82 * puff), _lips.global_basis.y.normalized() * lerpf(1.5, 2.6, _go) * (0.35 + 0.65 * puff), lerpf(1.7, 1.15, _go) * (0.7 + 0.3 * puff))
	_was = lips
	for i in N:
		var a := (_t - _born[i]) / maxf(_life[i], 0.01)
		if a >= 1.0:
			_mm.set_instance_transform(i, NONE)
			continue
		var v := _v[i]; var slow := exp(-3.2 * dt); v.x *= slow; v.z *= slow; v.y = lerpf(v.y, 0.40, 1.0 - slow); _v[i] = v
		var q := _p[i] + v * dt; _p[i] = q
		var w := _born[i] * 11.0 # slingrar sig mer ju äldre den är
		var curl := Vector3(sin(w + _t * 1.3), 0.5 * sin(w * 0.7 + 1.0), cos(w * 0.8 + _t)) * (0.03 + 1.6 * _size[i] * _go) * a * a
		var r := _size[i] * minf(0.34 + 2.4 * a, 1.0) * (1.0 - smoothstep(0.45, 1.0, a))
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(r, 0.0001)), q + curl))


## Bollar i jämn takt, eller tätare när det går fort, så att de alltid går i varandra
func _emit(p: Vector3, dt: float, size: float, push: Vector3, life: float) -> void:
	var add := maxf(RATE * dt, p.distance_to(_was) / GAP); var had := _owed
	_owed += add
	while _owed >= 1.0:
		_owed -= 1.0; had -= 1.0
		var f := clampf(-had / add, 0.0, 1.0)
		var i := _next; _next = (_next + 1) % N; _count += 1
		_p[i] = _was.lerp(p, f); _born[i] = _t - dt * (1.0 - f)
		_v[i] = _vel * 0.42 + push; _life[i] = life
		_size[i] = size * (0.72 + 0.40 * fposmod(_count * 0.618, 1.0) + 0.30 * sin(_count * 0.33) * _go)
