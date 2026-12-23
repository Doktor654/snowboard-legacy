extends TestHarness
## Provar platser för huvudmenyn: --shot plats:street eller plats:hill
const T := {"street": [{}, {"s": 150.0, "x": -4.0, "yaw": -6.0}],
	"hill": [{"s": 60.0, "x": -4.0, "yaw": -40.0}, {"s": 60.0, "x": 4.0, "yaw": 35.0}, {"s": 200.0, "x": 6.0, "yaw": -30.0}, {"s": 330.0, "x": 8.0, "yaw": -60.0}, {"s": 3.0, "x": 4.0, "yaw": -30.0}, {"s": 120.0, "x": 12.0, "yaw": -20.0}]}
func before() -> void: main.course_id = part
func run() -> void:
	main.panel.visible = false; main.hud.visible = false; main.vis.visible = false; DisplayServer.window_set_size(Vector2i(1920, 1080))
	var i := 0
	for d: Dictionary in T[part]:
		var st := MenuStage.new(); main.add_child(st); st.setup(main.course, MenuStage.SPOTS[part].merged(d, true)); st.cam.make_current(); main.comic.vis = st.rider
		await secs(0.4); await shot("pl_%s%d" % [part, i]); i += 1; main.comic.vis = main.vis; st.free()
