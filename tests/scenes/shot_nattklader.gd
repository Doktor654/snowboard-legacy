extends TestHarness
## Kläderna i spelet, i nattens ljus: --shot nattklader:a eller :b. Nära utan egen kamera i spelet, och sedan spelkameran.
const L := {
	"a": [{"pants": 9, "pantsfit": 1, "under": 7, "jacket": 6}, {"pants": 7, "pantsfit": 1, "jacket": 6, "under": 13, "hat": 7, "goggles": 2, "board": 5}, {"pants": 10, "pantsfit": 0, "jacket": 0, "hat": 3, "buff": 1, "board": 2}],
	"b": [{"pants": 6, "pantsfit": 1, "jacket": 6, "under": 1, "boxers": 2, "hat": 5, "goggles": 2, "board": 9}, {"pants": 0, "pantsfit": 1, "jacket": 4, "hat": 1, "board": 3}, {"pants": 11, "pantsfit": 0, "jacket": 1, "buff": 2, "hat": 10, "board": 7}]}

func before() -> void:
	main.course_id = "street"

func run() -> void:
	main.panel.visible = false; main.hud.visible = false; DisplayServer.window_set_size(Vector2i(1280, 900))
	var i := 0
	for d: Dictionary in L[part]:
		main.vis.apply_look(Looks.DEFAULT.merged(d, true))
		for v in 2:
			await at(150, -1.5, 7); await secs(0.5)
			var c := Camera3D.new(); add_child(c); c.fov = 30; c.far = 2000
			var p: Vector3 = main.rider.global_position + Vector3(0, 0.85, 0)
			c.look_at_from_position(p + (Vector3(3.6, 0.5, -2.4) if v == 0 else Vector3(-3.0, 0.5, 3.2)), p); c.make_current()
			await get_tree().process_frame; await get_tree().process_frame; await shot("nk_%s%d%d" % [part, i, v]); c.queue_free(); main.cam.make_current()
		i += 1
	await at(168, -3, 11); await secs(0.5); await shot("nk_spel_" + part)
