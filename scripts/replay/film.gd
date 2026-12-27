class_name Film
extends Node
## Filmaren. Efter ett riktigt stort trick säger en lapp att det finns på band. Knappen (replay) visar det, som en gammal
## skatefilm. Spelet står pausat under tiden, så åket fortsätter precis där det var. Startar aldrig av sig själv.

signal started
signal ended

const BIG_AIR := 900 ## Så många poäng är värda film
const BIG_RAIL := 260
const BEFORE := 1.6 ## Sekunder före avstampet
const AFTER := 1.1 ## och efter landningen
const NOTE := 6.0 ## Så länge sitter lappen

var main: Node3D
var session: Session
var rider: RiderBody
var vis: RiderVisual
var fx: SnowFx
var rec: RideRecorder
var clip := {} ## {tape, up, down, name, points}, senaste stora tricket
var on := false
var plan: FilmPlan
var roll: RideTape ## bandet som visas nu
var body: TapeBody
var cam: Camera3D
var _chain := {} ## det man är mitt i
var _wait := -1.0
var _again := -1.0
var _note: Sticker
var _note_left := 0.0
var _trees := {}
var _layer: CanvasLayer
var _osd: FilmOsd
var _lamp: OmniLight3D
var _lens: ColorRect
var _vhs: ShaderMaterial
var _hint: KeyHint
var _shot := 0
var _t := 0.0
var _clock := 0.0
var _jolt := 0.0
var _was := 0
var _f := RideTape.Frame.new()
var _keep := {} ## det som lånas under filmen och lämnas tillbaka


func setup(m: Node3D, r: RideRecorder, f: SnowFx) -> void:
	main = m; rec = r; fx = f; session = m.session; rider = m.rider; vis = m.vis
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = -10 # före snösprutet och tuschen, så att de ser samma bild
	rider.took_off.connect(_begin)
	rider.grind_started.connect(func(_r: GrindRail) -> void: _begin())
	session.tracker.trick_landed.connect(func(t: Dictionary) -> void:
		if _chain and _wait < 0.0 and t.points > 0:
			_chain.points += int(t.points); _chain.rail = _chain.rail or t.kind == "grind"
			if t.points >= _chain.top: _chain.top = int(t.points); _chain.name = str(t.name))
	rider.landed.connect(_landed)
	rider.bailed.connect(func(_c: String) -> void: _chain = {}; _wait = -1.0; _again = -1.0)
	rider.teleported.connect(func() -> void: _chain = {}; _wait = -1.0; _again = -1.0)
	body = TapeBody.new(); add_child(body)
	body.setup_tape(main.field, Game.tuning, main.rails)
	_note = Sticker.new(Style.INK, 30, 21)
	_note.title.add_theme_color_override("font_color", Style.GOLD)
	main.hud._place(_note, Vector2(1, 0), Vector2(-60, 168), true)
	_note.visible = false


# ---------------------------------------------------------------- vilka trick som är värda film

func _begin() -> void:
	if _wait > 0.0: _again = rec.now # redan på väg upp igen medan det förra klippet rullar klart
	if _chain: return
	_chain = _new(rec.now)


func _new(at: float) -> Dictionary:
	return {"up": at, "points": 0, "top": 0, "name": "", "rail": false}


func _landed(q: RiderBody.Landing, _i: float) -> void:
	if _wait > 0.0:
		_again = -1.0 # en liten studs
		return
	if _chain.is_empty() or q == RiderBody.Landing.BAIL: return
	if _chain.points >= (BIG_RAIL if _chain.rail else BIG_AIR):
		_chain.down = rec.now; _wait = AFTER
	else: _chain = {}


## Tricket klipps ut ur ringen en stund efter landningen
func _save() -> void:
	var c := _chain
	_chain = {}; _wait = -1.0
	if _again >= 0.0: _chain = _new(_again)
	_again = -1.0
	clip = {"tape": rec.ring.clip(maxf(c.up - BEFORE, rec.ring.last_cut(c.up)), rec.now), "up": c.up, "down": c.down, "name": c.name, "points": c.points}
	_note.put("GOT THAT ON TAPE", "V  roll it" if KeyHint.keys else "D-pad left  roll it")
	_note.slap(2.0); _note_left = NOTE


func _process(dt: float) -> void:
	if on:
		_play(dt)
		return
	if get_tree().paused: return
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0: _save()
	if _note_left > 0.0:
		_note_left -= dt
		if _note_left <= 0.0 or session.done or session.contest: _note_left = 0.0; _note.peel(0.2)


