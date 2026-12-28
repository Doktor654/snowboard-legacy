extends TestHarness
## De nya tricken i spelet. --shot tricks:grepp, tricks:rail, tricks:snow, och i steg: tricks:flip, tricks:over, tricks:ut

var cam: Camera3D
var _off := Vector3.ZERO

func run() -> void:
	DisplayServer.window_set_size(Vector2i(1200, 900)); main.panel.visible = false; main.rivals.visible = false
	cam = Camera3D.new(); main.add_child(cam); cam.fov = 34.0; process_priority = 100
	main.session.tracker.trick_landed.connect(func(t: Dictionary) -> void: print("  landade: ", t.name))
	match part:
		"flip":
			for w: Array in [["rodeo", Vector2(-0.75, 0.75), 3.6], ["misty", Vector2(0.75, -0.75), 3.6], ["mctwist", Vector2(0.75, -0.75), 7.4]]:
				await at(stora.s0 - 14.0, stora.x, 22.0); button(JOY_BUTTON_A, true); await until(func() -> bool: return rider.global_position.z < 5.0 - stora.lip or rider.state == RiderBody.State.AIR, 6); button(JOY_BUTTON_A, false)
				await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2); left(w[1].x, w[1].y); print("  ", w[0])
				for i in 5:
					for k in 26:
						await ticks(1)
						if absf(rider.spin) > w[2]: left(0)
					await _one("%s_%d" % [w[0], i + 1], Vector3(4.6, 0.3, -1.6))
				left(0); await _land()
			await _kick(0.0); print("  shifty"); await _one("shifty_1", Vector3(4.4, 1.0, -3.0))
			left(-1); await until(func() -> bool: return absf(rider.spin) > 0.85, 1.0); await _one("shifty_2", Vector3(4.4, 1.0, -3.0))
			left(1); await until(func() -> bool: return absf(rider.spin) < 0.6 and rider.spin_rate < 0.0, 1.0); left(-0.6); await ticks(8); left(0); await _one("shifty_3", Vector3(4.4, 1.0, -3.0)); await _land()
			var hit := rider.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-15.6, rider.field.height(-15.6, -245.5) + 6.0, -245.5), Vector3(-15.6, rider.field.height(-15.6, -245.5) - 1.0, -245.5), 2))
			await at(240, -15.6, 10.0); rider.global_position = (hit.position as Vector3) + Vector3(0, 0.95, 2.6); rider._take_off(Vector3(0, -0.8, -9.0)); rider.air_time = 0.2; print("  bonk")
			await secs(0.1); await _one("bonk_1", Vector3(4.6, 0.7, -3.0)); await until(func() -> bool: return rider.velocity.y > 1.0, 1.0); await _one("bonk_2", Vector3(4.6, 0.7, -3.0)); await secs(0.18); await _one("bonk_3", Vector3(4.6, 0.7, -3.0)); await _land()
		"over": # bakänden över räcket
			for w: Array in [["lipslide", 0.0], ["noseblunt", -1.0], ["bluntslide", 1.0]]:
				var r: GrindRail = main.course.rail_by_id["rust2"]
				rider.place(Vector3(6.0, 0, -300.0), 0.0); rider.waiting = false; rider.global_position = r.at(1.0) + Vector3(-0.5, 0.25, 0); rider.velocity = Vector3(1.6, -0.5, -12.0)
				rider._take_off(rider.velocity); rider.air_yaw = PI * 0.5; rider.cur_q = rider._air_q(); rider.air_time = 0.3; print("  ", w[0])
				await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 0.5); await _ride(0.4, w[1]); await _one(w[0], Vector3(1.9, 1.1, -3.4)); await _ride(9.0, 0.0); await _land()
			await at(langa - 12.0, 0, 13.0); await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.5); await _ride(0.3, 0.0); trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0); await _ride(0.5, 0.0); await _one("boardslide", Vector3(1.9, 1.1, -3.4))
		"ut":
			for w: Array in [["ut270", 1.0], ["pretzel", -1.0]]:
				await at(langa - 12.0, 0, 13.0); await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.5); print("  ", w[0])
				trig(JOY_AXIS_TRIGGER_RIGHT, 1); await ticks(4); trig(JOY_AXIS_TRIGGER_RIGHT, 0); await _ride(0.5, 0.0); await _one(w[0] + "_1", Vector3(2.6, 1.2, -4.0))
				button(JOY_BUTTON_A, true); await _ride(0.4, 0.0); button(JOY_BUTTON_A, false); left(w[1])
				for i in 3: await secs(0.12); await _one("%s_%d" % [w[0], i + 2], Vector3(2.6, 1.2, -4.0))
				left(0); await _land()
			var r: GrindRail = main.course.rail_by_id["long"]
			await at(langa - 12.0, 0, 13.0); button(JOY_BUTTON_A, true); await until(func() -> bool: return rider.global_position.z < r.points[0].z + 2.2 or rider.state != RiderBody.State.GROUND, 4.0); button(JOY_BUTTON_A, false); print("  in270")
			trig(JOY_AXIS_TRIGGER_RIGHT, 1); left(1); await secs(0.2); await _one("in270_1", Vector3(2.6, 1.2, -4.0)); await secs(0.13); left(0); await secs(0.1); await _one("in270_2", Vector3(2.6, 1.2, -4.0)); await secs(0.2); await _one("in270_3", Vector3(2.6, 1.2, -4.0))
			await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 1.0); trig(JOY_AXIS_TRIGGER_RIGHT, 0); await _ride(0.25, 0.0); await _one("in270_4", Vector3(2.6, 1.2, -4.0))
		"grepp":
			var dirs := {"rocket": Vector2(0, -1), "dracula": Vector2(0, 1), "truck": Vector2(-1, 0), "crail": Vector2(1, 0), "nuclear": Vector2(-0.7, -0.7), "japan": Vector2(0.7, -0.7), "roast": Vector2(-0.7, 0.7)}
			for n: String in dirs:
				await at(stora.s0 - 14.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
				button(JOY_BUTTON_RIGHT_SHOULDER, true); right(dirs[n].x, dirs[n].y); await secs(0.62)
				await _snap(n, Vector3(3.6, -0.5, -1.7)); button(JOY_BUTTON_RIGHT_SHOULDER, false); right(0, 0)
		"rail":
			for w: Array in [["nosepress", false, -1.0], ["fiveo", false, 1.0], ["noseslide", true, -1.0], ["tailslide", true, 1.0]]:
				await at(langa - 12.0, 0, 13.0); await until(func() -> bool: return rider.state == RiderBody.State.GRIND, 2.5)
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


func _kick(up: float) -> void:
	await at(stora.s0 - 14.0, stora.x, 19.0); await until(func() -> bool: return rider.state == RiderBody.State.AIR and rider.global_position.z < 2.0 - stora.lip, 6)
	if up > 0.0: rider.velocity.y = up


func _ride(time: float, y: float) -> void:
	var n := 0
	while rider.state == RiderBody.State.GRIND and n < time * 120:
		n += 1; var g := rider.grind; left(clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1, 1), y); await ticks(1)
	left(0)


func _land() -> void:
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4); await secs(0.3)


## Som _snap men alltid från samma håll, även när åkaren snurrar
func _one(n: String, off: Vector3) -> void:
	cam.current = true; main.hud.visible = false; _off = off
	await get_tree().process_frame; await shot("trick_" + n); _off = Vector3.ZERO


## Kameran följer med tills bilden är tagen
func _snap(n: String, off: Vector3) -> void:
	cam.current = true; main.hud.visible = false; _off = Basis(Vector3.UP, rider.heading) * off
	await get_tree().process_frame; await get_tree().process_frame
	await shot("trick_" + n)
	_off = Vector3.ZERO


func _process(_dt: float) -> void:
	if _off == Vector3.ZERO: return
	var sk: Skeleton3D = main.vis.skel # mitt emellan huvudet och brädan, även upp och ner
	var p: Vector3 = (main.vis.global_position + sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin) * 0.5
	cam.look_at_from_position(p + _off, p)
