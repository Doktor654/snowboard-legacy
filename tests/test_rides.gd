extends TestHarness
## Sakerna man åker på i stället för bräda: egen form, samma åkning, rätt håll för goofy, händerna når kanten och allt går att byta tillbaka

func wear(i: int) -> void:
	Game.data.look = Looks.DEFAULT.merged({"board": i}, true); main.vis.apply_look(Game.data.look)


func rides() -> Array:
	return range(Looks.ITEMS.board.size()).filter(func(i: int) -> bool: return Looks.ITEMS.board[i].has("ride"))


## Släpper åkaren rakt ner för backen med en sväng och ett hopp. Ger platsen efteråt
func lap() -> Vector3:
	await at(60, 0, 14.0); left(0.7); await secs(0.8); left(-0.4); button(JOY_BUTTON_A, true); await secs(0.4); button(JOY_BUTTON_A, false); await secs(0.6); left(0); await secs(0.3)
	return rider.global_position


func run() -> void:
	main.rivals.visible = false
	var v: RiderVisual = main.vis; var all := rides(); var board: Mesh = v.parts["Board"].mesh; var fit: Mesh = v.parts["Bindings"].mesh
	check(all.size() == 4 and all == [22, 23, 24, 25], "fyra saker, sist bland brädorna %s" % [all])
	Game.data.goofy = false
	var plain: Array[Vector3] = [] # knapptrycken hamnar olika mellan två fysiksteg, så samma varv slutar på fyra platser i tur och ordning
	for i in 4: wear(i); plain.append(await lap())
	for i: int in all:
		var n: String = Looks.ITEMS.board[i].ride
		wear(i); var b: MeshInstance3D = v.parts["Board"]
		check(v.ride.kind == n and b.mesh != board and v.parts["Bindings"].mesh != fit, "%s: egen form" % n)
		check(range(b.mesh.get_surface_count()).all(func(s: int) -> bool: return b.get_surface_override_material(s) == v.mats[b.mesh.surface_get_material(s).resource_name]), "%s: ytorna har spelets material" % n)
		check(Rides.files(Game.data.look).size() == 2 and ("board_%d_top" % i) in (v.mats.board_top.get_shader_parameter("tex") as Texture2D).resource_path, "%s: egen bild" % n)
		var box := b.mesh.get_aabb().merge(v.parts["Bindings"].mesh.get_aabb())
		check(absf(b.mesh.get_aabb().size.z - 1.57) < 0.01 and b.mesh.get_aabb().size.x < 0.302, "%s: lika lång som en bräda och inte bredare (%.3f x %.3f)" % [n, b.mesh.get_aabb().size.z, b.mesh.get_aabb().size.x])
		check(box.position.y > -0.001, "%s: inget sticker ner i snön eller räcket (%.4f)" % [n, box.position.y])
		var end := await lap()
		check(plain.any(func(p: Vector3) -> bool: return p.distance_to(end) < 0.001), "%s: åker exakt som en bräda" % n)
	# händerna: varje grepp hamnar vid kanten, varken i luften eller inne i saken
	for i: int in all:
		wear(i); var worst := 0.0
		for g: Dictionary in RiderVisual._meta.grabs.values():
			for k: String in ["point", "point2"]:
				if not g.has(k): continue
				for flip: float in [1.0, -1.0]:
					var p := Vector3(g[k][0], g[k][1], g[k][2] * flip); var h: Vector3 = v.ride.hand(p); var near := 9.0
					for q in v.ride._pts: near = minf(near, q.distance_to(h))
					worst = maxf(worst, near)
		check(worst < 0.075, "%s: handen är aldrig långt från kanten (%.3f m)" % [Looks.ITEMS.board[i].ride, worst])
	# presserna: poserna är gjorda för en bräda som böjs fullt. På stelare saker får fotleden gå någon grad över sin gräns, inte mer
	v.set_process(false); v.rider = null
	for i: int in all:
		wear(i); var bad: Array[String] = []; var reach := 0.0
		for pose: String in RiderVisual._lib:
			if not "_press" in pose: continue
			for k in v._rot.size(): v._rot[k] = (RiderVisual._lib[pose][0][k] as Quaternion).normalized()
			v._hips = RiderVisual._lib[pose][1]; v.force_flex = Vector2(-1.0 if pose in ["nose_press", "tail_press_sw"] else 1.0, 1.0); v._bend_board(); v._feet()
			var q := v.body_rotations()
			for s: String in ["L", "R"]:
				reach = maxf(reach, v._global(v._b["foot_" + s]).origin.distance_to((v._foot[s] as Transform3D).origin))
				for j: String in ["knee_" + s, "ankle_" + s]:
					var d: Array = JointLimits.JOINTS[j]; var pa: Quaternion = q[d[0]] if d[0] != "board" else v.foot_board(s).basis.get_rotation_quaternion()
					if JointLimits.excess(j, pa, q[d[1]]) > 3.5: bad.append("%s/%s +%.0f" % [pose, j, JointLimits.excess(j, pa, q[d[1]])])
		check(bad.is_empty() and reach < 0.01, "%s: benen klarar presserna och fötterna står kvar (%.3f m) %s" % [Looks.ITEMS.board[i].ride, reach, bad])
	v.force_flex = Vector2.ZERO; v._bend_board(); v.rider = rider; v.set_process(true)
	# goofy: nosen framåt, fästena kvar
	wear(24); await get_tree().process_frame
	check(not v.ride.turned, "regular: strykbrädan åt vanliga hållet")
	Game.data.goofy = true; await secs(0.1)
	check(v.ride.turned and v.mats.board_top.get_shader_parameter("turned") and not v.mats.binding.get_shader_parameter("turned"), "goofy: spetsen vänds framåt men fästena sitter kvar")
	# pressen böjer mindre och släpper sen helt
	await at(60, 0, 12.0); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await secs(0.8)
	var soft := v._curve[32].x - v._curve[0].x; trig(JOY_AXIS_TRIGGER_RIGHT, 0)
	wear(0); await at(60, 0, 12.0); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await secs(0.8)
	var full := v._curve[32].x - v._curve[0].x; trig(JOY_AXIS_TRIGGER_RIGHT, 0)
	check(absf(soft) > 0.05 and absf(soft) < absf(full), "strykbrädan böjs, men mindre än en bräda (%.2f mot %.2f m)" % [absf(soft), absf(full)])
	# tillbaka till en vanlig bräda
	check(v.ride == null and v.parts["Board"].mesh == board and v.parts["Bindings"].mesh == fit, "brädan kommer tillbaka")
	check(not v.mats.board_top.get_shader_parameter("turned") and not v.mats.binding.get_shader_parameter("use_tex") and v.mats.board_edge.get_shader_parameter("tint") == Color(Rides.PLAIN.edge[0]), "och ser ut som förut")
	# ljudet är en valfri del
	var l: Dictionary = (get_tree().get_first_node_in_group("sound") as Sound)._loops; var was: AudioStream = l.grind_rail.stream
	wear(23); Rides.sound(l); check(l.grind_rail.stream == was, "grindljudet är som förut så länge MATERIAL_SOUND är av")
	Rides.MATERIAL_SOUND = true; Rides.sound(l); check("grind_door" in l.grind_rail.stream.resource_path and "grind_door" in l.grind_box.stream.resource_path, "påslaget låter dörren som trä")
	wear(0); Rides.sound(l); check("grind_rail" in l.grind_rail.stream.resource_path, "och en bräda som vanligt")
	Rides.MATERIAL_SOUND = false; Game.data.goofy = false
