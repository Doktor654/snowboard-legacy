extends TestHarness
## Låtarna: alla går att spela, blandas utan upprepning, visas på skylten och hoppas med styrkorset

func run() -> void:
	var j: Jukebox = main.hud.sound.music
	var known := Jukebox.known()
	var bad: Array[String] = []; var credits := FileAccess.get_file_as_string("res://CREDITS.md")
	for s in known:
		var st := j._open(s.path)
		var l := st.get_length() if st else 0.0
		print("    %-24s %6.1f s  %5.1f dB" % [s.title, l, s.gain])
		if l < 60.0: bad.append(s.title)
		if s.artist != "Snowboard Legacy" and not (credits.contains('"%s" by %s, %s, licensed under [%s]' % [s.title, s.artist, s.url, s.license]) and s.license.begins_with("CC BY ") and s.gain <= 0.0): bad.append("CREDITS " + s.title)
	check(known.size() >= 14 and bad.is_empty(), "%d låtar går att spela och står i CREDITS %s" % [known.size(), bad])
	check(j.playing and j.now.has("title"), "musiken startar (%s)" % j.now.get("title"))
	j._queue.clear()
	var last := j.now; var twice := 0; var seen := {}
	for i in j.songs.size() * 3:
		j.next()
		if j.now == last: twice += 1
		last = j.now; seen[j.now.path] = seen.get(j.now.path, 0) + 1
	check(twice == 0, "aldrig samma låt två gånger i rad")
	check(seen.size() == j.songs.size() and seen.values().min() == 3 and seen.values().max() == 3, "alla spelas lika ofta")
	j.finished.emit()
	check(j.now != last, "nästa låt börjar när en tar slut")
	var hud: Hud = main.hud
	check(hud._song.visible and hud._song.title.text == j.now.title and hud._song.sub.text == j.now.artist, "skylten visar titel och artist")
	last = j.now
	button(JOY_BUTTON_DPAD_RIGHT, true); await secs(0.1); button(JOY_BUTTON_DPAD_RIGHT, false); await secs(0.1)
	check(j.now != last, "styrkors höger byter låt")
	last = j.now
	await secs(5.2)
	check(not hud._song.visible and j.now == last, "skylten försvinner och låten fortsätter")
	var m: Menu = main.menu
	m.open_pause(); await get_tree().process_frame; await get_tree().process_frame
	button(JOY_BUTTON_DPAD_RIGHT, true); await get_tree().create_timer(0.1).timeout; button(JOY_BUTTON_DPAD_RIGHT, false); await get_tree().create_timer(0.1).timeout
	check(j.now == last, "styrkorset byter inte låt i menyn")
	m._settings(); m._songs()
	check((m._page.get_child(0).get_child(1) as GridContainer).get_child_count() >= known.size() * 3, "låtlistan visar alla låtar")
	m.close()
