class_name SlamSound
extends Node
## Ljud och vibration när kroppen slår i. Varje smäll låter efter hur hårt den tog och vad man slog i,
## och kommer när den händer. De andra åkarna hörs svagare ju längre bort de är. Ljuden görs av tools/make_slam_audio.py.

const FILES := {"snow": 3, "limb": 2, "wood": 2, "hard": 2}
const REACH := 32.0 ## Så långt hörs de andra, meter

var rider: RiderBody
var _players := {} ## sort -> [AudioStreamPlayer]
var _last := {}
var _rng := RandomNumberGenerator.new() ## Egen slump, så att ljudet aldrig ändrar något annat i spelet


func setup(r: RiderBody, sound: Sound) -> void:
	rider = r
	add_to_group("slam_sound")
	for k: String in FILES:
		_players[k] = []; _last[k] = -1
		for i in int(FILES[k]):
			var p := sound._player(load("res://assets/audio/slam_%s%d.wav" % [k, i + 1]), "Sfx")
			p.max_polyphony = 2
			_players[k].append(p)
	r.bailed.connect(func(_c: String) -> void: # kanten hugger
		var v := clampf(r.bail_from.length() / 20.0, 0.0, 1.0)
		if r.near_snow(): sound.play("revert", 0.25 + 0.5 * v, 0.8)
		Game.rumble(0.2 + 0.3 * v, 0.2, 0.12))
	r.slammed.connect(func(h: Dictionary) -> void:
		hit(h, 1.0)
		var s: float = minf(h.size, 1.0)
		Game.rumble(0.2 + 0.5 * s, 0.15 + 0.85 * s, 0.07 + 0.20 * s))


## En av de andra åkarna slog i
func other(h: Dictionary) -> void:
	var near := 1.0 - rider.global_position.distance_to(h.at) / REACH
	if near > 0.0: hit(h, 0.55 * near * near)


func hit(h: Dictionary, gain: float) -> void:
	var k := kind(h); var s: float = h.size
	var list: Array = _players[k]
	var i := (int(_last[k]) + 1 + _rng.randi_range(0, maxi(0, list.size() - 2))) % list.size() # aldrig samma två gånger i rad
	_last[k] = i
	var p: AudioStreamPlayer = list[i]
	p.volume_db = linear_to_db(maxf(volume(s) * gain, 0.001))
	p.pitch_scale = clampf(1.22 - 0.30 * s, 0.85, 1.25) * _rng.randf_range(0.95, 1.05) # tyngre smäll, dovare ljud
	p.play()


static func volume(s: float) -> float:
	return clampf(0.11 + 0.54 * s, 0.0, 0.70) # luft kvar till vind och musik, annars klipper det


static func kind(h: Dictionary) -> String:
	if h.hard is CollisionObject3D: return "wood" if h.get("round", false) else "hard" # runda stammar är träd
	return "limb" if h.way == "limbs" else "snow"
