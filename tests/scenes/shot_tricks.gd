extends TestHarness
## De nya tricken i spelet. --shot tricks:grepp, tricks:rail, tricks:snow

var cam: Camera3D
var _off := Vector3.ZERO

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1200, 900)); main.panel.visible = false; main.rivals.visible = false
	cam = Camera3D.new(); main.add_child(cam); cam.fov = 34.0; process_priority = 100
	match part:
		"grepp":
			var dirs := {"rocket": Vector2(0, -1), "dracula": Vector2(0, 1), "truck": Vector2(-1, 0), "crail": Vector2(1, 0), "nuclear": Vector2(-0.7, -0.7), "japan": Vector2(0.7, -0.7), "roast": Vector2(-0.7, 0.7)}
			for n: String in dirs:
				await at(388, -8, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < -414.0, 6)
				button(JOY_BUTTON_RIGHT_SHOULDER, true); right(dirs[n].x, dirs[n].y); await secs(0.62)
				await _snap(n, Vector3(3.6, -0.5, -1.7)); button(JOY_BUTTON_RIGHT_SHOULDER, false); right(0, 0)
		"rail":
			for w: Array in [["nosepress", false, -1.0], ["fiveo", false, 1.0], ["noseslide", true, -1.0], ["tailslide", true, 1.0]]:
				await at(566, 0, 13.0); await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.5)
				if w[1]: trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0)
				for i in 95:
					var g := rider.grind; left(clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1, 1), w[2]); await ticks(1)
				await _snap(w[0], Vector3(2.8, 1.0, -2.6) if not w[1] else Vector3(1.9, 1.1, -3.4))
		"snow":
			for x: float in [1.0, -1.0]:
				await at(60, -6.0 * x, 17.0); button(JOY_BUTTON_RIGHT_SHOULDER, true); left(x); await secs(0.75)
				await _snap("eurocarve" if x > 0 else "layback", Vector3(1.6 * x, 0.9, -4.2)); await _snap("eurocarve2" if x > 0 else "layback2", Vector3(-1.2 * x, 1.3, 4.6))
				button(JOY_BUTTON_RIGHT_SHOULDER, false)
			await at(60, 0, 19.0); button(JOY_BUTTON_RIGHT_SHOULDER, true); left(0, 1); await secs(0.42); await _snap("slash", Vector3(3.4, 1.0, -4.4))


## Kameran följer med tills bilden är tagen
func _snap(n: String, off: Vector3) -> void:
	cam.current = true; main.hud.visible = true; _off = Basis(Vector3.UP, rider.heading) * off
	await get_tree().process_frame; await get_tree().process_frame
	await shot("trick_" + n)
	_off = Vector3.ZERO


func _process(_dt: float) -> void:
	if _off == Vector3.ZERO: return
	var p: Vector3 = main.vis.global_position + Vector3.UP * 0.75
	cam.look_at_from_position(p + _off, p)
