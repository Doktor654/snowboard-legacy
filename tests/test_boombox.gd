extends TestHarness
## Boomboxen: låtarna kommer ur lådan, spelets musik och radion tiger, egna filer kopieras och inget skrivs över.
## Inga fönster öppnas: filväljaren och Utforskaren är utbytta, och mappen ligger i datorns temp.

var speaker := false
var opened: Array[String] = []
var from := ""

func before() -> void:
	Boombox._kept = {}
	from = OS.get_temp_dir().path_join("snowboard_boom_from"); Boombox.folder = OS.get_temp_dir().path_join("snowboard_boom_box")
	clean()
	DirAccess.make_dir_recursive_absolute(from)
	if not Looks.ITEMS.has("back"): # sakerna på ryggen finns inte än i den här versionen
		Boombox.worn = func() -> bool: return speaker
		BoomRows.tab = "board"
	Boombox.explorer = func(d: String) -> Error: opened.append(d); return OK

func clean() -> void:
	for d: String in [from, Boombox.folder]:
		if DirAccess.dir_exists_absolute(d):
			for f in DirAccess.get_files_at(d): DirAccess.remove_absolute(d.path_join(f))
			DirAccess.remove_absolute(d)

func wear(yes: bool) -> void:
	speaker = yes
	if Looks.ITEMS.has("back"):
		var all: Array = Looks.ITEMS.back
		for i in all.size():
			if (all[i].get("mesh", "") == "speaker") == yes: Game.data.look.back = i; break

func tone(name_: String, hz: float, s := 1.5) -> String:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = 22050; var b := PackedByteArray(); b.resize(int(s * 22050) * 2)
	for i in b.size() / 2: b.encode_s16(i * 2, int(9000 * sin(TAU * hz * i / 22050.0)))
	w.data = b; w.save_to_wav(from.path_join(name_)); return from.path_join(name_)

func text(name_: String, t: String) -> String:
	var f := FileAccess.open(from.path_join(name_), FileAccess.WRITE); f.store_string(t); f.close(); return from.path_join(name_)

## Väntar i riktig tid, låtarna läses i en egen tråd
func ready_(b: Boombox) -> void:
	for i in 400:
		if b._started and b.playing: return
		OS.delay_msec(5); await get_tree().process_frame

func players() -> int:
	var j: Jukebox = main.hud.sound.music; var b: Boombox = main.hud.sound.boombox
	return int(j.playing and not j.stream_paused) + int(b.playing) + int(main.hud.sound.radio.playing)

