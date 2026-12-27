class_name Boombox
extends AudioStreamPlayer3D
## Högtalaren på ryggen. Är den på tystnar spelets musik och radion, och låtarna kommer ur lådan i stället:
## först spelarens egna i mappen boombox, sedan de som bara finns i lådan (data/boombox.json), sist spelets vanliga.

signal changed ## på eller av
signal song(track: Dictionary)
signal added(text: String) ## nya låtar, eller varför det inte blev några

const EXT: Array[String] = ["mp3", "ogg", "wav"]
const FADE_OUT := 0.35
const FADE_IN := 1.8
const LOW := -45.0
const ON_BACK := Vector3(-0.20, 1.20, 0.0) ## lådans mitt i vilans rum: åkaren tittar längs +x
## Lådans klang: varm och lite trång, bas som dunsar, ingen vass diskant. dB för 31, 62, 125 ... 16k Hz
const TONE := [-14.0, 2.0, 5.5, 3.0, 0.5, 0.5, 2.2, 1.2, -4.0, -14.0]

## Sitter det en högtalare på ryggen? Det enda som behöver veta hur sakerna på ryggen ser ut.
static var worn := func() -> bool:
	var all: Array = Looks.ITEMS.get("back", [])
	var i := int(Game.data.look.get("back", 0))
	return i >= 0 and i < all.size() and all[i].get("mesh", "") == "speaker"
static var folder := "" ## tom = bredvid mappen music. Tester har en egen.
## Fönster utanför spelet går genom de här två. I tester öppnas ingenting.
static var chooser := func(done: Callable) -> Error:
	if Game.testing or not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE): return ERR_UNAVAILABLE
	return DisplayServer.file_dialog_show("Songs for the boombox", OS.get_system_dir(OS.SYSTEM_DIR_MUSIC), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILES, ["*.mp3,*.ogg,*.wav;Songs"], func(ok: bool, paths: PackedStringArray, _filter: int) -> void: done.call(paths if ok else PackedStringArray()))
static var explorer := func(dir: String) -> Error: return ERR_UNAVAILABLE if Game.testing else OS.shell_show_in_file_manager(dir, true)
static var _only: Array[Dictionary] = []
static var _kept := {} ## låt och plats i den, så att den fortsätter efter ett banbyte
static var _bass: AudioEffectSpectrumAnalyzerInstance

var now := {}
var tracks: Array[Dictionary] = []
var bodies: Array[Callable] = [] ## ger åkaren som bär lådan, den första som finns gäller
var choosing := false ## filväljaren är uppe
var _music: Jukebox
var _radio: Radio
var _fade := 0.0 ## 0 = spelets musik hörs, 1 = tyst
var _cache := {} ## sökväg -> AudioStream eller null
var _task := -1
var _job := []
var _started := false
var _fails := 0


static func is_on() -> bool:
	return Game.data.boom_on


static func dir() -> String:
	if folder: return folder
	return "" if Game.testing else Sound.music_dir().get_base_dir().path_join("boombox")


## Egen buss med lådans klang, in i musikbussen: samma volym som musiken
static func build_bus() -> void:
	if AudioServer.get_bus_index("Boombox") < 0:
		var i := AudioServer.bus_count
		AudioServer.add_bus(); AudioServer.set_bus_name(i, "Boombox"); AudioServer.set_bus_send(i, "Music")
		var narrow := AudioEffectStereoEnhance.new(); narrow.pan_pullout = 0.4 # två koner i samma låda
		var tone := AudioEffectEQ10.new()
		for b in TONE.size(): tone.set_band_gain_db(b, TONE[b])
		var warm := AudioEffectDistortion.new(); warm.mode = AudioEffectDistortion.MODE_ATAN; warm.drive = 0.06; warm.pre_gain = -2.0; warm.post_gain = 0.0
		var press := AudioEffectCompressor.new(); press.threshold = -20.0; press.ratio = 3.0; press.attack_us = 18000.0; press.release_ms = 170.0; press.gain = 7.5 # slaget hinner igenom
		var top := AudioEffectHardLimiter.new(); top.ceiling_db = -1.0
		for e: AudioEffect in [narrow, tone, warm, press, top, AudioEffectSpectrumAnalyzer.new()]: AudioServer.add_bus_effect(i, e)
	var at := AudioServer.get_bus_index("Boombox")
	_bass = AudioServer.get_bus_effect_instance(at, AudioServer.get_bus_effect_count(at) - 1)


