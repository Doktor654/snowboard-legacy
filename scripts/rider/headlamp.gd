class_name Headlamp
extends BoneAttachment3D
## Pannlampan: en rem runt huvudet och en lampa i pannan. Remmen läggs utanpå det som sitter där, mössa, keps, goggles
## eller hår, så den mäts om när kläderna byts. Styrkors vänster (H) tänder och släcker.

const N := 56 ## punkter runt huvudet
const MID := Vector3(-0.015, 0.0, 0.0) ## huvudets mitt i vila, x är framåt
const BAND := 0.026
const THICK := 0.004
const HAIR := 0.014 ## så långt ut från huden remmen ligger i hår, längre ut sticker håret fram över den
const LAG := 0.030 ## ritas så mycket närmare kameran än den är, som plaggen (RiderVisual.LAYER)

const GLOW := """shader_type spatial; render_mode unshaded;
void vertex() { VERTEX += transpose(mat3(MODEL_MATRIX)) * normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz) * %f; }
void fragment() { ALBEDO = vec3(3.2, 2.7, 1.7); }"""

const HALO := """shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
varying float seen;
void vertex() { // skenet runt glaset, bara när lampan pekar mot kameran
	vec3 at = MODEL_MATRIX[3].xyz; vec3 to = normalize(CAMERA_POSITION_WORLD - at);
	seen = smoothstep(0.0, 0.8, dot(normalize(-MODEL_MATRIX[2].xyz), to));
	at += to * 0.09;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y, 1.0)).xyz;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.24, 0.17, r); float ring = pow(max(1.0 - r, 0.0), 2.2) * 0.55;
	ALBEDO = vec3(1.0, 0.86, 0.56) * (core * 1.6 + ring) * seen; ALPHA = 1.0;
}"""

var vis: RiderVisual
var mine := false ## den i banan lyssnar på knappen
var lamp: SpotLight3D
var _strap: MeshInstance3D
var _box: Node3D
var _aim := Vector3.ZERO
var _was := Vector3.INF
var _vel := Vector3.ZERO
var _seen := {} ## kläderna remmen är mätt på


func setup(v: RiderVisual) -> void:
	vis = v
	add_to_group("headlamp") # åkaren i banan och hen i menyn
	v.skel.add_child(self)
	bone_idx = v.skel.find_bone("head")
	process_mode = PROCESS_MODE_ALWAYS # filmen spelas upp medan spelet är pausat
	_strap = MeshInstance3D.new(); _strap.material_override = _cloth(Color("15161c")); add_child(_strap)
	_box = Node3D.new(); add_child(_box)
	var body := CapsuleMesh.new(); body.radius = 0.021; body.height = 0.066
	var ring := CylinderMesh.new(); ring.top_radius = 0.0185; ring.bottom_radius = 0.0205; ring.height = 0.016; ring.radial_segments = 24
	var lens := CylinderMesh.new(); lens.top_radius = 0.0145; lens.bottom_radius = 0.0145; lens.height = 0.003; lens.radial_segments = 24
	var glow := ShaderMaterial.new(); glow.shader = Shader.new()
	glow.shader.code = GLOW % LAG
	for a: Array in [[body, _cloth(Color("ff7a1c")), 0.0], [ring, _cloth(Color("15161c")), -0.019], [lens, glow, -0.0275]]:
		var m := MeshInstance3D.new(); m.mesh = a[0]; m.material_override = a[1]; m.position.z = a[2]
		if a[0] is CylinderMesh: m.rotation.x = -PI / 2
		else: m.rotation.z = PI / 2; m.scale.x = 0.95
		_box.add_child(m)
	var halo := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.26, 0.26); halo.mesh = q; halo.position.z = -0.03
	var hm := ShaderMaterial.new(); hm.shader = Shader.new(); hm.shader.code = HALO; halo.material_override = hm; halo.extra_cull_margin = 0.3
	_box.add_child(halo)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp = SpotLight3D.new()
	lamp.light_color = Color("ffe9bc"); lamp.light_energy = 1.7; lamp.light_specular = 0.6
	lamp.spot_range = 60.0; lamp.spot_attenuation = 0.35; lamp.spot_angle = 30.0; lamp.spot_angle_attenuation = 0.8
	if not Atmosphere.city and Atmosphere.HOURS[Atmosphere.hour].has("lamp"): # i kolmörkret är det mörkret som tar slut på ljuset, inte lampan
		lamp.light_energy = 1.35; lamp.spot_range = 95.0; lamp.spot_attenuation = 0.10; lamp.spot_angle = 34.0
	lamp.shadow_bias = 0.06; lamp.shadow_blur = 0.6; lamp.shadow_caster_mask = 2 # åkaren själv skymmer inte
	lamp.top_level = true
	add_child(lamp)
	fit()


