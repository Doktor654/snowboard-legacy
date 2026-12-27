class_name HairExtra
extends RefCounted
## Frisyrerna med krull i nacken. De ligger i hair2.glb och läses in först när någon har en av dem.

const MODEL := "res://assets/models/hair2.glb"


## Anropas ur RiderVisual.apply_look innan delarna tänds
static func fit(v: RiderVisual, it: Dictionary) -> void:
	if not it.hair.get("extra", false) or v.parts.has("hair_" + it.hair.mesh): return
	var root: Node3D = (load(MODEL) as PackedScene).instantiate()
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		m.owner = null
		m.get_parent().remove_child(m)
		v.skel.add_child(m)
		m.skeleton = NodePath("..")
		m.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
		v.parts[String(m.name)] = m
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, v.mats[m.mesh.surface_get_material(i).resource_name])
	root.free()
