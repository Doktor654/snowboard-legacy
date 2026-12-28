extends TestHarness
## Vad snön kostar: samma bild med och utan den, växlat om vartannat i samma körning så att andra program på datorn inte stör.
## --shot snokostnad:berget_0 (bana och kvalitet 0-2). "utan" = granarna ur props.glb som de såg ut före snön, och ingen snö på stenarna.
## Kör utan --fixed-fps.

const SPOTS := {"hill": [20.0, 130.0, 210.0, 330.0, 480.0, 620.0], "berget": [43.0, 204.0, 554.0, 905.0, 1010.0, 1080.0, 1255.0]}
var near: Array[MultiMeshInstance3D] = []; var new_mesh := {}; var old_mesh := {}; var bias := 1.0

func before() -> void: main.course_id = part.get_slice("_", 0)


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); DisplayServer.window_set_size(Vector2i(1920, 1080))
	main.panel.visible = false; main.hud.visible = false; Game.data.quality = int(part.get_slice("_", 1)); main.atmo.set_quality(Game.data.quality)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	var root: Node3D = (load("res://assets/models/props.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in root.find_children("tree_*", "MeshInstance3D"):
		for i in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(i).resource_name
			if n == "snowcap": # materialet som det var: prop-shadern med svag brusstruktur
				var m := Scenery.material("snowcap").duplicate() as ShaderMaterial; m.set_shader_parameter("tree_fade", Scenery.tree_range); mi.mesh.surface_set_material(i, m)
			else: mi.mesh.surface_set_material(i, Scenery.material(n + "_tree"))
		old_mesh[str(mi.name)] = mi.mesh
	for g: MultiMeshInstance3D in get_tree().get_nodes_in_group("tree_near"):
		near.append(g); bias = g.lod_bias
		for k in Scenery.TREE_KINDS: if g.multimesh.mesh == main.scenery.meshes[k]: new_mesh[g] = k
	var sum := [0.0, 0.0, 0.0, 0.0]; var spots: Array = SPOTS[main.course.id]
	for s: float in spots:
		await at(s, main.field.center(s), 0.0); await secs(0.5); get_tree().paused = true; process_mode = PROCESS_MODE_ALWAYS
		var g := [[], []]; var c := [[], []]; var tri := [0, 0]; var draws := [0, 0]
		for turn in 52:
			var on := (turn + turn / 2) % 2 == 0; _snow(on); var a: Array[float] = []; var b: Array[float] = [] # ny gammal gammal ny
			for i in 10:
				await get_tree().process_frame
				if i < 4: continue
				a.append(RenderingServer.viewport_get_measured_render_time_gpu(vp)); b.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
			a.sort(); b.sort(); var k := 0 if on else 1; g[k].append(a[0]); c[k].append(b[0])
			tri[k] = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000; draws[k] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		for k in 2: g[k].sort(); c[k].sort()
		var r := [g[1][2], g[0][2], c[1][2], c[0][2]] # utan, med: tredje lägsta av 26, då inget annat program stör
		for i in 4: sum[i] += r[i]
		print("  %s s%d  gpu %.2f -> %.2f (%+.1f %%)  cpu %.2f -> %.2f  trianglar %dk -> %dk  anrop %d -> %d" % [part, s, r[0], r[1], (r[1] / r[0] - 1.0) * 100.0, r[2], r[3], tri[1], tri[0], draws[1], draws[0]])
		get_tree().paused = false
	print("  %s SNITT gpu %.2f -> %.2f ms (%+.1f %%)  cpu-rend %.2f -> %.2f ms (%+.1f %%)" % [part, sum[0] / spots.size(), sum[1] / spots.size(), (sum[1] / sum[0] - 1.0) * 100.0, sum[2] / spots.size(), sum[3] / spots.size(), (sum[3] / sum[2] - 1.0) * 100.0])
	_snow(true); root.free()


func _snow(on: bool) -> void:
	for g in near: g.multimesh.mesh = main.scenery.meshes[new_mesh[g]] if on else old_mesh[new_mesh[g]]; g.lod_bias = bias if on else 1.0
	for m: MeshInstance3D in get_tree().get_nodes_in_group("rock_snow"): m.visible = on