## Går det att visa något just nu? Aldrig i en tävling, i mål eller i en meny.
func ready_() -> bool:
	return not on and not get_tree().paused and not session.done and session.contest == null and main.hud.visible and (not clip.is_empty() or _wait > 0.0)


func _input(e: InputEvent) -> void:
	if not on: return
	if e is InputEventMouseMotion: return
	get_viewport().set_input_as_handled() # inget annat ska höra knapparna under filmen
	if e.is_echo() or _clock < 0.15: return
	for a: String in ["replay", "jump", "revert", "pause", "marker_go", "ui_accept", "ui_cancel"]:
		if e.is_action_pressed(a):
			stop()
			rider.inp.swallow()
			return


func _unhandled_input(e: InputEvent) -> void:
	if on or e.is_echo() or not e.is_action_pressed("replay") or get_tree().paused or not main.hud.visible: return
	get_viewport().set_input_as_handled()
	if session.contest: session.message.emit("Not in a contest")
	elif ready_(): start()
	elif not session.done: session.message.emit("Nothing on tape yet")


# ---------------------------------------------------------------- uppspelning

func start() -> void:
	if not ready_(): return
	if _wait > 0.0: _save()
	if _trees.is_empty(): _trees = FilmPlan.read_trees(get_tree())
	roll = clip.tape
	plan = FilmPlan.new(roll, main.course, rider.get_world_3d().direct_space_state, _trees)
	plan.cut(clip.up, clip.down)
	get_tree().paused = true
	on = true
	_note.visible = false; _note_left = 0.0
	_keep = {"xf": vis.global_transform, "rot": vis._rot.duplicate(), "hips": vis._hips, "shown": vis.visible, "cam": get_viewport().get_camera_3d(), "rivals": main.rivals.visible, "numb": main.atmo.numb, "duck": main.hud.sound.duck}
	main.hud.visible = false; main.rivals.visible = false
	main.comic.crew([] as Array[Rival]); main.comic.rider = body
	fx.rider = body; fx.set_physics_process(false); fx.process_mode = PROCESS_MODE_ALWAYS
	main.terrain.process_mode = PROCESS_MODE_ALWAYS; main.scenery.process_mode = PROCESS_MODE_ALWAYS
	(main.atmo.post.material as ShaderMaterial).set_shader_parameter("numb", 0.0)
	main.hud.sound.rider = body; main.hud.sound.duck = 0.45
	if cam == null:
		cam = Camera3D.new(); add_child(cam)
		cam.near = 0.06; cam.far = 1600.0
		if Atmosphere.night: # lampan ovanpå kameran, som när man filmar på stan
			_lamp = OmniLight3D.new(); _lamp.light_color = Color("fff0d8"); _lamp.omni_range = 9.0; _lamp.omni_attenuation = 0.6; _lamp.light_energy = 1.1
			_lamp.position = Vector3(0, 0.25, 0); cam.add_child(_lamp)
	cam.make_current()
	_screen()
	_shot = -1; _clock = 0.0
	_next()
	started.emit()
	_play(0.0)


func stop() -> void:
	if not on: return
	on = false
	_layer.visible = false
	if _lamp: _lamp.visible = false
	main.hud.sound.rider = rider; main.hud.sound.duck = _keep.duck
	(main.atmo.post.material as ShaderMaterial).set_shader_parameter("numb", smoothstep(0.0, 1.0, _keep.numb))
	main.terrain.process_mode = PROCESS_MODE_INHERIT; main.scenery.process_mode = PROCESS_MODE_INHERIT
	fx.rider = rider; fx.process_mode = PROCESS_MODE_INHERIT; fx.set_physics_process(true)
	_speed(1.0); _clean_snow()
	main.comic.rider = rider
	main.rivals.visible = _keep.rivals
	vis._rot.assign(_keep.rot); vis._hips = _keep.hips; vis.visible = _keep.shown
	_bend(vis, 0.0, -1.0); vis._bend_board()
	vis._commit()
	vis.global_transform = _keep.xf
	if is_instance_valid(_keep.cam): (_keep.cam as Camera3D).make_current()
	main.hud.visible = true
	_keep = {}
	get_tree().paused = false
	ended.emit()


