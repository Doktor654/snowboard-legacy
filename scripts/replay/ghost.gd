class_name Ghost
extends Node3D
## Åk mot ditt eget bästa åk. Bästa = mest poäng från toppen till mål, samma som banans rekord. Varje bana har en egen fil,
## skild från sparfilen. Saknas den, är den trasig eller från en gammal version finns helt enkelt inget spöke än.

const STEP := 1.0 / 15.0
const NEAR := Vector2(0.7, 1.8) ## Närmare åkaren, eller siktlinjen dit, än så tonas det bort

static var folder := "" ## Tester pekar om hit. Tomt i ett test = rör ingen fil

var main: Node3D
var session: Session
var rider: RiderBody
var rec: RideRecorder
var run := RideTape.new() ## Åket som pågår
var tape: RideTape ## Åket man möter
var score := 0
var total_time := 0.0
var look := {}
var vis: GhostVisual
var gap := 0.0 ## Sekunder före spöket, minus = efter
var _far := PackedFloat32Array() ## Längst ner i backen spöket varit, bild för bild
var _gi := 0
var _f := RideTape.Frame.new()
var _tag: Sticker
var _said := 0.0
var _tick := 0
var _task := -1
var _names := ""


func setup(m: Node3D, r: RideRecorder) -> void:
	main = m; rec = r; session = m.session; rider = m.rider
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 10 # efter kameran
	var sk: Skeleton3D = m.vis.skel
	var n: int = m.vis._rot.size() # inte badrockens ben, annars nekas bandet när man byter om
	for i in n: _names += sk.get_bone_name(i) + " "
	run = RideTape.new(n)
	rec.attach(run, STEP, _clock)
	session.respawned.connect(func() -> void:
		if session.from_top and session.time == 0.0: _fresh())
	session.finished.connect(_finished)
	_tag = Sticker.new(Style.TEAL, 38, 18)
	main.hud._place(_tag, Vector2(0, 0), Vector2(60, 44))
	_tag.rotation = deg_to_rad(-2); _tag.visible = false
	_load()


static func path(course: String) -> String:
	if folder == "" and Game.testing: return ""
	var l: int = Course.LIST.get(course, {}).get("layout", 1) # ombyggd bana: ny fil, den gamla får ligga orörd
	return (folder if folder else "user://") + "ghost_%s%s.bin" % [course, "" if l == 1 else "_%d" % l]


func enable(_on: bool) -> void:
	if tape and Game.data.ghost and vis == null: _dress()
	if not Game.data.ghost: _hide()


## Spelas in bara när åket kan bli ett rekord: från toppen, utanför tävlingar, medan klockan går
func _clock() -> float:
	if not session.from_top or session.done or session.contest or rider.waiting or run.count >= RideTape.MOST: return -1.0
	if run.count and session.time <= run.last(): return -1.0
	return session.time


func _fresh() -> void:
	run.clear(); _gi = 0; gap = 0.0
	if tape and vis == null and Game.data.ghost: _dress()


func _finished(r: Dictionary) -> void:
	if not r.from_top or session.contest or run.count < 30 or run.count >= RideTape.MOST: return
	if tape and r.score <= score: return
	_use(run.clip(run.first(), run.last()), int(r.score), float(r.time), (Game.data.look as Dictionary).duplicate())
	if vis: vis.queue_free(); vis = null # nya kläder: byggs när nästa åk börjar
	var p := path(session.course.id)
	if p == "": return
	_wait()
	var t := tape; var x := {"course": session.course.id, "score": score, "time": total_time, "look": look, "layout": _layout()}; var n := _names
	_task = WorkerThreadPool.add_task(func() -> void: t.save(p, x, n))


func _wait() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


func _exit_tree() -> void:
	_wait()


func _load() -> void:
	var p := path(session.course.id)
	if p == "": return
	var d := RideTape.open(p, run.bones, _names)
	if d.is_empty(): return
	var x: Dictionary = d.extra
	if str(x.get("course", "")) != session.course.id or int(x.get("layout", 1)) != _layout(): return # backen har byggts om sedan dess
	_use(d.tape, int(x.get("score", 0)), float(x.get("time", 0.0)), x.look if x.get("look") is Dictionary else {})
	if Game.data.ghost: _dress()