func setup(m: Jukebox, r: Radio) -> void:
	_music = m; _radio = r
	build_bus()
	bus = "Boombox"
	attenuation_model = ATTENUATION_INVERSE_DISTANCE; unit_size = 14.0; max_db = 0.0 # samma styrka på hela kamerans avstånd, sedan mjukt neråt
	attenuation_filter_cutoff_hz = 20500.0; panning_strength = 0.6
	finished.connect(next)
	_music.started.connect(func(_s: Dictionary) -> void:
		if is_on() and _fade >= 1.0: _music.stream_paused = true)
	if is_on() and worn.call(): _fade = 1.0; _begin()
	else: Game.data.boom_on = false


func turn(want: bool) -> void:
	if want == is_on() or (want and not worn.call()): return
	Game.data.boom_on = want
	if want: _begin()
	else:
		_keep(); stop(); stream = null; now = {}; _cache.clear()
		_radio.quiet = false; _mix(); _music.stream_paused = false
	changed.emit()


func _begin() -> void:
	_radio.quiet = true; _radio.cut()
	refresh(); _fails = 0
	_play(_find(_kept.get("path", "")))


func _exit_tree() -> void:
	silence()


func silence() -> void:
	set_process(false)
	if is_on(): _keep()
	stop(); stream = null
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1


func _keep() -> void:
	if playing: _kept = {"path": now.path, "pos": get_playback_position()}
	elif now and _kept.get("path", "") != now.path: _kept = {"path": now.path, "pos": 0.0}


# ------------------------------------------------------------------ låtarna

## Låtarna som bara hörs i lådan, aldrig i spelets vanliga musik
static func only() -> Array[Dictionary]:
	if _only.is_empty():
		for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/boombox.json")):
			d.path = "res://assets/music/boombox/" + d.file
			_only.append(d)
	return _only


## Raden under titeln: bandet, om låten har ett eget
static func byline(t: Dictionary) -> String:
	return "%s, on the boombox" % t.artist if t in _only else "On the boombox"


## Läser mappen igen. Egna låtar först, sedan lådans, sist spelets.
func refresh() -> void:
	tracks = Jukebox.from_dir(dir()) if dir() else ([] as Array[Dictionary])
	tracks.append_array(only()); tracks.append_array(Jukebox.known())


func own_count() -> int:
	return tracks.filter(func(t: Dictionary) -> bool: return t.has("own")).size()


func _find(path: String) -> int:
	for i in tracks.size():
		if tracks[i].path == path: return i
	return 0


func next() -> void:
	if not is_on(): return
	refresh() # nya filer kommer med utan omstart
	_play((_find(now.path) + 1) % tracks.size())


func _play(i: int) -> void:
	now = tracks[i]; _started = false
	stop()
	song.emit(now)


## Läsning och avkodning sker i en egen tråd, nästa låt i förväg
func _load(path: String) -> void:
	var job := [path, null]; _job = job
	_task = WorkerThreadPool.add_task(func() -> void: job[1] = Jukebox.open(path))


func _feed() -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task); _task = -1
		_cache[_job[0]] = _job[1]
	var after: String = tracks[(_find(now.path) + 1) % tracks.size()].path
	if not _cache.has(now.path): _load(now.path)
	elif not _started:
		var s: AudioStream = _cache[now.path]
		if s == null or s.get_length() < 0.1: # trasig fil: nästa
			_fails += 1
			if _fails > tracks.size(): turn(false)
			else: next()
			return
		_started = true; _fails = 0
		stream = s; volume_db = float(now.gain) - 2.0
		play(fmod(_kept.pos, s.get_length()) if _kept.get("path", "") == now.path else 0.0)
		_kept = {}
	elif not _cache.has(after): _load(after)
	for p: String in _cache.keys():
		if p != now.path and p != after: _cache.erase(p)


