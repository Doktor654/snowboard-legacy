extends TestHarness
## Fyra krascher, sex bilder var, kameran följer med från sidan.
var cam_: Camera3D
var k_ := 0
func _process(_d: float) -> void:
	if cam_ and main:
		var p: Vector3 = main.vis.global_transform * Vector3(0, 0.5, 0)
		var gy: float = rider.field.height(p.x + 3.4, p.z - 0.8)
		cam_.look_at_from_position(Vector3(p.x + 3.4, maxf(p.y + 0.6, gy + 0.7), p.z - 0.8), p); cam_.make_current()
func seq(n: String, times: Array) -> void:
	rider.do_bail("test")
	var t := 0.0
	for i in times.size():
		await secs(times[i] - t); t = times[i]
		await shot("b_%s%d" % [n, i])
	await until(func() -> bool: return rider.state != RiderBody.State.BAIL, 5.0)
func run() -> void:
	seed(3)
	main.panel.visible = false; main.hud.visible = false
	cam_ = Camera3D.new(); cam_.fov = 46; main.add_child(cam_)
	var T := [0.03, 0.15, 0.32, 0.55, 0.85, 1.3]
	await at(340, 3, 14.0); await secs(0.4); await seq("edge", T)
	await at(340, 3, 16.0); rider.global_position.y += 3.5; rider._go(RiderBody.State.AIR); rider.spin_rate = 6.0; rider.flip_rate = 4.0; await ticks(12); await seq("flip", T)
	await at(340, 3, 4.0); await secs(0.4); await seq("slow", T)
	await at(340, 3, 20.0); rider.global_position.y += 3.0; rider._go(RiderBody.State.AIR); rider.spin_rate = -9.0; await ticks(12); await seq("spin", T)
