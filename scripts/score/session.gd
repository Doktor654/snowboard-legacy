class_name Session
extends Node
## Ett åk: start, session marker, mål, återställning utanför banan.

signal finished(result: Dictionary)
signal marker_changed(pos: Vector3, on: bool)
signal message(text: String)
signal respawned

var rider: RiderBody
var course: Course
var tracker: TrickTracker
var challenges: Challenges
var marker := {}
var contest: Contest ## Satt medan en tävling pågår
var from_top := true
var done := false
var time := 0.0
var bails := 0
var best_trick := {}
var best_combo := 0
var _off := 0.0


func setup(r: RiderBody, c: Course) -> void:
	rider = r; course = c
	tracker = TrickTracker.new(); add_child(tracker)
	tracker.setup(r, c)
	challenges = Challenges.new(); add_child(challenges)
	challenges.setup(tracker, course.id)
	r.bailed.connect(func(_x: String) -> void: bails += 1)
	tracker.trick_landed.connect(func(t: Dictionary) -> void:
		if t.points > best_trick.get("points", 0):
			best_trick = t)
	tracker.combo_banked.connect(func(sum: int, _l: Array) -> void:
		best_combo = maxi(best_combo, sum)
		if sum > best("best_combo"):
			Game.data[_key("best_combo")] = sum
			Game.save())


## Varje bana har egna rekord. Backens ligger kvar under sina gamla namn.
func _key(k: String) -> String:
	return k if course.id == "hill" else k + "_" + course.id


func best(k: String) -> int:
	return int(Game.data.get(_key(k), 0))


func restart_top() -> void:
	from_top = true; done = false; time = 0.0; bails = 0; best_trick = {}; best_combo = 0; _off = 0.0
	rider.inp.enabled = true
	tracker.reset_run()
	rider.place(course.start_pos(), 0.0)
	challenges.run_started()
	respawned.emit()


func set_marker() -> void:
	if done or rider.state != RiderBody.State.GROUND:
		message.emit("Land first")
		return
	marker = {"pos": rider.global_position, "yaw": rider.heading, "sw": rider.switch_stance}
	marker_changed.emit(rider.global_position, true)
	message.emit("Session marker set")


func go_marker() -> void:
	if marker.is_empty():
		message.emit("No marker yet")
		return
	tracker.bank()
	done = false; _off = 0.0
	from_top = false
	rider.inp.enabled = true
	challenges.teleported()
	rider.place(marker.pos, marker.yaw, marker.sw)
	respawned.emit()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_echo() or contest: # ingen markör i en tävling
		return
	if e.is_action_pressed("marker_set"):
		set_marker()
	elif e.is_action_pressed("marker_go"):
		go_marker()


func _physics_process(dt: float) -> void:
	if rider == null or done:
		return
	var p := rider.global_position
	if not rider.waiting:
		time += dt
	if -p.z >= course.finish_s and rider.state == RiderBody.State.GROUND:
		if contest: contest.lap()
		else: _finish()
		return
	# djup snö bromsar först, sedan återställs man
	var off := course.field.off_piste(p.x, p.z)
	if off > 14.0 or (off > 5.0 and rider.speed() < 2.5 and not rider.waiting):
		_off += dt
	else: # studsar man mellan träd ska tiden inte börja om
		_off = 0.0 if off < 5.0 else maxf(0.0, _off - dt * 0.5)
	var lost := course.field.sink > 0.0 and off > 3.0 # bakom husen finns ingen gata
	if lost or off > 40.0 or _off > 2.5 or -p.z < -25.0:
		_back_on_piste()


func _back_on_piste() -> void:
	var s := clampf(-rider.global_position.z, course.start_s, course.finish_s - 10.0)
	tracker.lose()
	_off = 0.0
	rider.place(Vector3(course.field.center(s), 0, -s), 0.0)
	message.emit(Course.LIST[course.id].back)
	respawned.emit()


func _finish() -> void:
	done = true
	tracker.bank()
	challenges.finished()
	var record := from_top and tracker.total > best("best_score")
	if record:
		Game.data[_key("best_score")] = tracker.total
		Game.save()
	rider.inp.enabled = false
	finished.emit({"score": tracker.total, "time": time, "bails": bails, "best_trick": best_trick,
		"best_combo": best_combo, "record": record, "from_top": from_top})