func _process(dt: float) -> void:
	if is_on() and not worn.call(): turn(false)
	if is_on(): _feed()
	for b in bodies:
		var v: RiderVisual = b.call()
		if v:
			var c := v.skel.find_bone("chest")
			global_position = v.skel.global_transform * v.skel.get_bone_global_pose(c) * v.skel.get_bone_global_rest(c).affine_inverse() * ON_BACK
			break
	var goal := 1.0 if is_on() else 0.0
	if _fade == goal: return
	_fade = move_toward(_fade, goal, dt / (FADE_OUT if is_on() else FADE_IN))
	_mix()
	if is_on() and _fade >= 1.0: _music.stream_paused = true


func _mix() -> void:
	if _music.now: _music.volume_db = float(_music.now.gain) + _radio.duck_db() + LOW * _fade * _fade


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _music and not choosing:
		refresh(); added.emit("") # tillbaka från Utforskaren: filerna kan vara nya


## Så hårt basen slår just nu, för konerna. real = det som gäller när lådan är av.
static func loud(real: float) -> float:
	return _bass.get_magnitude_for_frequency_range(45.0, 170.0, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX).length() if is_on() and _bass else real


# ------------------------------------------------------------------ egna filer

## Filväljaren. Går den inte att visa öppnas mappen i stället.
func choose() -> void:
	if choosing: return
	choosing = true
	if chooser.call(_chosen) != OK:
		choosing = false
		open_folder()


func _chosen(paths: PackedStringArray) -> void:
	choosing = false
	if paths.is_empty(): added.emit("Nothing picked. Fine.")
	else: added.emit(take(paths))


func open_folder() -> void:
	if dir() == "": return
	DirAccess.make_dir_recursive_absolute(dir())
	explorer.call(dir())


## Kopierar filer till mappen. Originalen rörs aldrig, och inget som redan ligger där skrivs över.
func take(paths: PackedStringArray) -> String:
	var to := dir()
	if to == "" or DirAccess.make_dir_recursive_absolute(to) != OK: return "The folder can't be opened."
	var got := 0; var had := 0; var bad := 0; var first := ""
	for p in paths:
		if not p.get_extension().to_lower() in EXT or not _music_file(p): bad += 1; continue
		var goal := _free_name(p, to)
		if goal == "": had += 1; continue
		var part := goal + ".part" # halva kopior får aldrig ett namn som spelas
		if DirAccess.copy_absolute(p, part) != OK or DirAccess.rename_absolute(part, goal) != OK:
			DirAccess.remove_absolute(part); bad += 1; continue
		got += 1
		if first == "": first = goal
	refresh()
	if got and is_on(): _play(_find(first)) # den nya hörs direkt
	if got: return "%d new song%s in the box." % [got, "" if got == 1 else "s"] + (" %d didn't fit." % bad if bad else "")
	return "Already in there." if had else "That's no song. mp3, ogg or wav, please."


## Ett namn som är ledigt, eller tomt om precis samma fil redan finns
static func _free_name(from: String, to: String) -> String:
	var base := from.get_file().get_basename(); var ext := from.get_extension(); var n := 1
	while true:
		var p := to.path_join(base + (" (%d)" % n if n > 1 else "") + "." + ext)
		if not FileAccess.file_exists(p): return p
		if FileAccess.get_md5(p) == FileAccess.get_md5(from): return ""
		n += 1
	return ""


## De första byten avgör, inte namnet
static func _music_file(p: String) -> bool:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null: return false
	var h := f.get_buffer(12)
	if h.size() < 12: return false
	return h.slice(0, 3).get_string_from_ascii() == "ID3" or (h[0] == 0xFF and h[1] & 0xE0 == 0xE0) or h.slice(0, 4).get_string_from_ascii() == "OggS" or (h.slice(0, 4).get_string_from_ascii() == "RIFF" and h.slice(8, 12).get_string_from_ascii() == "WAVE")