func run() -> void:
	var snd: Sound = main.hud.sound; var b: Boombox = snd.boombox; var j: Jukebox = snd.music; var hud: Hud = main.hud; var m: Menu = main.menu
	# utan högtalare
	wear(false); b.turn(true)
	check(not Boombox.is_on() and players() == 1, "utan högtalare på ryggen går den inte igång")
	# på: spelets låtar finns där från början
	wear(true); b.turn(true); var song := j.now
	check(b.tracks.size() == Boombox.only().size() + Jukebox.known().size() and b.now.path.begins_with("res://"), "tom mapp: spelets egna låtar är redan i lådan (%d)" % b.tracks.size())
	await ready_(b); await secs(1.0)
	check(b.playing and j.stream_paused and players() == 1 and b.bus == "Boombox", "på: bara lådan låter")
	check(AudioServer.get_bus_send(AudioServer.get_bus_index("Boombox")) == "Music", "lådan följer musikens volym")
	check(hud._song.visible and hud._song.title.text == b.now.title and hud._song.sub.text == Boombox.byline(b.now), "skylten visar låten (%s)" % hud._song.title.text)
	var v: RiderVisual = main.vis; var chest := v.skel.global_transform * v.skel.get_bone_global_pose(v.skel.find_bone("chest")).origin
	check(b.global_position.distance_to(chest) < 0.45, "ljudet sitter på ryggen (%.2f m från bröstbenet)" % b.global_position.distance_to(chest))
	await at(200, 0, 14.0); await secs(1.0)
	chest = v.skel.global_transform * v.skel.get_bone_global_pose(v.skel.find_bone("chest")).origin
	check(b.global_position.distance_to(chest) < 0.8, "och följer med i åket")
	# låtarna som bara finns i lådan
	var here := Boombox.only().map(func(t: Dictionary) -> String: return t.path)
	check(j.songs.all(func(t: Dictionary) -> bool: return not t.path in here) and b.tracks.slice(0, here.size()).map(func(t: Dictionary) -> String: return t.path) == here, "lådans egna låtar kommer först i lådan och aldrig i spelets musik (%d)" % here.size())
	for t in Boombox.only():
		var s := Jukebox.open(t.path); check(s != null and s.get_length() > 90.0 and t.title and t.artist and FileAccess.get_file_as_string("res://CREDITS.md").contains(t.title), "%s går att spela, har band och står i CREDITS" % t.title)
	# radion och spelets jukebox tiger
	snd.radio._heard = 999.0; snd.radio._played = 99.0; j.finished.emit(); snd.radio.taste(true); await get_tree().process_frame
	check(not snd.radio.on and j.stream_paused and players() == 1, "radion och spelets nästa låt håller tyst")
	check(hud._song.title.text == b.now.title, "och skylten fortsätter visa lådans låt")
	# styrkorset
	song = j.now; var was: String = b.now.path
	button(JOY_BUTTON_DPAD_RIGHT, true); await secs(0.1); button(JOY_BUTTON_DPAD_RIGHT, false); await ready_(b); await get_tree().process_frame
	check(b.now.path != was and j.now == song and hud._song.title.text == b.now.title and players() == 1, "styrkors höger byter låt i lådan, inte i spelet")
	was = b.now.path; b.finished.emit(); await ready_(b)
	check(b.now.path != was and players() == 1, "nästa börjar när en tar slut")
	# egna filer
	var t1 := tone("Räkan - Hal väg.wav", 220); var t2 := tone("Bara brum.wav", 110); var sum := FileAccess.get_md5(t1)
	check(b.take([t1, t2, text("fusk.mp3", "<html>inte en låt alls</html>"), text("lista.txt", "hej hej hej hej")]) == "2 new songs in the box. 2 didn't fit.", "två låtar in, två filer som inte är låtar nekas")
	check(FileAccess.get_md5(t1) == sum and DirAccess.get_files_at(from).size() == 4, "originalen ligger kvar orörda")
	check(b.tracks[0].has("own") and b.tracks[1].has("own") and not b.tracks[2].has("own") and b.now.has("own"), "egna låtar först, och den nya spelas direkt")
	await ready_(b); check(b.playing and players() == 1, "en egen låt går att spela (%s)" % b.now.title)
	check(b.take([t1]) == "Already in there." and DirAccess.get_files_at(Boombox.folder).size() == 2, "samma fil en gång till blir ingen kopia")
	sum = FileAccess.get_md5(Boombox.folder.path_join("Bara brum.wav")); tone("Bara brum.wav", 330)
	b.take([t2])
	check(FileAccess.get_md5(Boombox.folder.path_join("Bara brum.wav")) == sum and FileAccess.file_exists(Boombox.folder.path_join("Bara brum (2).wav")), "en annan låt med samma namn skriver inte över")
	tone("Aaa.wav", 440); DirAccess.copy_absolute(from.path_join("Aaa.wav"), Boombox.folder.path_join("Aaa.wav")); b.next()
	check(b.own_count() == 4, "filer som läggs dit för hand kommer med utan omstart")
	# trasiga filer
	for f: Array in [["Trasig.mp3", "ID3"], ["Trasig.ogg", "OggS"], ["Trasig.wav", "RIFFxxxxWAVEfmt "]]:
		text(f[0], f[1] + "skräp".repeat(400)); DirAccess.copy_absolute(from.path_join(f[0]), Boombox.folder.path_join(f[0]))
	b.refresh(); var heard := {}
	for i in b.tracks.size() * 2:
		b.next(); await ready_(b); heard[b.now.title] = true
	check(heard.size() == 4 + Boombox.only().size() + Jukebox.known().size() and not heard.has("Trasig") and players() == 1, "trasiga filer hoppas över utan krasch (%s)" % [heard.keys()])
	# banbyte: en ny Sound tar över där den gamla slutade
	b._play(b._find("res://assets/music/slask.ogg")); await ready_(b); b.seek(31.0); await get_tree().create_timer(0.3).timeout
	was = b.now.path; var pos := b.get_playback_position(); b._keep()
	var other := Sound.new(); add_child(other); b.stop()
	for i in 200:
		if other.boombox.playing: break
		OS.delay_msec(5); await get_tree().process_frame
	check(other.boombox.now.path == was and absf(other.boombox.get_playback_position() - pos) < 1.0 and other.music.stream_paused and pos > 30.0, "efter ett banbyte fortsätter låten där den var (%.1f s)" % pos)
	other.free(); await get_tree().process_frame
	# av igen
	b._play(0); await ready_(b)
	b.turn(false)
	check(not b.playing and not j.stream_paused and j.volume_db < float(j.now.gain) - 20.0, "av: spelets musik börjar tyst")
	await secs(2.2)
	check(absf(j.volume_db - float(j.now.gain)) < 0.01 and players() == 1 and hud._song.title.text == j.now.title, "och är tillbaka på full styrka")
	b.turn(true); await ready_(b); wear(false); await secs(2.2)
	check(not Boombox.is_on() and not b.playing and not j.stream_paused and players() == 1, "högtalaren tas av: samma sak")
	await rows(m, b)
	clean()

