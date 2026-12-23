class_name MenuRider
extends RiderVisual
## Åkaren i huvudmenyn: står bredvid sin uppställda bräda med handen på toppen. Kläderna är alltid Game.data.look.
## Bara skelettets ben används, inget här beror på hur plaggen ser ut. Åkaren tittar längs +x, vänster är -z.

const HOLD := "L" ## handen på brädan
const TIP := 0.785 ## halva brädan
const FOOT_DOWN := 0.035 ## bindningens tjocklek: stövlarna står direkt på snön här

var ground := func(_p: Vector3) -> float: return 0.0 ## markens höjd under en punkt i världen
var turn := 0.0 ## garderoben vrider åkaren
var flip := 0.0 ## brädan snurrar ett varv när den byts
var bump := 0.0 ## litet studs när något byts, 1 -> 0
var glance := 0.0 ## huvudet: 0 = mot kameran, 1 = mot brädan
var _deck: Node3D
var _bump_v := 0.0
var _glance_t := 3.0
var _glance_to := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	force_pose = "idle"
	super()
	_deck = Node3D.new()
	add_child(_deck)
	for n: String in ["Board", "Bindings"]: # samma mesh och material, men fri från skelettet
		var src: MeshInstance3D = parts[n]
		var m := MeshInstance3D.new()
		m.mesh = src.mesh
		for i in src.mesh.get_surface_count():
			m.set_surface_override_material(i, src.get_surface_override_material(i))
		_deck.add_child(m)
		src.layers = 0
	force_wind = 0.10


func hop() -> void:
	_bump_v = -1.5


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_bump_v += (-190.0 * bump - 15.0 * _bump_v) * dt
	bump += _bump_v * dt
	flip = lerpf(flip, 0.0, 1.0 - exp(-7.0 * dt))
	_glance_t -= dt
	if _glance_t < 0.0:
		_glance_to = 0.0 if _glance_to > 0.0 else 1.0
		_glance_t = 1.8 if _glance_to > 0.0 else randf_range(4.0, 8.0)
	glance = lerpf(glance, _glance_to, 1.0 - exp(-3.5 * dt))
	super(dt)


## Körs efter att grundposen lagts ut och innan fötter och hand låses
func _blend(sum: float, dt: float) -> void:
	super(sum, dt)
	for i in _rot.size():
		_rot[i] = skel.get_bone_rest(i).basis.get_rotation_quaternion()
	var breath := sin(_t * 1.55)
	var sway := sin(_t * 0.53) * 0.6 + sin(_t * 0.31 + 1.0) * 0.4
	# tyngden på högerbenet, höften ut åt samma håll, axlarna tillbaka åt andra
	_hips = Vector3(-0.01, 0.902 + breath * 0.0025 + bump * 0.6, 0.045 + sway * 0.012)
	_add("hips", Vector3.BACK, 0.055 + sway * 0.012)
	_add("hips", Vector3.UP, -0.10)
	_add("spine", Vector3.BACK, -0.075 - sway * 0.012)
	_add("spine", Vector3.RIGHT, -0.03)
	_add("chest", Vector3.BACK, -0.045)
	_add("chest", Vector3.UP, 0.16)
	_add("chest", Vector3.RIGHT, breath * 0.016 - bump * 0.8)
	_add("neck", Vector3.RIGHT, 0.05 - breath * 0.008)
	_add("head", Vector3.UP, lerpf(-0.10, 0.34, glance) + sway * 0.05)
	_add("head", Vector3.RIGHT, lerpf(0.02, 0.10, glance) - breath * 0.006 + bump * 0.9)
	_add("head", Vector3.BACK, 0.07)
	for s in SIDES: # axlarna lyfts i andetaget
		_add("shoulder_" + s, Vector3.BACK, (breath * 0.010 + 0.02) * (1.0 if s == "R" else -1.0))
	_free_arm(breath, sway)
	_stand()
	_board(sway)


## Den fria armen hänger avslappnat med böjd armbåge
func _free_arm(breath: float, sway: float) -> void:
	_point("uarm_R", Vector3(-0.10 + sway * 0.015, -1.0, 0.24 + breath * 0.008), Vector3(-1.0, -0.1, 0.35))
	_point("farm_R", Vector3(0.30 + sway * 0.02 + bump * 0.6, -1.0, 0.05), Vector3(-1.0, -0.2, 0.3))
	_point("hand_R", Vector3(0.18, -1.0, 0.0), Vector3(-0.15, 0.0, -1.0))


## Riktar ett ben: dir längs benet, z dit benets z ska peka
func _point(bone: String, dir: Vector3, z: Vector3) -> void:
	var y := dir.normalized()
	var x := y.cross(z).normalized()
	_set_global_rot(_b[bone], Basis(x, y, x.cross(y)).get_rotation_quaternion())


func _stand() -> void:
	for s in SIDES:
		var sg := -1.0 if s == "L" else 1.0
		var out := 0.30 if s == "L" else 0.16
		var p := Vector3(0.10 if s == "L" else -0.05, 0.0, sg * (0.205 if s == "L" else 0.135))
		p.y = ground.call(global_transform * p) - global_position.y
		var rest: Transform3D = _foot_rest[s]
		var toe := sg * -out - atan2(rest.basis.y.z, rest.basis.y.x) * -1.0
		_foot[s] = Transform3D(Basis(Vector3.UP, toe) * rest.basis, Vector3(p.x, p.y + rest.origin.y - FOOT_DOWN, p.z))


## Brädan står på bakänden. Handen följer med när den vickar.
func _board(sway: float) -> void:
	var foot := Vector3(0.20, 0.0, -0.64)
	foot.y = ground.call(global_transform * foot) - global_position.y - 0.03
	foot.y = clampf(foot.y, -0.12, 0.0) # i en brant backe sticks den ner i snön i stället för att stå högre än åkaren
	var lean := 0.045 + sway * 0.012
	var up := Vector3(-0.045, cos(lean), sin(lean)).normalized() # toppen lutar lite in mot åkaren
	var face := Vector3(1.0, 0.0, 0.22).rotated(Vector3.UP, flip * TAU)
	face = (face - up * face.dot(up)).normalized()
	var b := Basis(face.cross(-up), face, -up)
	_deck.transform = Transform3D(b, foot + up * TIP)
	_grab_hand = HOLD; _grab_w = 1.0
	_grab_pt = foot + up * (TIP * 2.0 + 0.01) + Vector3(-0.01, 0.0, 0.03)
	_point("uarm_L", Vector3(-0.55, -0.55, -0.8), Vector3(-1.0, -0.5, -0.2)) # armbågen bakom brädan
	_point("farm_L", Vector3(0.55, 0.7, -0.5), Vector3(-1.0, 0.2, -0.4))
	_point("hand_L", Vector3(1.0, -0.12, -0.55), Vector3(-0.1, -1.0, 0.0))
	for f: String in ["fing_L", "fing2_L", "thumb_L"]:
		_rot[_b[f]] = _lib["grab_nose"][0][_b[f]]
