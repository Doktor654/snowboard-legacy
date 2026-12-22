extends TestHarness
## Mäter bildtakten i 1920x1080 utan vsync medan boten åker banan. Kör utan --fixed-fps. fps:punchy mäter en viss look.
const C := preload("res://tests/test_course.gd")
var t: Array[float] = []
var last := 0
var rel: Array[Vector3] = [] ## åkaren sedd från kameran
var wh: Array[String] = []
var cam_low := 99.0
var yaw: Array[float] = []

var foreign := {} ## inmatning som inte kommer från boten: bara antal per sort, aldrig vilken tangent

func _input(e: InputEvent) -> void:
	var k := ""
	if e is InputEventKey: k = "tangentbord"
	elif e is InputEventJoypadButton: k = "padknapp"
	elif e is InputEventJoypadMotion and (e as InputEventJoypadMotion).axis != JOY_AXIS_LEFT_X and (e as InputEventJoypadMotion).axis != JOY_AXIS_LEFT_Y: k = "annan spak"
	if k != "": foreign[k] = foreign.get(k, 0) + 1

func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if last: t.append((now - last) / 1000.0)
	last = now
	if main and main.cam:
		var c: Camera3D = main.cam
		rel.append(c.global_transform.affine_inverse() * main.vis.global_position)
		wh.append("s%d %s" % [int(-main.vis.global_position.z), RiderBody.State.keys()[rider.state] if rider else ""])
		yaw.append(c.global_rotation.y)
		cam_low = minf(cam_low, c.global_position.y - main.field.height(c.global_position.x, c.global_position.z))

func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main.panel.visible = false
	if part != "": main.atmo.set_look(part)
	rider.bailed.connect(func(c: String) -> void: print("  bail: %s s%.1f x%.1f främmande inmatning hittills %s" % [c, -rider.global_position.z, rider.global_position.x, foreign]))
	await secs(2.0)
	t.clear(); rel.clear(); yaw.clear(); wh.clear()
	var bot := RideBot.new(self); bot.way.assign(C.LEFT)
	var gpu := 0.0; var n := 0; var worst_at := {}
	var c0 := 0
	while -rider.global_position.z < 640.0 and t.size() < 60000:
		await bot.drive()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); n += 1
		for i in range(c0, t.size()):
			if t[i] > 14.0: worst_at["%d" % int(-rider.global_position.z)] = snappedf(t[i], 0.1)
		c0 = t.size()
	var s := t.duplicate(); s.sort()
	var sum := 0.0
	for v in s: sum += v
	print("  fps snitt %.0f, median %.1f ms, 99%% %.1f ms, värst %.1f ms, gpu %.1f ms, bilder %d" % [1000.0 * s.size() / sum, s[s.size() / 2], s[int(s.size() * 0.99)], s[-1], gpu / n, s.size()])
	print("  ritanrop %d, trianglar %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	var jit: Array[float] = []; var sp: Array[float] = []
	for i in range(2, mini(rel.size(), t.size())): # andra differensen = ryck, i cm
		jit.append((rel[i] - rel[i - 1] * 2.0 + rel[i - 2]).length() * 100.0)
		sp.append(rad_to_deg(absf(wrapf(yaw[i] - yaw[i - 1], -PI, PI))) / (t[i] / 1000.0))
	var top := range(jit.size()); top.sort_custom(func(a: int, b: int) -> bool: return jit[a] > jit[b])
	print("  störst ryck: ", top.slice(0, 12).map(func(i: int) -> String: return "%s %.1fcm" % [wh[i + 2], jit[i]]))
	jit.sort(); sp.sort()
	print("  ryck: 99%% %.2f cm, värst %.2f cm. kameran vrider högst %.0f grader/s, lägst %.2f m över snön" % [jit[int(jit.size() * 0.99)], jit[-1], sp[int(sp.size() * 0.999)], cam_low])
	print("  främmande inmatning: ", foreign, " anslutna handkontroller: ", Input.get_connected_joypads().size())
	print("  hack över 14 ms: ", worst_at)
