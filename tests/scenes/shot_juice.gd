extends TestHarness
## Tyngden i kameran, samma åk varje gång. juice:0 = Off, 1 = Normal, 2 = Max, juice:stor+2 = bara det största hoppet.
## Film: sh tools/godot.sh --audio-driver Dummy --resolution 1280x720 --write-movie ut.avi --fixed-fps 30 res://tests/shot.tscn -- --shot juice:1

func before() -> void:
	main.course_id = "hill"
	Game.data.goofy = true
	Game.data.juice = int(part.get_slice("+", 1) if "+" in part else part)


func run() -> void:
	main.panel.visible = false; main.hud.visible = false; main.menu.visible = false
	rider.landed.connect(func(q: int, i: float) -> void: print("  bild %d landar s%.1f q%d %.1f m/s luft %.2f" % [Engine.get_process_frames(), -rider.global_position.z, q, i, rider.air_time]))
	rider.bailed.connect(func(c: String) -> void: print("  BAIL ", c))
	if not "+" in part:
		await _mark("litet hopp"); await _small()
	await _mark("största hoppet"); await _big()
	if not "+" in part:
		await _mark("djup carve"); await _carve()
		await _mark("ladda och poppa"); await _pop()
	print("  slut %s bild %d" % [rider.global_position, Engine.get_process_frames()])
	neutral()


func _mark(n: String) -> void:
	neutral(); await get_tree().process_frame
	print("  ", n, " bild ", Engine.get_process_frames())


func _small() -> void:
	var k: SnowField.Kicker = main.course.kicker_by_id.warm
	await at(k.lip - 13.0, k.x, 12.0)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2.0)
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3.0); await secs(0.9)


func _big() -> void:
	var k: SnowField.Kicker = main.course.kicker_by_id.big
	print("  kicker s%.0f läpp %.0f höjd %.1f" % [k.s0, k.lip, k.height])
	await at(k.lip - 24.0, k.x, 25.0); await secs(0.1)
	await until(func() -> bool: return rider.state == RiderBody.State.AIR, 2.0); await secs(0.2)
	left(1.0); await secs(0.35); left(0); right(-1, 0); await secs(0.6); right(0)
	await until(func() -> bool: return rider.state != RiderBody.State.AIR, 4.0); await secs(1.1)


func _carve() -> void:
	await at(322, 9, 19.0); await secs(0.1); button(JOY_BUTTON_RIGHT_SHOULDER, true)
	left(-1.0); await secs(0.95); left(1.0); await secs(1.75)
	button(JOY_BUTTON_RIGHT_SHOULDER, false)


func _pop() -> void:
	await at(206, 14, 14.0); await secs(0.3)
	button(JOY_BUTTON_A, true); await secs(0.8); button(JOY_BUTTON_A, false); await secs(0.2)
	await until(func() -> bool: return rider.state == RiderBody.State.GROUND, 3.0); await secs(0.8)
