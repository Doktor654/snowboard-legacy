extends TestHarness
## Radion: pratar bara mellan låtar, aldrig två på en gång, rör inte låtordningen och upprepar sig inte

func run() -> void:
	var snd: Sound = main.hud.sound
	var j: Jukebox = snd.music; var r: Radio = snd.radio; var hud: Hud = main.hud
	var clips: Array = Radio.data().clips
	# klippen
	var bad: Array[String] = []; var total := 0.0
	for l: String in Radio.LANGS:
		Game.data.radio_lang = l
		for c: Dictionary in clips:
			var s: AudioStream = load(Radio.path(c)) if ResourceLoader.exists(Radio.path(c)) else null
			var len_ := s.get_length() if s else 0.0
			total += len_
			if len_ < 4.0 or len_ > 20.0 or absf(len_ - float(c.len[l])) > 0.1 or not Radio.WHO.has(c.who): bad.append(l + "/" + c.id)
	check(clips.size() >= 25 and bad.is_empty(), "%d klipp på två språk, 4-20 s, sammanlagt %.0f s %s" % [clips.size(), total, bad])
	Game.data.radio_lang = "sv"
	# ordningen på låtarna är densamma med och utan radio
	var order := func(radio: float) -> Array:
		Game.data.radio = radio; r.cut(); seed(11); j._queue.clear(); j.now = {}; j.next(); var o := [j.now.path]
		var s := RandomNumberGenerator.new()
		for i in 11:
			seed(1000 + i); r._heard = 999.0; r._played = 90.0; j.finished.emit(); r.cut(); o.append(j.now.path)
		return o
	var a: Array = order.call(0.0); var b: Array = order.call(0.7)
	check(a == b, "samma låtordning med radion av och på")
	# en paus
	r._heard = 999.0; r._played = 90.0; var before := j.now
	j.finished.emit()
	check(r.on and j.now != before and j.stream_paused, "en låt tar slut: radion pratar, nästa låt väntar pausad")
	check(hud._song.visible and hud._song.title.text == "Radio Skavsår 97,4" and hud._song.sub.text == Radio.WHO[r._clip.who], "skylten visar stationen (%s)" % hud._song.sub.text)
	var song := j.now; var said: Array[String] = []; var guard := 0
	while r.on and guard < 5:
		guard += 1; said.append(r._clip.id); r.finished.emit()
	check(not r.on and not r.playing and not j.stream_paused and j.now == song and said.size() in [1, 2, 3], "efteråt spelas samma låt (%s)" % [said])
	check(hud._song.title.text == song.title, "skylten visar låten igen")
	await secs(2.0)
	check(absf(j.volume_db - float(song.gain)) < 0.01, "låten är tillbaka på full styrka (%.1f dB)" % j.volume_db)
	# för tätt, för kort, avstängd
	r._heard = 999.0; r._played = 10.0; j.finished.emit(); check(not r.on, "ingen paus efter en låt som knappt hördes")
	r._heard = 40.0; r._played = 90.0; j.finished.emit(); check(not r.on, "ingen paus efter bara 40 s musik")
	Game.data.radio = 0.0; r._heard = 999.0; r._played = 90.0; j.finished.emit(); check(not r.on and not j.stream_paused, "avstängd radio är tyst"); Game.data.radio = 0.7
	# över introt
	var talk: Array[Dictionary] = [clips.filter(func(c: Dictionary) -> bool: return c.id == "d_mandag")[0]]
	j.next(); r.talk(talk)
	await secs(1.0)
	check(j.stream_paused, "låten väntar medan Ronny börjar")
	await secs(float(talk[0].len.sv) - Radio.LEAD - 0.6)
	check(not j.stream_paused and r.on and absf(j.volume_db - (float(j.now.gain) + Radio.DUCK)) < 0.1, "låten smyger igång dämpad under slutet (%.1f dB)" % j.volume_db)
	# styrkorset hoppar över pratet, inte låten
	song = j.now
	button(JOY_BUTTON_DPAD_RIGHT, true); await secs(0.1); button(JOY_BUTTON_DPAD_RIGHT, false); await secs(0.1)
	check(not r.on and j.now == song, "styrkors höger hoppar över pratet och behåller låten")
	button(JOY_BUTTON_DPAD_RIGHT, true); await secs(0.1); button(JOY_BUTTON_DPAD_RIGHT, false); await secs(0.1)
	check(j.now != song, "nästa tryck byter låt")
	r.talk(talk); j.next(); check(not r.on and not j.stream_paused, "ny låt från menyn tystar radion")
	# upprepningar, banor och låtar över många pauser
	var last := ""; var twice := 0; var soon := 0; var wrong := 0; var story := 0; var seen := {}; var hist: Array[String] = []
	Game.data.radio_recent = []
	for n in 400:
		if n % 40 == 0: Game.data.course = ["hill", "street", "berget"][(n / 40) % 3]; r._course_said = false
		if n % 25 == 0: Game.data.radio_recent = JSON.parse_string(JSON.stringify(Game.data.radio_recent)) # omstart
		var prev: Dictionary = j.songs[n % j.songs.size()] if n % 4 else {"own": true, "path": "x"}
		var p := r.plan(prev)
		if p.is_empty(): wrong += 1
		for c in p:
			if c.id == last: twice += 1
			if c.id in hist.slice(-6) and c.kind != "jingel": soon += 1
			if c.course != "" and c.course != Game.data.course: wrong += 1
			if c.song != "" and c.song != ("own" if prev.has("own") else prev.file): wrong += 1
			if c.after != "" and not c.after in hist: story += 1
			last = c.id; hist.append(c.id); seen[c.id] = true; r.remember(c.id)
	check(twice == 0 and soon == 0, "aldrig samma klipp två gånger i rad, inte ens efter omstart (%d, %d)" % [twice, soon])
	check(wrong == 0 and story == 0, "rätt klipp till bana och låt, Gösta ringer i ordning (%d, %d)" % [wrong, story])
	check(seen.size() == clips.size(), "alla klipp kommer med någon gång (%d av %d)" % [seen.size(), clips.size()])
	# menyn
	Game.data.course = "hill"
	var m: Menu = main.menu
	m.open_pause(); m._settings(); r.cut()
	var row := func(t: String) -> Button: return m._list.get_children().filter(func(x: Button) -> bool: return x.text.begins_with(t + "   "))[0]
	(row.call("Radio language").get_meta("step") as Callable).call(1)
	check(Game.data.radio_lang == "en" and r.on and not j.stream_paused and "/en/" in r.stream.resource_path, "språkraden byter och spelar ett smakprov över musiken")
	for i in 12: (row.call("Radio").get_meta("step") as Callable).call(-1)
	check(Game.data.radio < 0.05 and not r.on and "Off" in (row.call("Radio") as Button).text, "volymen ner till Off stänger av")
	(row.call("Radio").get_meta("step") as Callable).call(1)
	check(r.on and absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Radio")) - linear_to_db(0.07)) < 0.1, "upp igen: egen volym och ett smakprov")
	m.close(); r.cut()