func _unhandled_input(e: InputEvent) -> void:
	if mine and not e.is_echo() and e.is_action_pressed("headlamp") and not get_tree().paused: toggle()


## Ljuset följer huvudet, men dras mot dit åkaren är på väg så att backen framför syns. I en snurr sveper det med runt.
func _process(dt: float) -> void:
	if not visible: return
	var at := _box.global_position
	if _was != Vector3.INF and dt > 0.0:
		var v := (at - _was) / dt
		_vel = _vel.lerp(v, 1.0 - exp(-8.0 * dt)) if v.length() < 80.0 else Vector3.ZERO # ett hopp i sidled är ett klipp eller en omstart
	_was = at
	var look := -_box.global_basis.z.normalized(); var go := _vel.normalized() if _vel.length() > 2.0 else look
	var w := 0.8 * smoothstep(-0.2, 0.6, look.dot(go))
	var goal := look.lerp(go + Vector3.DOWN * 0.08, w).normalized()
	_aim = goal if _aim == Vector3.ZERO else _aim.lerp(goal, 1.0 - exp(-14.0 * dt)).normalized()
	if absf(_aim.y) > 0.99 or not _aim.is_normalized(): return
	lamp.global_transform = Transform3D(Basis.looking_at(_aim), at + _aim * 0.05)


func toggle() -> void:
	Game.data.lamp = not Game.data.lamp
	Game.save()
	get_tree().call_group("headlamp", "fit")


## Anropas när lampan slås av och på, när åkaren byter om och när grafiken ändras
func fit() -> void:
	visible = Game.data.lamp
	if not visible: return
	lamp.shadow_enabled = Atmosphere.night and Game.data.quality > 0
	if Game.data.look != _seen:
		_seen = Game.data.look.duplicate()
		_measure()


