extends TestHarness
## Sakerna man åker på i stället för bräda. --shot akdon:ark (ovansida, undersida, sida), akdon:nara+<n>, akdon:spel+<n> (goofy: sväng, grepp, rail, nospress),
## akdon:regular+<n>, akdon:meny, akdon:film (dörren på ett räcke, kör med --write-movie). n = 0 bricka, 1 dörr, 2 strykbräda, 3 skylt

const FIRST := 22
const CLOTHES := [{"jacket": 6, "under": 24, "pants": 9, "hat": 13}, {"jacket": 6, "under": 28, "pants": 6, "hat": 19}, {"jacket": 6, "under": 27, "pants": 10, "hat": 11}, {"jacket": 6, "under": 25, "pants": 8, "hat": 16}]
var cam: Camera3D
var _off := Vector3.ZERO
var _aim := 0.5
var pre := ""

func look(i: int) -> Dictionary:
	return Looks.DEFAULT.merged(CLOTHES[i].merged({"board": FIRST + i}), true)


func run() -> void:
	main.panel.visible = false
	var n := int(part.get_slice("+", 1)) if "+" in part else 0
	match part.get_slice("+", 0):
		"ark": await _sheet()
		"nara": await _near(n)
		"spel": await _ride_all(n, true)
		"regular": await _ride_all(n, false)
		"meny": await _menu()
		"film": await _film()


func _studio() -> Node3D:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("dfe4ee"); env.environment.ambient_light_energy = 1.0
	var sky := Sky.new(); sky.sky_material = ProceduralSkyMaterial.new(); env.environment.sky = sky; env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.7; if part == "ark": sun.light_energy = 1.0; env.environment.ambient_light_energy = 0.75
	sun.shadow_enabled = part != "ark"; root.add_child(sun); sun.rotation_degrees = Vector3(-46, 34, 0)
	cam = Camera3D.new(); root.add_child(cam); cam.make_current()
	return root


func _only(root: Node3D, i: int) -> RiderVisual:
	var v := RiderVisual.new(); v.force_pose = "idle"; root.add_child(v); v.apply_look(look(i))
	for n: String in v.parts: v.parts[n].visible = n in ["Board", "Bindings"]
	return v


func _sheet() -> void:
	DisplayServer.window_set_size(Vector2i(1800, 1580))
	var root := await _studio(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.02; cam.position = Vector3(0, 0, 9)
	for i in 4: # liggande, nosen åt höger: ovansida, undersida, tåsidan
		for k in 3:
			var v := _only(root, i)
			var flat := Basis(Vector3.UP, -PI / 2)
			v.basis = [Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.RIGHT, -PI / 2), Basis(Vector3.RIGHT, 0.10)][k] * flat
			v.position = Vector3(-0.83 if k == 0 else 0.83, 1.25 - i * 0.75, 0) if k < 2 else Vector3(-0.83, 1.25 - i * 0.75 - 0.34, 0)
		var w := _only(root, i); w.basis = Basis(Vector3.RIGHT, 0.62) * Basis(Vector3.UP, -PI / 2 + 0.3); w.scale = Vector3.ONE * 0.9; w.position = Vector3(0.83, 1.25 - i * 0.75 - 0.36, 0)
	await secs(0.3); await shot("v_wip_sheet")


func _near(i: int) -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	var root := await _studio(); cam.fov = 30
	var v := RiderVisual.new(); v.force_pose = "idle"; root.add_child(v); v.apply_look(look(i))
	var o := [[Vector3(1.6, 1.25, -0.9), Vector3(0, 0.06, 0)], [Vector3(-1.7, 0.9, 1.1), Vector3(0, 0.06, 0)], [Vector3(1.3, -0.9, -0.9), Vector3(0, 0.03, 0)], [Vector3(0.75, 0.42, -0.62), Vector3(0, 0.08, -0.25)]]
	for k in 4:
		cam.look_at_from_position(o[k][0] + o[k][1], o[k][1]); await secs(0.1); await shot("v_wip_nara%d_%d" % [i, k])


func _setup(i: int, goofy: bool) -> void:
	Game.data.goofy = goofy; Game.data.look = look(i); main.vis.apply_look(Game.data.look); main.rivals.visible = false; main.hud.visible = false
	cam = Camera3D.new(); main.add_child(cam); cam.fov = 34.0; process_priority = 100


