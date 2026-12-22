extends TestHarness
## Vad graffitin kostar vid högsta nivån: --shot graftid

func run() -> void:
	main.panel.visible = false; DisplayServer.window_set_size(Vector2i(1920, 1080)); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for on: bool in [false, true, false, true]:
		main.graffiti.enable(on); await at(60, 0, 18.0)
		var t: TrickTracker = main.session.tracker
		var ms: Array[float] = []; var last := Time.get_ticks_usec(); var most := 0
		for i in 900:
			if i % 60 == 0:
				t.reset_run()
				for k in 9: t._add({"kind": "air", "name": "T%d" % k, "points": 400.0, "kicker": "", "switch": false, "to_switch": false, "spin": 360, "grabs": {}, "tweaked": {}})
				t.combo_left = 9.0
			await RenderingServer.frame_post_draw
			var n := Time.get_ticks_usec(); ms.append((n - last) / 1000.0); last = n; most = maxi(most, main.graffiti.bits.size())
		var s := ms.slice(5); s.sort()
		print("  färg %s: median %.1f ms, 99%% %.1f, värst %.1f, som mest %d bitar" % [on, s[s.size() / 2], s[int(s.size() * 0.99)], s[-1], most])