## Banans utgåva: ett spöke från en äldre skulle åka genom det som är nytt
func _layout() -> int:
	return int(session.course.data.get("layout", 1))


func _use(t: RideTape, points: int, time: float, clothes: Dictionary) -> void:
	tape = t; score = points; total_time = time; look = clothes
	_far.resize(t.count); _gi = 0
	var best := -INF
	for i in t.count:
		best = maxf(best, -t.pos(i).z)
		_far[i] = best


## Kläderna från det åket. Index som inte finns längre rättas av Looks.
func _dress() -> void:
	if vis: vis.queue_free()
	vis = GhostVisual.new()
	vis.look = look
	add_child(vis)
	vis.show_at(0.0)


func _hide() -> void:
	if vis: vis.visible = false
	_tag.visible = false


## Tiden då spöket kom så här långt ner
func time_at(s: float) -> float:
	while _gi < _far.size() - 1 and _far[_gi + 1] < s: _gi += 1
	while _gi > 0 and _far[_gi] >= s: _gi -= 1
	var j := mini(_gi + 1, _far.size() - 1)
	return lerpf(tape.t(_gi), tape.t(j), clampf(inverse_lerp(_far[_gi], _far[j], s), 0.0, 1.0)) if _far[j] > _far[_gi] else tape.t(_gi)


func racing() -> bool:
	return tape != null and Game.data.ghost and session.from_top and session.contest == null and not session.done


func _process(_dt: float) -> void:
	if get_tree().paused:
		if vis and (main.film.on or main.menu.front.on): vis.visible = false
		return
	if not racing() or vis == null:
		_hide()
		return
	var at := session.time
	tape.read(at, _f)
	_tick += 1
	_draw_me(at)
	if rider.waiting or at < 1.5: # banans namn står där först
		_tag.visible = false
		return
	gap = time_at(-rider.global_position.z) - at
	_said -= _dt
	if _said <= 0.0 or not _tag.visible:
		_said = 0.2; _write(at)


func _write(_at: float) -> void:
	var points := session.tracker.total + session.tracker.combo_points * session.tracker.multiplier() - int(tape.get_f(_f.i, RideTape.F.SCORE))
	if not _tag.visible: _tag.visible = true; _tag.modulate.a = 1.0; _tag.scale = Vector2.ONE
	_tag.put("Neck and neck" if absf(gap) < 0.05 else "%.1f s %s" % [absf(gap), "ahead" if gap > 0.0 else "behind"], "ghost  %s%s points" % ["+" if points >= 0 else "", Hud.num(points)])
	var col := Style.TEAL if gap > -0.05 else Style.RED
	if _tag.get_meta("col", Color.BLACK) != col: _tag.color(col); _tag.set_meta("col", col)


## Genomskinligt, och helt borta där det skulle skymma åkaren eller kameran
func _draw_me(at: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var me := _f.pos + Vector3.UP * 0.8; var eye := cam.global_position; var you: Vector3 = main.vis.global_position + Vector3.UP * 0.8
	var a := smoothstep(NEAR.x, NEAR.y, me.distance_to(Geometry3D.get_closest_point_to_segment(me, eye, you)))
	var d := me.distance_to(eye)
	a *= smoothstep(1.2, 2.6, d) * smoothstep(170.0, 130.0, d)
	if at > tape.last(): a *= smoothstep(1.2, 0.2, at - tape.last()) # i mål
	if a > 0.02 and not (cam.is_position_in_frustum(me) or cam.is_position_in_frustum(me + Vector3.UP) or cam.is_position_in_frustum(_f.pos)): a = 0.0
	var was := vis.visible
	vis.show_at(a)
	if not vis.visible: return
	if not was or d < 30.0 or _tick % (2 if d < 70.0 else 4) == 0:
		tape.read_bones(_f)
		Film.pose(vis, _f)
	else: vis.global_transform = Transform3D(Basis(_f.q), _f.pos)
