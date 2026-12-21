extends TestHarness
## Bildtid i vanlig åkning mot i krasch, och vid själva övergången.
var ms := {"ride": [], "bail": [], "start": []}
var last := 0
var on := false
func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if on and last > 0:
		var k := "ride"
		if rider.state == RiderBody.State.BAIL: k = "start" if rider.ragdoll.time < 0.03 else "bail"
		ms[k].append((now - last) / 1000.0)
	last = now
func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	await secs(1.0)
	for i in 10:
		on = false; await at(330 + i * 6, 3, 9.0 + i * 1.4); await secs(0.3); on = true
		await secs(0.8); rider.do_bail("test"); await secs(2.6)
	for k: String in ms:
		var a: Array = ms[k]; a.sort()
		print("  %s: %d bilder, median %.1f ms, 99%% %.1f ms, värst %.1f ms" % [k, a.size(), a[a.size() / 2], a[int(a.size() * 0.99)], a[-1]])
