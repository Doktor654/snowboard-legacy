extends TestHarness
## Spelar in lådan som den låter i spelet, utan att något hörs: sh tools/godot.sh --audio-driver Dummy --headless res://tests/shot.tscn -- --shot boomljud
## Skriver shots/boom_<läge>.wav. Mäts sedan med ffmpeg.

func run() -> void:
	Boombox.worn = func() -> bool: return true
	var b: Boombox = main.hud.sound.boombox; var bus := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_db(bus, 0.0)
	var own := OS.get_environment("BOOM_FIL") # en fil utanför spelet: bara den, bara på nära håll
	b.turn(true)
	if own: b.tracks = [{"path": own, "title": "prov", "artist": "", "gain": 0.0}] as Array[Dictionary]; b._play(0)
	else: b._play(b._find("res://assets/music/slask.ogg"))
	while not b._started: await get_tree().process_frame
	if own and b.now.path != own: print("  FEL: %s gick inte att läsa, använd ogg eller mp3" % own); return
	await get_tree().create_timer(0.6).timeout
	var rec := AudioEffectRecord.new(); AudioServer.add_bus_effect(bus, rec)
	var fixed := Camera3D.new(); add_child(fixed)
	for d: float in ([0.0] if own else [0.0, 5.0, 15.0, 30.0, 60.0]):
		get_tree().paused = d > 0.0 # åkaren ska stå still när avståndet mäts
		if d > 0.0: fixed.global_position = b.global_position + Vector3(0, d * 0.2, d); fixed.look_at(b.global_position + Vector3(d * 0.25, 0, 0)); fixed.make_current(); await get_tree().create_timer(0.3).timeout
		else: await at(120, 0, 14.0)
		b.seek(20.0); rec.set_recording_active(true)
		var peak := 0.0; var low := 9.0; var t0 := Time.get_ticks_msec(); var s := 24000 if d == 0.0 else 6000
		while Time.get_ticks_msec() - t0 < s:
			await get_tree().process_frame
			var l := Boombox.loud(0.0); peak = maxf(peak, l); low = minf(low, l)
		rec.set_recording_active(false)
		rec.get_recording().save_to_wav("res://shots/boom_%d.wav" % int(d))
		print("  %2.0f m: bas %.3f till %.3f, fps %d" % [d, low, peak, Engine.get_frames_per_second()])
