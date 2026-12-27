extends TestHarness
## Garderobens rader och lådan på ryggen med skylten. Behöver sakerna på ryggen (Looks.ITEMS.back) för att synas på riktigt.

func run() -> void:
	var b: Boombox = main.hud.sound.boombox
	Boombox.folder = OS.get_temp_dir().path_join("snowboard_boom_bild")
	if Looks.ITEMS.has("back"):
		for i in Looks.ITEMS.back.size():
			if Looks.ITEMS.back[i].get("mesh", "") == "speaker": Game.data.look.back = i; break
	else: Boombox.worn = func() -> bool: return true; BoomRows.tab = "board"
	Game.data.goofy = true
	main.vis.apply_look(Game.data.look)
	b.turn(true); b._play(b._find("res://assets/music/slask.ogg"))
	while not b._started: await get_tree().process_frame
	if part == "film": # godot --write-movie shots/b.avi --fixed-fps 30 ... --shot boombox:film   Ljudet hamnar bara i filen.
		AudioServer.set_bus_mute(0, not OS.has_feature("movie"))
		await film(b); return
	await at(150, 0, 15.0); await secs(0.5); await shot("v_boombox_spel")
	var cam := Camera3D.new(); cam.fov = 42.0; add_child(cam); cam.make_current(); main.hud._song_left = 9.0
	var hi := -1.0; var lo := 9.0 # samma vinkel när basen slår och när den vilar
	for i in 260:
		await get_tree().process_frame
		var f := rider.velocity.normalized() if rider.velocity.length() > 1.0 else Vector3.FORWARD
		cam.global_position = b.global_position - f * 1.5 + f.cross(Vector3.UP) * 0.7 + Vector3.UP * 0.35; cam.look_at(b.global_position)
		var l := Boombox.loud(0.0)
		if i < 60: hi = maxf(hi, l); lo = minf(lo, l)
		elif i == 60: await shot("v_boombox_nara")
	main.cam.make_current()
	main.menu.open_pause(); main.menu.front.visit("locker"); await get_tree().create_timer(2.0).timeout
	main.menu._locker_tab(range(Looks.TABS.size()).filter(func(i: int) -> bool: return BoomRows.tab in Looks.TABS[i][1])[0])
	await get_tree().create_timer(0.6).timeout
	(main.menu._list.get_children().filter(func(c: Node) -> bool: return c.get_meta("boom", "") == "Boombox")[0] as Control).grab_focus()
	await get_tree().create_timer(0.9).timeout; await shot("v_boombox_garderob")
	(main.menu._list.get_children().filter(func(c: Node) -> bool: return c.get_meta("boom", "") == "Add your own music")[0] as Control).grab_focus()
	b.added.emit("3 new songs in the box."); await get_tree().create_timer(0.4).timeout; await shot("v_boombox_egna")
	main.menu.close()


## Jaktkameran, ett varv nära lådan och tillbaka
func film(b: Boombox) -> void:
	await at(100, 0, 13.0); b.seek(20.0); main.hud._song_left = 5.0
	await secs(4.0)
	var cam := Camera3D.new(); cam.fov = 40.0; add_child(cam); cam.make_current()
	for i in 6 * 30:
		await get_tree().process_frame
		var f := rider.velocity.normalized(); var w := lerpf(-0.7, 0.9, i / 180.0)
		cam.global_position = b.global_position - f * 1.7 * cos(w) + f.cross(Vector3.UP) * 1.7 * sin(w) + Vector3.UP * 0.35; cam.look_at(b.global_position)
	main.cam.make_current()
	await secs(3.0)
