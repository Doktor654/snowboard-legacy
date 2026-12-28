class_name SnowLoad
extends RefCounted
## Snön som ligger på granarna och stenarna. Hur mycket varje bana har ställs i AMOUNT.

## Bana: [mängd 0-1, hur olika granarna är 0-1]
const AMOUNT := {"hill": [0.62, 0.7], "berget": [0.92, 0.6], "street": [0.6, 0.6]}
const LEVELS := 4 ## Snönivåer i tree_impostor.png, en rad var. Samma som i treeload.gdshaderinc
static var force := -1.0 ## >= 0: den här mängden på alla banor (bilder och test)


## Byter granarna mot de snötyngda (samma stam och barr, snön är ny)
static func trees(meshes: Dictionary, course_id: String) -> void:
	var root: Node3D = (load("res://assets/models/trees.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D"):
		Scenery.dress(mi.mesh); meshes[str(mi.name)] = mi.mesh
	root.free()
	set_amount(course_id)


static func set_amount(course_id: String) -> void:
	var a: Array = AMOUNT.get(course_id, AMOUNT.hill)
	for m: ShaderMaterial in [Scenery.material("snowcap_tree"), Scenery._impostor().surface_get_material(0)]:
		m.set_shader_parameter("snow_load", a[0] if force < 0.0 else force)
		m.set_shader_parameter("snow_spread", a[1])


static func tree_material(toon: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.resource_name = "snowcap_tree"
	m.shader = tree_shader(toon); m.set_shader_parameter("tree_fade", Scenery.tree_range)
	return m


static func tree_shader(toon: bool) -> Shader:
	return load("res://shaders/treesnow_toon.gdshader" if toon else "res://shaders/treesnow.gdshader")
