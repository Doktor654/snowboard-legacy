extends TestHarness
## Grafiklägena: High är spelets riktiga utseende, de andra ritar färre rader, och snöns enklare varianter ligger rätt.

func run() -> void:
	var vp := get_viewport(); var a: Atmosphere = main.atmo
	check(Atmosphere.QUALITY[Game.data.quality].name == "High" and vp.msaa_3d == Viewport.MSAA_4X and vp.scaling_3d_scale == 1.0, "börjar på High i full upplösning")
	var win := vp as Window; var was := win.size
	win.size = Vector2i(2560, 1440); await ticks(2)
	a.set_quality(0); check(absf(vp.scaling_3d_scale * win.size.y - 720.0) < 2.0, "Low ritar 720 rader på en stor skärm (%.2f)" % vp.scaling_3d_scale)
	a.set_quality(1); check(absf(vp.scaling_3d_scale * win.size.y - 1080.0) < 2.0, "Medium ritar 1080 rader (%.2f)" % vp.scaling_3d_scale)
	a.set_quality(2); check(vp.scaling_3d_scale == 1.0 and vp.scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR, "High är tillbaka på full upplösning")
	win.size = was
	var worst := 0.0; var full := 0; var far := 0; var edges := true
	for mi: Node in main.terrain.get_children():
		if not mi is MeshInstance3D: continue
		var mesh: ArrayMesh = mi.mesh; var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		full += mesh.surface_get_array_index_len(0) / 3
		var lods: Array = RenderingServer.mesh_get_surface(mesh.get_rid(), 0).get("lods", [])
		edges = edges and lods.size() >= 3
		if lods.size(): far += (lods[-1].index_data as PackedByteArray).size() / (2 if v.size() <= 65536 else 4) / 3
		for i in range(0, v.size(), 97): worst = maxf(worst, absf(v[i].y - main.field.height(v[i].x, v[i].z)))
	check(edges and far * 10 < full, "snön har enklare varianter för långt håll (%d trianglar nära, %d längst bort)" % [full, far])
	check(worst < 0.02, "snön ligger på samma höjd som fysiken (%.3f m)" % worst)
