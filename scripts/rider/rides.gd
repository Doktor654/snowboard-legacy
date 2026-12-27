class_name Rides
extends RefCounted
## Saker man åker på i stället för bräda: bricka, dörr, strykbräda och vägskylt. De ligger sist i Looks "board" och har nyckeln "ride".
## Bara bilden byts: meshen i brädans och bindningarnas plats, ytornas värden och hur mycket den böjs. Fysiken märker inget.
## Formerna byggs av tools/blender/rides.py, bilderna av tools/prints_rides.py.

const MODEL := "res://assets/models/rides.glb"
const FIT := "res://assets/textures/ride_fit.png" ## Det som håller fötterna: tejp, spännband, klämmor
## bend = del av brädans böj i en press: stela saker ger efter mindre. Ytor: [färg, råhet, metall]
const KINDS := {
	"tray": {"bend": 0.78, "top": ["ffffff", 0.34, 0.0], "base": ["ffffff", 0.42, 0.0], "edge": ["cfa56c", 0.55, 0.0], "fit": ["ffffff", 0.45, 0.1]},
	"door": {"bend": 0.55, "top": ["ffffff", 0.42, 0.0], "base": ["ffffff", 0.5, 0.0], "edge": ["d3a544", 0.30, 0.75], "fit": ["ffffff", 0.45, 0.1]},
	"iron": {"bend": 0.62, "top": ["ffffff", 0.95, 0.0], "base": ["ffffff", 0.6, 0.0], "edge": ["b4babf", 0.28, 0.8], "fit": ["ffffff", 0.6, 0.1]},
	"sign": {"bend": 0.70, "top": ["ffffff", 0.32, 0.0], "base": ["ffffff", 0.42, 0.35], "edge": ["a9afb4", 0.36, 0.7], "fit": ["ffffff", 0.38, 0.45]}}
## Brädans egna värden, samma som i RiderVisual._setup_materials
const PLAIN := {"top": ["ffffff", 0.35, 0.0], "base": ["ffffff", 0.3, 0.0], "edge": ["8d9096", 0.3, 0.8], "fit": ["1c1c1f", 0.45, 0.1]}
const MATS := {"top": "board_top", "base": "board_base", "edge": "board_edge", "fit": "binding"}

## Eget grindljud per material (assets/audio/grind_<namn>.wav, gjorda av tools/make_ride_audio.py). Avslaget tills någon lyssnat: sätt till true för att höra dem.
static var MATERIAL_SOUND := false

var kind := ""
var bend := 1.0
var turned := false
var _v: WeakRef
var _plain: Array[Mesh] = [] ## Brädans och bindningarnas egna former
var _pts := PackedVector3Array() ## Ovansidans punkter
var _hands := {} ## greppunkt på brädan -> samma grepp här


static func files(look: Dictionary) -> Array[String]:
	var none: Array[String] = []
	var both: Array[String] = [MODEL, FIT]
	return both if Looks.item("board", look).has("ride") else none


## Klär om brädan till det som är valt, eller tillbaka till en vanlig bräda
static func dress(v: RiderVisual, look: Dictionary) -> void:
	var k: String = Looks.item("board", look).get("ride", "")
	if k == (v.ride.kind if v.ride else ""): return
	var plain: Array[Mesh] = v.ride._plain if v.ride else ([v.parts["Board"].mesh, v.parts["Bindings"].mesh] as Array[Mesh])
	var meshes := plain
	v.ride = null
	if k != "":
		var root: Node = (load(MODEL) as PackedScene).instantiate()
		meshes = [(root.get_node(k) as MeshInstance3D).mesh, (root.get_node(k + "_fit") as MeshInstance3D).mesh]
		root.free()
		v.ride = Rides.new()
		v.ride._start(v, k, plain, meshes[0])
	for i in 2:
		var m: MeshInstance3D = v.parts[["Board", "Bindings"][i]]
		m.mesh = meshes[i]
		for s in m.mesh.get_surface_count(): m.set_surface_override_material(s, v.mats[m.mesh.surface_get_material(s).resource_name])
	var spec: Dictionary = KINDS.get(k, PLAIN)
	for n: String in MATS:
		var mat: ShaderMaterial = v.mats[MATS[n]]
		mat.set_shader_parameter("tint", Color(spec[n][0])); mat.set_shader_parameter("rough", spec[n][1]); mat.set_shader_parameter("metal", spec[n][2])
		mat.set_shader_parameter("turned", false)
	var fit: ShaderMaterial = v.mats.binding
	fit.set_shader_parameter("tex", load(FIT) if k != "" else null); fit.set_shader_parameter("use_tex", k != "")
	if v.ride: v.ride.follow()


func _start(v: RiderVisual, k: String, plain: Array[Mesh], body: Mesh) -> void:
	kind = k; bend = KINDS[k].bend; _v = weakref(v); _plain = plain
	for s in body.get_surface_count():
		if body.surface_get_material(s).resource_name == "board_top": _pts = body.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]


## Nosen ska alltid vara framåt: för goofy vänds saken ett halvt varv. Fästena för fötterna sitter kvar.
func follow() -> void:
	var v: RiderVisual = _v.get_ref()
	var t := v.rider != null and v.is_goofy()
	if t == turned: return
	turned = t; _hands.clear()
	for n: String in ["board_top", "board_base", "board_edge"]: v.mats[n].set_shader_parameter("turned", t)


## Halva bredden på en vanlig bräda, samma som i tools/blender/board.py
static func _board_half(z: float) -> float:
	var a := minf(absf(z) / 0.785, 1.0)
	return 0.148 * (1.0 - 0.13 * (1.0 - pow(minf(1.0, a / 0.72), 2.0))) if a < 0.72 else 0.148 * sqrt(maxf(0.0, 1.0 - pow((a - 0.72) / 0.28, 2.3)))


static func _board_top(z: float) -> float:
	var a := absf(z) / 0.785
	return 0.012 + 0.006 * (1.0 - pow(minf(1.0, a / 0.7), 2.0)) + (0.085 * pow((a - 0.74) / 0.26, 2.0) if a > 0.74 else 0.0)


## Flyttar ett grepp från brädans kant till kanten här, lika långt ut och lika högt över ytan
func hand(p: Vector3) -> Vector3:
	if not _hands.has(p):
		var side := signf(p.x); var half := 0.0; var top := 0.0; var s := -1.0 if turned else 1.0
		for q in _pts:
			if absf(q.z * s - p.z) < 0.035: half = maxf(half, absf(q.x))
		var x := side * (half + absf(p.x) - _board_half(p.z)) if side != 0.0 else 0.0
		for q in _pts:
			if absf(q.z * s - p.z) < 0.035 and absf(q.x * s - clampf(x, -half, half)) < 0.03: top = maxf(top, q.y)
		_hands[p] = Vector3(x, p.y + clampf(top - _board_top(p.z), -0.03, 0.03), p.z)
	return _hands[p]


## Byter ljudet på räcken och boxar mot sakens eget, och tillbaka för en vanlig bräda
static func sound(loops: Dictionary) -> void:
	var k: String = Looks.item("board", Game.data.look).get("ride", "") if MATERIAL_SOUND else ""
	for n: String in ["grind_rail", "grind_box"]:
		var p: AudioStreamPlayer = loops[n]
		if p.get_meta("ride", "") == k: continue
		p.set_meta("ride", k)
		var w: AudioStreamWAV = load("res://assets/audio/%s.wav" % (n if k == "" else "grind_" + k))
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = int(w.get_length() * w.mix_rate)
		p.stream = w; p.play()
