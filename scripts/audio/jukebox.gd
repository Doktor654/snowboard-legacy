class_name Jukebox
extends AudioStreamPlayer
## Musiken: blandar alla låtar, spelar varje en gång innan någon kommer igen

signal started(song: Dictionary) ## title, artist, license, url, gain

static var _known: Array[Dictionary] = []
var songs: Array[Dictionary] = []
var now := {}
var _queue: Array[Dictionary] = []


func _init() -> void:
	bus = "Music"
	finished.connect(next)


func start() -> void:
	songs = known().duplicate()
	songs.append_array(_own())
	next()


func silence() -> void:
	if finished.is_connected(next):
		finished.disconnect(next)
	stop()
	stream = null
	songs.clear(); _queue.clear()


## Låtarna som följer med spelet, från data/music.json
static func known() -> Array[Dictionary]:
	if _known.is_empty():
		for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/music.json")):
			d.path = "res://assets/music/" + d.file
			_known.append(d)
	return _known


## Spelarens egna låtar i mappen music. "Artist - Titel.mp3" delas upp.
func _own() -> Array[Dictionary]:
	return from_dir(Sound.music_dir())


static func from_dir(dir: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if f.get_extension().to_lower() in ["mp3", "ogg", "wav"]:
				var p := f.get_basename().split(" - ", true, 1)
				out.append({"path": dir.path_join(f), "title": p[-1].strip_edges(), "artist": p[0].strip_edges() if p.size() > 1 else "Your music", "license": "", "url": "", "gain": -4.0, "own": true})
	return out


func next() -> void:
	for i in songs.size() + 1: # en trasig egen fil hoppas över
		if _queue.is_empty():
			_queue = songs.duplicate()
			_queue.shuffle()
			if _queue.size() > 1 and _queue[0] == now:
				_queue.push_back(_queue.pop_front())
		if _queue.is_empty():
			return
		var s: Dictionary = _queue.pop_front()
		var st := _open(s.path)
		if st:
			now = s
			stream = st
			volume_db = s.gain
			play()
			started.emit(s)
			return


func _open(p: String) -> AudioStream:
	return open(p)


static func open(p: String) -> AudioStream:
	if p.begins_with("res://assets"):
		return load(p)
	match p.get_extension().to_lower():
		"mp3": return AudioStreamMP3.load_from_file(p)
		"ogg": return AudioStreamOggVorbis.load_from_file(p)
		"wav": return AudioStreamWAV.load_from_file(p)
	return null
