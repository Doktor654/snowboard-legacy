extends TestHarness
## Fötterna nära i bindningarna. --shot skor:ark (alla skor, tre vinklar) | skor:byxor | skor:fore
const LOOK := {"jacket": 6, "under": 13, "pants": 9, "board": 14}
var st: Array

func one(look: Dictionary, pose := "idle", at_ := Vector3.ZERO) -> RiderVisual:
	var v := RiderVisual.new(); v.force_pose = pose; st[0].add_child(v); v.position = at_
	v.apply_look(Looks.DEFAULT.merged(LOOK.merged(look, true), true)); return v

func run() -> void:
	if part.begins_with("meny"): await locker(); return
	if part.begins_with("spel"): await ride(); return
	if part.begins_with("kam"): await follow(); return
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	st = load("res://tests/scenes/shot_byxor.gd").studio(self, Vector2i(1500, 1000)); var cam: Camera3D = st[1]; cam.fov = 14.0
	if part == "fore":
		for f in 2:
			var v := one({"pantsfit": f})
			for h in 4:
				var c := Vector3(0.02, 0.13, -0.265)
				cam.look_at_from_position(c + Vector3(2.0, 0.55, 0).rotated(Vector3.UP, [0.24, 1.0, PI / 2 + 0.24, PI][h]), c); st[2].visible = h != 1; st[3].set_shader_parameter("rider", Vector3(0, 0.75, 0)); await secs(0.05); await shot("skor_fore_%d%d" % [f, h])
			v.queue_free()
	elif part.begins_with("ark"): # tre skor per bild, fyra vinklar
		var v0 := int(part.trim_prefix("ark")) * 3
		for i in range(v0, mini(v0 + 3, Shoes.ITEMS.size())):
			var v := one({"boots": i}); await near(v, "skor_ark_%d" % i, [0, 1, 2, 3]); v.queue_free()
	elif part.begins_with("pos"): # alla lägen där vristen böjs mest, båda passformerna. skor:pos6 = val 6
		var i := int(part.trim_prefix("pos"))
		for f in 2:
			var k := 0
			for p: String in ["ride", "deep_toe", "deep_heel_sw", "crouch", "tuck", "eurocarve", "layback_sw", "grab_method"]:
				var v := one({"boots": i, "pantsfit": f}, p); await near(v, "skor_pos_%d%d%d" % [i, f, k], [1]); v.queue_free(); k += 1


## Garderobens närbild
func locker() -> void:
	process_mode = PROCESS_MODE_ALWAYS; main.panel.visible = false
	var m: Menu = main.menu; var f := m.front; m.set_process_input(false); m.set_process_unhandled_input(false); DisplayServer.window_set_size(Vector2i(1600, 900))
	f.open(); await get_tree().create_timer(2.2).timeout; f.choose("locker"); m._locker_tab(1)
	var ch: Chooser = m._list.get_children().filter(func(c: Node) -> bool: return c is Chooser and c.cat == "boots")[0]; ch.grab_focus()
	for i in Shoes.ITEMS.size():
		if i % 2 == int(part.trim_prefix("meny")) % 2: await get_tree().create_timer(1.1).timeout; await shot("skor_meny_%d" % i)
		ch.step(1)


## I backen, nära: sväng, hopp med grab och en vurpa, goofy
func ride() -> void:
	main.panel.visible = false; main.hud.visible = false; Game.data.goofy = part != "spelr"; Engine.max_fps = 60
	var cam := Camera3D.new(); main.add_child(cam); cam.fov = 26.0; var n := 0
	for r: Array in [[5, 0, 7], [8, 1, 8], [9, 0, 14], [1, 1, 2]]:
		main.vis.apply_look(Looks.DEFAULT.merged({"jacket": 6, "under": 14, "pants": r[2], "pantsfit": r[1], "board": 14 + n, "boots": r[0]}, true))
		for w in 3:
			await at(60, -6, 15.0); left([0.9, -1.0, 0.0][w]); await secs(0.7)
			if w == 2: rider.do_bail("test"); await secs(0.55)
			var o: Vector3 = main.vis.global_position; var b: Basis = main.vis.global_basis
			cam.make_current(); cam.look_at_from_position(o + b * Vector3(2.6, 0.9, -1.3 if w != 1 else 1.2), o + b * Vector3(0, 0.33, 0)); await get_tree().process_frame; await shot("skor_spel_%d%d" % [n, w]); left(0)
		n += 1


## Spelets egen kamera, som man ser skorna för det mesta. Goofy
func follow() -> void:
	main.panel.visible = false; Game.data.goofy = true; DisplayServer.window_set_size(Vector2i(1920, 1080))
	for i: int in [1, 4, 6, 8, 9, 10, 12]:
		main.vis.apply_look(Looks.DEFAULT.merged({"jacket": 6, "under": 13 + i, "pants": [9, 7, 8, 11][i % 4], "pantsfit": i % 2, "board": 14 + i % 5, "boots": i}, true))
		Game.data.goofy = i != 4
		await at(60, -6, 11.0); await secs(0.5); await shot("skor_kam_%d_0" % i) # rakt fram
		await at(60, -6, 14.0); rider.global_position.y += 1.0; rider.velocity.y += 8.0; await secs(0.45); await shot("skor_kam_%d_1" % i) # i luften
		await at(60, -6, 14.0); rider.global_position.y += 1.0; rider.velocity.y += 8.0; left(0.9); await secs(0.62); await shot("skor_kam_%d_2" % i); left(0) # snurr, skorna mot kameran


## Vänster fot: framifrån, snett, från sidan, snett uppifrån
func near(v: RiderVisual, file: String, dirs: Array, dist := 1.5) -> void:
	var cam: Camera3D = st[1]; st[3].set_shader_parameter("rider", Vector3(0, 0.75, 0)); cam.fov = 14.0; st[2].visible = true
	var c := v.global_position + Vector3(0.045, 0.115, -0.275)
	for h: int in dirs:
		var d: Vector3 = [Vector3(1.0, 0.25, 0), Vector3(1.0, 0.45, 0), Vector3(1.0, 0.16, 0), Vector3(0.75, 1.0, 0)][h]
		cam.look_at_from_position(c + d.normalized().rotated(Vector3.UP, [0.24, 0.95, PI / 2 + 0.24, 0.5][h]) * dist, c); await secs(0.05); await shot("%s_%d" % [file, h])
