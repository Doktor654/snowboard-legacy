class_name GreyRider
extends Node3D
## Grå klossar innan modellen finns.

var rider: RiderBody


func _ready() -> void:
	_b(Vector3(0.28, 0.04, 1.55), Vector3(0, 0.03, 0), Color("b8442a"))
	_b(Vector3(0.1, 0.05, 0.2), Vector3(0, 0.05, -0.65), Color.YELLOW)
	_b(Vector3(0.4, 0.75, 0.4), Vector3(0, 0.5, 0), Color("333333"))
	_b(Vector3(0.45, 0.6, 0.45), Vector3(0, 1.15, 0), Color("5b6236"))
	_b(Vector3(0.25, 0.25, 0.25), Vector3(0, 1.6, 0), Color("d9a27e"))


func _b(s: Vector3, p: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	m.mesh = b
	m.position = p
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	m.material_override = mat
	add_child(m)


func _process(_dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var q := rider.prev_q.slerp(rider.cur_q, f)
	global_transform = Transform3D(Basis(q), rider.prev_pos.lerp(rider.global_position, f))