func _screen() -> void:
	if _layer == null:
		_layer = CanvasLayer.new(); _layer.layer = 6 # ovanpå bildfiltret, under menyerna
		add_child(_layer)
		_lens = _filter("fisheye") # först linsen, sedan texten i sökaren, sist bandet
		_osd = FilmOsd.new(); _layer.add_child(_osd)
		_vhs = _filter("vhs").material
		_vhs.set_shader_parameter("noise_tex", main.comic.mat.get_shader_parameter("noise_tex"))
		_hint = KeyHint.new("B", "Esc", "Skip", Color("ff5a4a")); _layer.add_child(_hint)
		_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_hint.offset_left = -190; _hint.offset_top = -92
	_layer.visible = true
	_osd.title = clip.name; _osd.points = "+%d" % clip.points; _osd.date = Time.get_datetime_dict_from_system()


func _filter(shader: String) -> ColorRect:
	var copy := BackBufferCopy.new(); copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT; _layer.add_child(copy)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader)
	r.material = m; _layer.add_child(r)
	return r


func _next() -> bool:
	_shot += 1
	if _shot >= plan.shots.size(): return false
	_t = plan.shots[_shot].a; _jolt = 1.0; _was = -1
	_clean_snow()
	return true


## Snön i luften från förra klippet, eller från åket, hör inte hemma i nästa bild
func _clean_snow() -> void:
	fx._last = Vector3.INF; fx._burst_t = 0.0
	for k: String in SnowFx.LAYERS:
		for p: GPUParticles3D in [fx._jet[k], fx._bursts[0][k], fx._bursts[1][k]]:
			p.restart(); p.emitting = false


func _play(dt: float) -> void:
	dt = minf(dt, 0.1)
	var s := plan.shots[_shot]; var pace := plan.pace(s, _t)
	_t += dt * pace; _clock += dt; _jolt = move_toward(_jolt, 0.0, dt * 5.0)
	if _t >= s.b:
		if not _next():
			stop()
			return
		s = plan.shots[_shot]; pace = 1.0
	var tape := roll
	tape.read(_t, _f); tape.read_bones(_f)
	body.put(tape, _f)
	pose(vis, _f)
	var wind := clampf(body.speed() / 16.0, 0.12, 1.6)
	for n: String in ["jacket", "pants", "under", "buff"]: vis.mats[n].set_shader_parameter("wind", wind)
	if _was == RiderBody.State.AIR and _f.state == RiderBody.State.GROUND: _thump()
	if _was >= 0 and _was != _f.state and _f.state == RiderBody.State.AIR: main.hud.sound.play("pop", 0.6, 0.9)
	_was = _f.state
	_speed(pace)
	var v := plan.view(s, _t)
	cam.global_transform = v.xf; cam.fov = v.fov
	if _lamp: _lamp.visible = v.fish
	_lens.visible = v.fish; (_lens.material as ShaderMaterial).set_shader_parameter("half_tan", tan(deg_to_rad(v.fov * 0.5)))
	_vhs.set_shader_parameter("clock", _clock); _vhs.set_shader_parameter("jolt", _jolt)
	_osd.clock = _clock; _osd.slow = pace < 0.7; _osd.refresh()


## Landningen: farten ner mot backen strax före blir snömolnets storlek
func _thump() -> void:
	var tape := roll; var i := maxi(_f.i - 2, 0)
	var v := Vector3(tape.get_f(i, RideTape.F.VX), tape.get_f(i, RideTape.F.VY), tape.get_f(i, RideTape.F.VZ))
	var hit := maxf(0.0, -v.dot(body.ground_n))
	if hit > 2.0: fx._puff(clampf(hit / 10.0, 0.2, 1.0))
	main.hud.sound.play("land_hard" if hit > 6.5 else "land", clampf(0.3 + hit * 0.06, 0.3, 0.9))


func _speed(k: float) -> void:
	for q: String in SnowFx.LAYERS:
		(fx._jet[q] as GPUParticles3D).speed_scale = k
		for b in fx._bursts: (b[q] as GPUParticles3D).speed_scale = k
	fx._spark.speed_scale = k; fx._flakes.speed_scale = k


## Ställer en åkare exakt som på bandet
static func pose(v: RiderVisual, f: RideTape.Frame) -> void:
	v._rot.assign(f.rot); v._hips = f.hips
	_bend(v, f.flex, f.end)
	v._commit()
	v.global_transform = Transform3D(Basis(f.q), f.pos)


static func _bend(v: RiderVisual, flex: float, end: float) -> void:
	var bent := absf(flex) > 0.0005
	var c := BoardFlex.table(end, flex, deg_to_rad(Game.tuning.butter_bend)) if bent else PackedVector3Array()
	for n in RiderVisual.BOARD_MATS:
		v._mat(n, "bent", bent)
		if bent: v._mat(n, "curve", c)
