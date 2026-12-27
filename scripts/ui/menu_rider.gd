class_name MenuRider
extends RiderVisual
## Åkaren i huvudmenyn: står bredvid sin uppställda bräda med handen på toppen. Kläderna är alltid Game.data.look.
## Bara skelettets ben används, inget här beror på hur plaggen ser ut. Åkaren tittar längs +x, vänster är -z.

const HOLD := "L" ## handen på brädan
const TIP := 0.785 ## halva brädan
const FOOT_DOWN := 0.035 ## bindningens tjocklek: stövlarna står direkt på snön här
const HEEL := 0.08 ## från vristen bakåt och framåt till sulans ändar
const TOE := 0.20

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


## Dörren och de andra sakerna har egen form, så brädan i handen får samma mesh som den på åkaren
func apply_look(look: Dictionary) -> void:
	super(look)
	if _deck == null: return
	for i in 2:
		var src: MeshInstance3D = parts[["Board", "Bindings"][i]]; var m: MeshInstance3D = _deck.get_child(i)
		if m.mesh == src.mesh: continue
		m.mesh = src.mesh
		for k in src.mesh.get_surface_count(): m.set_surface_override_material(k, src.get_surface_override_material(k))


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
	# Avslappnat: tyngden på högerbenet med höften utskjuten, axlarna lutar åt andra hållet, vänsterknät är mjukt.
	# Var åttonde sekund ungefär flyttas tyngden lite. roll > 0 = överkroppen åt höger, yaw > 0 = vrids åt vänster, lean > 0 = bakåt.
	_hips = Vector3(0.015, 0.893 + breath * 0.0025 + bump * 0.6, 0.072 + sway * 0.020)
	_swing("hips", -0.13 - sway * 0.030, -0.14, 0.04)
	_swing("spine", 0.12 + sway * 0.022, 0.06, 0.07)
	_swing("chest", 0.11 + sway * 0.030 + bump * 0.3, 0.20 + sway * 0.02, -0.17 + breath * 0.014 - bump * 0.8)
	_swing("neck", -0.05, 0.0, -0.07 - breath * 0.006)
	_swing("head", -0.13 - sway * 0.035 - glance * 0.05, lerpf(-0.22, 0.34, glance) + sway * 0.06, 0.17 + breath * 0.008 + bump * 0.9 - glance * 0.05)
	for s in SIDES: # axlarna lyfts i andetaget
		_add("shoulder_" + s, Vector3.BACK, (breath * 0.010 + 0.02) * (1.0 if s == "R" else -1.0))
	_free_arm(breath, sway)
	_stand()
	_board(sway)


## Vrider ett ben (och allt ovanför) i åkarens egna riktningar, oberoende av hur benet är byggt
func _swing(bone: String, roll: float, yaw: float, lean: float) -> void:
	var i: int = _b[bone]
	_set_global_rot(i, Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, roll) * Quaternion(Vector3.BACK, lean) * _global(i).basis.get_rotation_quaternion())


## Den fria armen hänger avslappnat med böjd armbåge
func _free_arm(breath: float, sway: float) -> void:
	_point("uarm_R", Vector3(-0.20 + sway * 0.03, -1.0, 0.36 + breath * 0.010), Vector3(-1.0, 0.0, 0.45))
	_elbow("R", 0.62 + sway * 0.06 + bump * 0.6)
	_point("hand_R", Vector3(0.16, -1.0, -0.16), Vector3(-0.15, 0.0, -1.0))


## Riktar ett ben: dir längs benet, z dit benets z ska peka
func _point(bone: String, dir: Vector3, z: Vector3) -> void:
	var y := dir.normalized()
	var x := y.cross(z).normalized()
	_set_global_rot(_b[bone], Basis(x, y, x.cross(y)).get_rotation_quaternion())


## Underarmen böjs rakt i armbågens gångjärn
func _elbow(s: String, a: float) -> void:
	_set_global_rot(_b["farm_" + s], _global(_b["uarm_" + s]).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, -a))


func _stand() -> void:
	for s in SIDES:
		var sg := -1.0 if s == "L" else 1.0
		var out := 0.48 if s == "L" else 0.14
		var p := Vector3(0.17 if s == "L" else -0.03, 0.0, sg * (0.215 if s == "L" else 0.105))
		var rest: Transform3D = _foot_rest[s]
		var toe := sg * -out - atan2(rest.basis.y.z, rest.basis.y.x) * -1.0
		# sulan ligger längs snön från häl till tå, annars sjunker tårna ned där det lutar
		var fwd := (Basis(Vector3.UP, toe) * rest.basis.y).slide(Vector3.UP).normalized()
		var heel: float = ground.call(global_transform * (p - fwd * HEEL)); var tip: float = ground.call(global_transform * (p + fwd * TOE))
		p.y = lerpf(heel, tip, HEEL / (HEEL + TOE)) - global_position.y
		var lie := Basis(fwd.cross(Vector3.UP), atan2(tip - heel, HEEL + TOE))
		_foot[s] = Transform3D(lie * Basis(Vector3.UP, toe) * rest.basis, p + lie * Vector3.UP * (rest.origin.y - FOOT_DOWN))


## Brädan står på bakänden. Handen följer med när den vickar.
func _board(sway: float) -> void:
	var foot := Vector3(0.20, 0.0, -0.64)
	foot.y = ground.call(global_transform * foot) - global_position.y - 0.03
	foot.y = clampf(foot.y, -0.12, 0.0) # i en brant backe sticks den ner i snön i stället för att stå högre än åkaren
	var lean := 0.07 + sway * 0.012
	var up := Vector3(-0.045, cos(lean), sin(lean)).normalized() # toppen lutar lite in mot åkaren
	var face := Vector3(1.0, 0.0, 0.22).rotated(Vector3.UP, flip * TAU)
	face = (face - up * face.dot(up)).normalized()
	var b := Basis(face.cross(-up), face, -up)
	_deck.transform = Transform3D(b, foot + up * TIP)
	_grab_hand = HOLD; _grab_w = 1.0
	_grab_pt = foot + up * (TIP * 2.0 + 0.01) + Vector3(-0.01, 0.0, 0.03)
	_point("uarm_L", Vector3(-0.45, -0.45, -0.8), Vector3(-0.6, -1.0, 0.1)) # armbågen bakom brädan
	_elbow("L", 1.7)
	_point("hand_L", Vector3(1.0, -0.12, -0.55), Vector3(-0.1, -1.0, 0.0))
	for f: String in ["fing_L", "fing2_L", "thumb_L"]:
		_rot[_b[f]] = _lib["grab_nose"][0][_b[f]]
