class_name MarkerFlag
extends Node3D
## Session marker i världen: en käpp med vimpel

var _flag: MeshInstance3D
var _t := 0.0


func _ready() -> void:
	visible = false
	var pole := MeshInstance3D.new()
	var c := CylinderMesh.new(); c.top_radius = 0.02; c.bottom_radius = 0.025; c.height = 1.9; c.radial_segments = 8
	pole.mesh = c; pole.position.y = 0.95
	pole.material_override = Scenery.material("bamboo")
	add_child(pole)
	_flag = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, 1.88, 0), Vector3(0.62, 1.66, 0), Vector3(0, 1.42, 0)]:
		st.set_color(Color.WHITE); st.set_normal(Vector3.BACK); st.add_vertex(v)
	_flag.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e8466e"); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true; m.emission = Color("e8466e") * 0.4
	_flag.material_override = m
	add_child(_flag)


func place(p: Vector3, on: bool) -> void:
	visible = on
	global_position = p + Vector3(0.9, 0, 0)


func _process(dt: float) -> void:
	_t += dt
	_flag.rotation.y = sin(_t * 3.0) * 0.35