func rows(m: Menu, b: Boombox) -> void:
	var back := range(Looks.TABS.size()).filter(func(i: int) -> bool: return BoomRows.tab in Looks.TABS[i][1])[0] as int
	var names := func() -> Array: return m._list.get_children().filter(func(c: Node) -> bool: return c.has_meta("boom")).map(func(c: Node) -> String: return c.get_meta("boom"))
	m.open_pause(); m.front.visit("locker")
	for i in 300:
		if not m.front.busy and m._sub == "locker": break
		await get_tree().process_frame
	m._locker_tab(back)
	check(names.call().is_empty(), "inga boomboxrader utan högtalare")
	wear(true); m._refresh.call()
	check(names.call() == ["Boombox", "Add your own music", "Open music folder"] and (m._list.get_child(1) as Control).has_focus(), "raderna dyker upp och markeringen står kvar")
	var row: Button = m._list.get_children().filter(func(c: Node) -> bool: return c.get_meta("boom", "") == "Boombox")[0]
	row.grab_focus(); row.pressed.emit(); await ready_(b); await get_tree().create_timer(0.6).timeout
	check(Boombox.is_on() and "On" in row.text and players() == 1, "A slår på den, även i pausen")
	var c := m.front.stage.rider.skel
	check(b.global_position.distance_to(c.global_position) < 2.5, "i garderoben låter det från åkaren där")
	var picked: Array[Callable] = []; var old := Boombox.chooser
	Boombox.chooser = func(done: Callable) -> Error: picked.append(done); return OK
	b.choose(); b.choose()
	check(picked.size() == 1 and b.choosing, "filväljaren öppnas en gång")
	var where := get_viewport().gui_get_focus_owner()
	button(JOY_BUTTON_DPAD_DOWN, true); await get_tree().create_timer(0.1).timeout; button(JOY_BUTTON_DPAD_DOWN, false); await get_tree().create_timer(0.1).timeout
	check(get_viewport().gui_get_focus_owner() == where, "handkontrollen bläddrar inte bakom filväljaren")
	picked[0].call(PackedStringArray([tone("Ny.wav", 200)]))
	check(not b.choosing and b.now.title == "Ny" and "1 new song" in m._name.sub.text, "den valda låten kopieras och spelas (%s)" % m._name.sub.text)
	button(JOY_BUTTON_DPAD_DOWN, true); await get_tree().create_timer(0.1).timeout; button(JOY_BUTTON_DPAD_DOWN, false); await get_tree().create_timer(0.1).timeout
	check(get_viewport().gui_get_focus_owner() != where, "och kontrollen fungerar igen")
	b.choose(); picked[1].call(PackedStringArray()); check(not b.choosing, "avbryt gör ingenting")
	Boombox.chooser = func(_d: Callable) -> Error: return ERR_UNAVAILABLE
	opened.clear(); b.choose(); check(opened == [Boombox.folder] and not b.choosing, "utan filväljare öppnas mappen i stället")
	Boombox.chooser = old
	row.pressed.emit(); check(not Boombox.is_on() and "Off" in row.text, "A igen slår av den")
	wear(false); m._refresh.call(); check(names.call().is_empty(), "raderna försvinner med högtalaren")
	m.close()
