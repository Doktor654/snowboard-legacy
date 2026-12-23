extends TestHarness
## Vad varje skript kostar processorn, och var trianglarna finns. profil:hill, profil:street

var phys: Array[Node] = []
var proc: Array[Node] = []
var cost := {}
var on := false
var frames := 0
var steps := 0

func before() -> void:
	main.course_id = "street" if part == "street" else "hill"
	main.riders = 8

func _own(n: Node) -> bool:
	return n.get_script() != null and n != self and String((n.get_script() as Script).resource_path).begins_with("res://scripts")

func _call(list: Array[Node], m: String, dt: float) -> void:
	for n in list:
		if not is_instance_valid(n): continue
		var t0 := Time.get_ticks_usec(); n.call(m, dt); var k := "%s %s" % [(n.get_script() as Script).resource_path.get_file().get_basename(), "fysik" if m == "_physics_process" else "bild"]
		if on: cost[k] = cost.get(k, 0) + Time.get_ticks_usec() - t0

func _physics_process(dt: float) -> void:
	if phys.size(): _call(phys, "_physics_process", dt)
	if on: steps += 1
func _process(dt: float) -> void:
	if proc.size(): _call(proc, "_process", dt)
	if on: frames += 1

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); main.panel.visible = false
	var tri := {}
	for q: Node in main.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null; var n := 1; var k := ""
		if q is MeshInstance3D: mesh = q.mesh; k = String(q.get_parent().name).rstrip("0123456789") + "/" + String(q.name).rstrip("0123456789")
		elif q is MultiMeshInstance3D: mesh = q.multimesh.mesh; n = q.multimesh.instance_count; k = "MM " + (mesh.resource_name if mesh else "?")
		if mesh == null: continue
		var c := 0; var lod := 0
		for s in mesh.get_surface_count():
			if mesh is ArrayMesh:
				c += (mesh.surface_get_array_index_len(s) if mesh.surface_get_array_index_len(s) else mesh.surface_get_array_len(s)) / 3
				lod = maxi(lod, (RenderingServer.mesh_get_surface(mesh.get_rid(), s).get("lods", []) as Array).size())
		var e: Array = tri.get(k, [0, 0, lod, c]); e[0] += c * n; e[1] += n; tri[k] = e
	var ks := tri.keys(); ks.sort_custom(func(a: String, b: String) -> bool: return tri[a][0] > tri[b][0])
	for k: String in ks.slice(0, 16): print("  trianglar %-34s %8d  antal %d, styck %d, lod-steg %d" % [k, tri[k][0], tri[k][1], tri[k][3], tri[k][2]])
	print("  hårda saker bottarna känner till: ", main.rivals.map.blocks.size())
	for q: Node in main.find_children("*", "", true, false):
		if not _own(q): continue
		if q.is_physics_processing() and q.has_method("_physics_process"): phys.append(q); q.set_physics_process(false)
		if q.is_processing() and q.has_method("_process"): proc.append(q); q.set_process(false)
	await at(30, 0.0, 12.0); await secs(0.5); on = true; await secs(8.0); on = false
	var cs := cost.keys(); cs.sort_custom(func(a: String, b: String) -> bool: return cost[a] > cost[b])
	print("  bilder %d, steg %d" % [frames, steps])
	for k: String in cs.slice(0, 18): print("  %-26s %.3f ms per %s" % [k, cost[k] / 1000.0 / (steps if k.ends_with("fysik") else frames), "steg" if k.ends_with("fysik") else "bild"])
