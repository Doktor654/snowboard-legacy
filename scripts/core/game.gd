extends Node
## Autoload: tuning, inställningar, sparfil. Ingen spellogik.

const SAVE_PATH := "user://save.json"
const TUNING_USER := "user://ride_tuning.tres"
const TUNING_DEFAULT := "res://data/ride_tuning.tres"

var tuning: RideTuning
var _last_pad := -1
var testing := false ## Tester läser och skriver aldrig spelarens filer
var data := {
	"challenges": {}, "course": "hill", "best_score": 0, "best_combo": 0,
	"goofy": false, "music": 0.6, "sfx": 0.9, "rumble": true, "fullscreen": true, "grain": 1.0, "picture": "punchy", "graffiti": true, "toon": true, "riders": true, "contest": {}, "contest_level": 1, "quality": 2, "show_fps": false,
	"radio": 0.7, "radio_recent": [], "boom_on": false, "ghost": true, "grudges": {}, "trash_talk": true, "juice": 1,
	"hours": {}, "lamp": false,
	"look": Looks.DEFAULT.duplicate(),
}


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--test") or a.begins_with("--shot"):
			testing = true
			AudioServer.set_bus_mute(0, true) # tester och bildkörningar är alltid tysta
	load_tuning()
	get_tree().auto_accept_quit = false
	if not testing:
		_load()
		apply_window()


## Testerna kan köras även från den färdiga exe-filen: SnowboardLegacy.exe -- --test ride
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if not testing:
		Input.joy_connection_changed.connect(func(d: int, on: bool) -> void:
			if on: _pad(d)
			elif d == _last_pad: _last_pad = -1)
		for d in Input.get_connected_joypads(): _pad(d)
	var a := OS.get_cmdline_user_args()
	if testing and OS.has_feature("template") and a.size():
		get_tree().change_scene_to_file.call_deferred("res://tests/%s.tscn" % ("run" if a[0] == "--test" else "shot"))


func _pad(device: int) -> void:
	_last_pad = device
	Pad.use(get_tree(), Pad.kind_of(Input.get_joy_name(device), Input.get_joy_info(device)))


## Texterna följer den kontroll som senast rördes
func _input(e: InputEvent) -> void:
	if e.device != _last_pad and (e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5)):
		_pad(e.device)


func apply_window() -> void:
	if testing or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func load_tuning(force_default := false) -> void:
	var path := TUNING_DEFAULT
	if not force_default and not testing and FileAccess.file_exists(TUNING_USER):
		path = TUNING_USER
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as RideTuning
	var fresh := res if res else RideTuning.new()
	if tuning == null:
		tuning = fresh
		return
	for p in tuning.get_property_list(): # samma objekt behålls så att alla referenser lever
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			tuning.set(p.name, fresh.get(p.name))


func save_tuning() -> Error:
	var err := ResourceSaver.save(tuning, TUNING_USER)
	if OS.has_feature("editor"):
		err = ResourceSaver.save(tuning, TUNING_DEFAULT)
	return err


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary:
		var look: Dictionary = parsed.get("look", {})
		if look.has("beanie"): # sparfil från första versionen
			look.hatcol = look.beanie; look.lens = look.goggles
			look.erase("beanie"); look.erase("goggles")
		if look.has("hatcol"): # sparfil från tiden då mössa och färg valdes var för sig
			look.hatfit = 1 if int(look.get("hat", 0)) in [2, 4] else 0
			look.hat = [0, 1, 1, 7, 7][clampi(int(look.get("hat", 0)), 0, 4)]
			look.under = clampi(int(look.get("under", 0)) + (2 if int(look.get("under", 0)) > 4 else 0), 0, 12)
			look.erase("hatcol")
		parsed.look = Looks.DEFAULT.merged(look, true)
		parsed.erase("radio_lang") # radion är alltid på svenska
		data.merge(parsed, true)
		data.quality = clampi(int(data.quality), 0, 2)
		data.juice = clampi(int(data.juice), 0, 2)
		if not Atmosphere.LOOKS.has(data.picture): # "current" var standard innan Punchy valdes
			data.picture = Atmosphere.DEFAULT
		for k: String in data.look:
			data.look[k] = int(data.look[k])


func save() -> void:
	if testing:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func rumble(weak: float, strong: float, time: float) -> void:
	if not data.rumble or testing:
		return
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, weak * tuning.rumble, strong * tuning.rumble, time)


## Avsluta: tysta ljudet först så att inget ligger kvar
func quit(code := 0) -> void:
	save()
	get_tree().call_group("sound", "silence")
	for i in 4: # ljudtråden behöver riktig tid för att släppa ljuden
		OS.delay_msec(30)
		await get_tree().process_frame
	get_tree().quit(code)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()
