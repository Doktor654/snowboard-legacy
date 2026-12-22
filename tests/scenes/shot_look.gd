extends TestHarness
## Åkaren i olika kläder, i studioljus. --shot look

## --shot gear: närbilder av glasögon och bandana
const SETS := {
	"a": [["idle", {}], ["ride", {"jacket": 6, "under": 5, "hat": 3, "goggles": 2, "gloves": 3, "face": 1, "hair": 10, "beard": 3, "haircol": 0}],
		["idle", {"jacket": 6, "under": 0, "hat": 0, "goggles": 0, "gloves": 0, "face": 4, "skin": 4, "hair": 13, "haircol": 0, "pants": 1, "beard": 2}],
		["ride", {"jacket": 2, "under": 6, "hat": 0, "goggles": 0, "buff": 1, "face": 3, "hair": 9, "haircol": 7, "pants": 2, "gloves": 2}],
		["idle", {"jacket": 3, "under": 3, "hat": 2, "goggles": 1, "buff": 2, "face": 2, "beard": 4, "haircol": 4, "pants": 3, "gloves": 4}],
		["idle", {"jacket": 6, "under": 7, "hat": 4, "goggles": 2, "gloves": 5, "face": 0, "hair": 5, "haircol": 3, "pants": 4, "buff": 1}]]}

func run() -> void:
	main.queue_free()
	await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("a8b8d8"); env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 52, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.5; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 22; cam.make_current()
	for k: String in SETS:
		var all: Array[RiderVisual] = []
		for i in SETS[k].size():
			var v := RiderVisual.new(); v.force_pose = SETS[k][i][0]; root.add_child(v)
			v.apply_look(Looks.DEFAULT.merged(SETS[k][i][1], true)); v.position.z = i * 1.75; v.rotation.y = 0.35
			all.append(v)
		cam.look_at_from_position(Vector3(14.5, 1.7, 4.4), Vector3(0, 0.85, 4.4)); await secs(0.2); await shot("look_" + k)
		cam.look_at_from_position(Vector3(-14.5, 1.9, 4.4), Vector3(0, 0.85, 4.4)); await secs(0.1); await shot("look_%s_bak" % k)
		for i in all.size():
			cam.look_at_from_position(all[i].position + Vector3(4.4, 1.75, -0.5), all[i].position + Vector3(0.05, 1.18, 0)); await secs(0.05); await shot("look_%s_%d" % [k, i])
			var hd: Vector3 = all[i].skel.global_transform * all[i].skel.get_bone_global_pose(all[i]._b["head"]) * Vector3(0, 0.09, 0); var fw: Vector3 = all[i].skel.global_basis * all[i].skel.get_bone_global_pose(all[i]._b["head"]).basis.z
			cam.look_at_from_position(hd + fw * 1.15 + Vector3(0.35, 0.05, 0.30), hd); await secs(0.05); await shot("look_%s_h%d" % [k, i])
