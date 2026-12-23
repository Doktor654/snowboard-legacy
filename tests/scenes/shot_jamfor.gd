extends TestHarness
## Samma stillbilder varje gång, för att jämföra före och efter en optimering. jamfor:hill, jamfor:street. JMF=mapp i shots/

func before() -> void:
	if OS.get_environment("Q") != "": Game.data.quality = int(OS.get_environment("Q"))
	main.course_id = part
	seed(5)

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080)); main.panel.visible = false; main.hud.visible = false
	var tag := OS.get_environment("JMF")
	for f: Node in main.find_children("*", "GPUParticles3D", true, false): f.visible = false
	for s: float in ([14, 60, 125, 165, 230, 300, 375, 440, 500] if part != "berget" else [20, 80, 125, 440, 640, 840, 930, 1010, 1190]):
		seed(5)
		await at(s, 0.0, 4.0); await secs(0.4); get_tree().paused = true; process_mode = PROCESS_MODE_ALWAYS
		await get_tree().process_frame; await get_tree().process_frame
		await shot("jmf_%s_%s_%d" % [tag, part, s]); get_tree().paused = false