func _ride_all(i: int, goofy: bool) -> void:
	DisplayServer.window_set_size(Vector2i(1200, 900)); _setup(i, goofy); pre = "v_wip_%s%d_" % ["g" if goofy else "r", i]; var m := 1.0 if goofy else -1.0
	for x: float in [1.0, -1.0]:
		await at(60, -6.0 * x, 17.0); left(x); await secs(0.8); await _snap("sving%d" % (0 if x > 0 else 1), Vector3(2.6 * x, 0.9, -3.2))
	var dirs := {"indy": Vector2(0, 0), "nose": Vector2(0, -1), "sida1": Vector2(1, 0), "sida2": Vector2(-1, 0), "tail": Vector2(0, 1)}
	for n: String in dirs:
		if n == "indy": continue
		await at(stora.s0 - 14.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
		right(dirs[n].x, dirs[n].y); await secs(0.55); await _snap("grab_" + n, Vector3(2.9 * m, -0.7, -2.2) if n != "sida2" else Vector3(-2.9 * m, 0.5, -2.2)); right(0, 0)
	await at(stora.s0 - 14.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
	button(JOY_BUTTON_RIGHT_SHOULDER, true); right(0, -1); await secs(0.6); await _snap("grab_rocket", Vector3(2.9 * m, 0.6, -2.6)); button(JOY_BUTTON_RIGHT_SHOULDER, false); right(0, 0)
	for w: Array in [["rail", false, 0.0], ["press", false, -1.0], ["slide", true, 0.0]]:
		await at(langa - 12.0, 0, 13.0); await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.5)
		if w[1]: trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
		for k in 95: _balance(w[2]); await ticks(1)
		await _snap(w[0], Vector3(2.7 * m, 0.9, -2.7) if not w[1] else Vector3(1.6 * m, 0.7, -3.6))
	left(0); await at(60, 0, 12.0); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await secs(0.8); await _snap("butter", Vector3(3.4 * m, 0.8, -1.6)); trig(JOY_AXIS_TRIGGER_RIGHT, 0)


func _balance(y: float) -> void:
	var g := rider.grind; left(clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1, 1), y)


func _snap(n: String, off: Vector3) -> void:
	cam.make_current(); _off = Basis(Vector3.UP, rider.heading) * off
	await get_tree().process_frame; await get_tree().process_frame; await shot(pre + n); _off = Vector3.ZERO


func _process(_dt: float) -> void:
	if _off == Vector3.ZERO or cam == null: return
	var sk: Skeleton3D = main.vis.skel
	var p: Vector3 = main.vis.global_position.lerp(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin, _aim)
	cam.look_at_from_position(p + _off, p)


## Garderoben: varje sak i handen, och ett par steg i varvet när den byts
func _menu() -> void:
	process_mode = PROCESS_MODE_ALWAYS; DisplayServer.window_set_size(Vector2i(1600, 900)); Game.data.goofy = true
	var m: Menu = main.menu; Game.data.look = look(0); Game.data.look.board = FIRST - 1
	m.set_process_input(false); m.set_process_unhandled_input(false)
	m.front.open(); await _wait(2.4); m.front.choose("locker"); m._locker_tab(3)
	for i in 4:
		(m._list.get_child(1) as Chooser).step(1); await _wait(0.12); await shot("v_wip_meny%d_byt" % i); await _wait(1.5); await shot("v_wip_meny%d" % i)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Goofy på dörren, två tagningar: upp på räcket och vrid till boardslide, sedan nospress i halv fart från andra hållet
func _film() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720)); _setup(1, true); _aim = 0.42; cam.fov = 27.0
	await at(576, 0, 13.0); cam.make_current(); _off = Vector3(3.4, 1.1, -3.6)
	await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 3.0)
	for k in 60: _balance(0.0); await ticks(1)
	trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
	while rider.state == RiderBody.State.GRIND: _balance(0.0); await ticks(1)
	left(0); await secs(0.5)
	_off = Vector3(-3.3, 0.35, -3.2); await at(569, 0, 13.0); Engine.time_scale = 0.5
	await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 3.0)
	while rider.state == RiderBody.State.GRIND: _balance(-1.0); await ticks(1)
	left(0); await secs(0.35); Engine.time_scale = 1.0
