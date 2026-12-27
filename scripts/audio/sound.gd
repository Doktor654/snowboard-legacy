class_name Sound
extends Node
## Åkarens ljud och musiken. Snön låter olika vid glid, carve och sladd.

const LOOPS: Array[String] = ["glide", "carve", "skid", "wind", "grind_rail", "grind_box"]
const SHOTS: Array[String] = ["pop", "land", "land_hard", "bail", "grab", "revert", "slap", "tick", "marker", "complete"]
var rider: RiderBody
var _loops := {}
var _vol := {}
var _shots := {}
var music: Jukebox
var radio: Radio
var boombox: Boombox
var duck := 0.0 ## 1 = pausad: dämpa världen


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("sound")
	for n: String in ["Sfx", "Music", "Radio"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for n in LOOPS:
		var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % n)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		_loops[n] = _player(s, "Sfx")
		_vol[n] = 0.0
		_loops[n].volume_db = -80.0
		_loops[n].play()
	for n in SHOTS:
		_shots[n] = _player(load("res://assets/audio/%s.wav" % n), "Sfx")
		_shots[n].max_polyphony = 3
	music = Jukebox.new()
	add_child(music)
	radio = Radio.new()
	add_child(radio)
	radio.setup(music)
	boombox = Boombox.new()
	add_child(boombox) # efter radion: sista ordet om musikens volym
	boombox.setup(music, radio)
	apply_volumes()
	music.start()


func silence() -> void:
	set_process(false)
	boombox.silence()
	radio.silence()
	music.silence()
	for p in get_children():
		if p is AudioStreamPlayer:
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null


func _player(s: AudioStream, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s; p.bus = bus
	add_child(p)
	return p


func apply_volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), linear_to_db(maxf(Game.data.sfx, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(Game.data.music * 0.7, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Radio"), linear_to_db(maxf(Game.data.radio * 0.7, 0.0001)))


## Nästa låt på styrkorset: i boomboxen om den är på. Pratar radion hoppar man över pratet.
func next_song() -> void:
	if Boombox.is_on(): boombox.next()
	elif not radio.skip(): music.next()


static func music_dir() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://music")
	return OS.get_executable_path().get_base_dir().path_join("music")


func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _shots[n]
	p.volume_db = linear_to_db(maxf(vol, 0.001))
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func setup(r: RiderBody) -> void:
	rider = r
	r.popped.connect(func(p: float, lip: bool) -> void: play("pop", clampf(p / 5.0, 0.4, 1.0), 1.1 if lip else 1.0); Game.rumble(0.3, 0.0, 0.08))
	r.landed.connect(func(q: RiderBody.Landing, i: float) -> void:
		if q == RiderBody.Landing.BAIL: return
		var a := clampf(i / 10.0, 0.0, 1.0)
		if a > 0.1:
			play("land_hard" if a > 0.65 else "land", 0.35 + 0.65 * a)
			Game.rumble(0.25 * a, 0.75 * a, 0.10 + 0.18 * a))
	r.bailed.connect(func(_c: String) -> void: play("bail"); Game.rumble(0.7, 1.0, 0.5))
	r.grab_started.connect(func(_g: int) -> void: play("grab", 0.7))
	r.reverted.connect(func() -> void: play("revert", 0.8))
	r.grind_started.connect(func(rl: GrindRail) -> void: play("slap", 0.9, 1.25 if rl.kind == GrindRail.Kind.RAIL else 0.8); Game.rumble(0.5, 0.4, 0.12))


func _process(dt: float) -> void:
	if rider == null:
		return
	var v := clampf(rider.speed() / 27.0, 0.0, 1.4)
	var g := {}
	for n in LOOPS:
		g[n] = 0.0
	g.wind = clampf(v * v * 0.55, 0.03, 0.8)
	if rider.state == RiderBody.State.GROUND:
		var e := clampf(absf(rider.lean) / 0.75, 0.0, 1.0)
		var s := clampf(absf(rider.slip) * 2.6 + rider.brake * 1.1 + rider.revert_t * 0.5 + (rider.flex * (0.28 + 0.4 * absf(sin(rider.swing))) if rider.butter else 0.0), 0.0, 1.0)
		var m := smoothstep(0.02, 0.35, v)
		g.glide = m * (0.40 - 0.18 * e) * (1.0 + 0.5 * rider.in_powder)
		g.carve = m * smoothstep(0.18, 0.9, e) * (1.0 - s * 0.6) * 0.62
		g.skid = m * smoothstep(0.22, 0.9, s) * 0.75
		if rider.butter and rider.flex > 0.3 and v > 0.08 and Engine.get_process_frames() % 6 == 0: # änden som skrapar känns svagt
			Game.rumble(0.10 * rider.flex, 0.0, 0.12)
	elif rider.state == RiderBody.State.AIR:
		g.wind = clampf(0.25 + v * 0.45, 0.0, 0.9)
	elif rider.state == RiderBody.State.GRIND and rider.grind.rail:
		Rides.sound(_loops)
		var rail := rider.grind.rail.kind == GrindRail.Kind.RAIL
		g["grind_rail" if rail else "grind_box"] = 0.55 if rail else 0.7
		if Engine.get_process_frames() % 6 == 0:
			Game.rumble(0.22, 0.05, 0.12)
	elif rider.state == RiderBody.State.BAIL:
		g.skid = 0.4 * v
	for n in LOOPS:
		_vol[n] = lerpf(_vol[n], g[n] * (1.0 - duck), 1.0 - exp(-(22.0 if n != "wind" else 5.0) * dt))
		var p: AudioStreamPlayer = _loops[n]
		p.volume_db = linear_to_db(maxf(_vol[n], 0.0001))
		p.pitch_scale = 0.78 + 0.42 * v if n != "wind" else 0.8 + 0.35 * v
