extends TestHarness
## Tid på dygnet: --shot dygn:hill_night, dygn:berget_sunset ... Samma platser varje gång.

func before() -> void:
	main.course_id = part.get_slice("_", 0); Game.data.hours = {main.course_id: part.get_slice("_", 1)}


func run() -> void:
	DisplayServer.window_set_size(Vector2i(1600, 900))
	Game.data.quality = 2; main.atmo.set_quality(2)
	if part.ends_with("_lampa"): Game.data.lamp = true; main.lamp.fit()
	main.panel.visible = false; main.hud.visible = false; main.menu.visible = false
	var f: SnowField = main.field
	for q: Array in {"hill": [["a", 640.0, 2.0, 20.0, 0.3], ["b", 330.0, 0.0, 18.0, 0.35]], "berget": [["a", 1100.0, 0.0, 16.0, 0.3], ["b", 300.0, 0.0, 16.0, 0.3]]}[main.course_id]:
		await at(q[1], f.center(q[1]) + q[2], q[3]); left(q[4]); await secs(1.1)
		await shot("dygn_%s_%s" % [part, q[0]]); neutral()
