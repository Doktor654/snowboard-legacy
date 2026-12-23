class_name RivalVisual
extends RiderVisual
## Samma kropp, kläder och ragdoll som spelaren. Posen räknas mer sällan ju längre bort hen är,
## däremellan glider kroppen med åkaren. Ur bild räknas ingenting.

const SMALL := ["lash", "lash_f", "brow", "brow_f", "eyes"]

var look := {}
var goofy := false
var stride := 1 ## Posen räknas var så här många bilder
var turn := 0 ## Så att alla inte räknar på samma bild
var show_me := true
var far := false ## För långt bort för ragdoll och smådetaljer
var _acc := 0.0
var _n := 0
var _off := Vector3.ZERO


func _ready() -> void:
	super()
	apply_look(Looks.DEFAULT.merged(look, true))
	for n: String in parts.keys(): # looken byts aldrig, så resten av garderoben slängs
		var m: MeshInstance3D = parts[n]
		if m.visible: continue
		_lift = _lift.filter(func(a: Array) -> bool: return a[0] != m)
		parts.erase(n); m.free()


func is_goofy() -> bool:
	return goofy


func _at() -> Vector3:
	return rider.prev_pos.lerp(rider.global_position, Engine.get_physics_interpolation_fraction())


func _process(dt: float) -> void:
	_acc = minf(_acc + dt, 0.1)
	if not show_me:
		visible = false
		return
	var back := not visible
	visible = true
	_n += 1
	if back or _rag.active or (_n + turn) % stride == 0: refresh()
	else: global_position = _at() + _off


func refresh() -> void:
	super._process(_acc)
	_acc = 0.0
	_off = global_position - _at()


func set_far(on: bool) -> void:
	if on == far: return
	far = on
	for n: String in SMALL:
		if parts.has(n): parts[n].visible = not on


## Långt bort syns inte hur man faller: då räcker det att glida ut
func _start_ragdoll() -> void:
	if far:
		_rag_off = Vector3.ZERO; _rag_xf = global_transform; _rag_rot = _rot.duplicate(); _rag_hips = _hips
		rider.hit_wall = Plane()
		return
	refresh()
	super()
