extends TestHarness
## Bilder på banväljaren, och tiden det tar att bygga gatan: --shot byt

func before() -> void:
	if part == "gata": main.course_id = "street"

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1280, 720))
	await secs(0.5); await shot("byt_a" + part)
	main.menu.front.open(); main.menu.front.show_pick(); await get_tree().create_timer(1.0).timeout; await shot("byt_b" + part)
	if part == "": return
	get_tree().paused = false
	var t := Time.get_ticks_msec()
	var m: Node3D = load("res://scenes/main.tscn").instantiate(); m.course_id = "street"
	main.free(); add_child(m); main = m
	print("  bygga om till gatan: %d ms" % (Time.get_ticks_msec() - t))
	await get_tree().create_timer(0.5).timeout; await shot("byt_c")