## Strålar in mot huvudet i vila. Lampan sitter i pannan, ovanför skärm och goggles, remmen lite lägre bak.
func _measure() -> void:
	var soft: Array[TriangleMesh] = []; var hard: Array[TriangleMesh] = []; var gog: Array[TriangleMesh] = []
	for n: String in vis.parts:
		var m: MeshInstance3D = vis.parts[n]
		if not m.visible or m.mesh.get_aabb().end.y < 1.62 or n.begins_with("hoodie") or n.begins_with("jacket") or n.begins_with("beard") or n.begins_with("lash") or n.begins_with("brow") or n == "eyes": continue
		var t := (m.bake_mesh_from_current_blend_shape_mix() if m.get_blend_shape_count() else m.mesh).generate_triangle_mesh()
		if t == null: continue
		(soft if n.begins_with("hair") else (gog if n.begins_with("gog") else hard)).append(t)
	var into := vis.skel.get_bone_global_rest(bone_idx).affine_inverse()
	var tilt := Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, deg_to_rad(-9.0)) # -z pekar framåt och lite ner
	if Looks.item("goggles", Game.data.look).mesh == "up": # goggles i pannan: lampan sitter på deras band vid tinningen
		_strap.mesh = null
		var a := -1.45; var lo := INF; var hi := 0.0; var out := 0.0
		for k in 40:
			var y := 1.62 + k * 0.004; var d := _far(gog, a, y)
			if d > 0.0: lo = minf(lo, y); hi = maxf(hi, y); out = maxf(out, d)
		if hi == 0.0: lo = 1.70; hi = 1.70; out = 0.10
		_box.transform = into * Transform3D(tilt, MID + Vector3(cos(a) * out, (lo + hi) * 0.5, sin(a) * out - 0.012))
		return
	var up := 1.70; var least := INF
	for k in 10: # höjden där pannan är slätast: inte på en skärm, och inte på glaset
		var y := 1.695 + k * 0.008
		var a := _far(hard, 0.0, y - 0.018); var b := _far(hard, 0.0, y + 0.018)
		var bad := absf(a - b) + k * 0.0015
		if b <= 0.0: continue
		for q: float in [-0.022, 0.0, 0.022]: if _far(gog, 0.0, y + q) > 0.0: bad += 0.05
		if bad < least: least = bad; up = y
	var pts := PackedVector2Array(); var low := minf(up - 0.035, 1.695)
	for i in N:
		var w := TAU * i / N; var y := lerpf(low, up, 0.5 + 0.5 * cos(w))
		var skin := maxf(_far(hard, w, y + BAND * 0.4), _far(hard, w, y - BAND * 0.4))
		var d := maxf(maxf(skin, _far(gog, w, y)), minf(_far(soft, w, y), skin + HAIR))
		if d < 0.02: d = 0.05
		pts.append(Vector2(cos(w), sin(w)) * (d + 0.002))
	var hull := Geometry2D.convex_hull(pts) # en spänd rem går rakt över gropar
	var ring := PackedVector3Array()
	for i in N:
		var w := TAU * i / N; var far := Vector2(cos(w), sin(w))
		var best := pts[i].length()
		for j in hull.size() - 1:
			var h: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, far, hull[j], hull[j + 1])
			if h != null: best = maxf(best, (h as Vector2).length())
		ring.append(MID + Vector3(far.x * best, lerpf(low, up, 0.5 + 0.5 * cos(w)), far.y * best))
	_strap.mesh = _band(ring); _strap.transform = into
	_box.transform = into * Transform3D(tilt, ring[0] + Vector3(0.013, 0, 0))


## Hur långt från mitten ytan är åt ett håll på en höjd, 0 om det inte finns något
static func _far(on: Array[TriangleMesh], w: float, y: float) -> float:
	var out := Vector3(cos(w), 0, sin(w)); var o := MID + Vector3.UP * y; var best := 0.0
	for t in on:
		var h := t.intersect_ray(o + out * 0.4, -out)
		if not h.is_empty(): best = maxf(best, (Vector3(h.position) - o).dot(out))
	return best


static func _band(r: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, m: Vector3) -> void:
		for v: Array in [[a, n], [b, m], [c, m], [a, n], [c, m], [d, n]]:
			st.set_color(Color(1, 0, 0.5, 0)); st.set_normal(v[1]); st.add_vertex(v[0])
	var up := Vector3.UP * BAND * 0.5
	for i in r.size():
		var j := (i + 1) % r.size()
		var n := (r[i] - MID) * Vector3(1, 0, 1); var m := (r[j] - MID) * Vector3(1, 0, 1); n = n.normalized(); m = m.normalized()
		var a := r[i] + n * THICK; var b := r[j] + m * THICK
		side.call(a - up, b - up, b + up, a + up, n, m)
		side.call(a + up, b + up, r[j] + up, r[i] + up, Vector3.UP, Vector3.UP)
		side.call(r[i] - up, r[j] - up, b - up, a - up, Vector3.DOWN, Vector3.DOWN)
	return st.commit()


static func _cloth(c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/cloth.gdshader")
	m.set_shader_parameter("tint", c); m.set_shader_parameter("rough", 0.7); m.set_shader_parameter("lager", LAG)
	return m
