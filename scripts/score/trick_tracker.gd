class_name TrickTracker
extends Node
## Lyssnar på åkaren, namnger tricks och räknar poäng och combo.

signal trick_landed(trick: Dictionary)
signal combo_changed
signal combo_banked(total: int, tricks: Array)
signal combo_lost(total: int)

const COMBO_WINDOW := 2.0
const BUTTER_MIN := 0.3 ## Sekunder på fullt tryck innan det räknas som ett trick
const BUTTER_MAX := 3.0 ## Längre än så ger inget mer
const REPEAT := [1.0, 0.75, 0.5, 0.35, 0.25]

var rider: RiderBody
var course: Course
var total := 0
var combo_points := 0
var combo: Array[Dictionary] = []
var combo_left := 0.0
var live_name := ""
var counts := {}

var _air := {}
var _grind := {}
var _pending_grind := {}
var _revert_ok := true
var _butter := {}
var _lead := 0.0 ## Vridning ur en butter som hör till hoppet efter


func setup(r: RiderBody, c: Course) -> void:
	rider = r; course = c
	r.took_off.connect(_on_air)
	r.landed.connect(_on_land)
	r.grind_started.connect(_on_grind)
	r.grind_ended.connect(_on_grind_end)
	r.bailed.connect(func(_x: String) -> void: lose())
	r.butter_started.connect(func() -> void: _butter = {"kind": "butter", "nose": r.butter_nose, "switch": r.switch_stance, "time": 0.0, "press": 0.0})
	r.butter_ended.connect(_on_butter_end)
	r.reverted.connect(_on_revert)
	r.teleported.connect(func() -> void: _air = {}; _grind = {}; _pending_grind = {}; _butter = {}; _lead = 0.0; live_name = "")


func reset_run() -> void:
	total = 0
	counts.clear()
	_clear_combo()


func multiplier() -> int:
	return maxi(1, combo.size())


func lose() -> void:
	var lost := combo_points * multiplier()
	_air = {}; _grind = {}; _pending_grind = {}; _butter = {}; _lead = 0.0; live_name = ""
	var had := combo.size() > 0
	_clear_combo()
	if had:
		combo_lost.emit(lost)


func bank() -> void:
	if combo.is_empty():
		return
	var sum := combo_points * multiplier()
	total += sum
	var list := combo.duplicate()
	_clear_combo()
	combo_banked.emit(sum, list)


func _clear_combo() -> void:
	combo.clear(); combo_points = 0; combo_left = 0.0
	combo_changed.emit()


func _new_air() -> Dictionary:
	var s := -rider.global_position.z
	var id := ""
	if course:
		for k: String in course.kicker_by_id:
			var kk: SnowField.Kicker = course.kicker_by_id[k]
			if absf(s - kk.lip) < 2.5 and absf(rider.global_position.x - kk.x) < kk.width + 1.5:
				id = k
	var lead := _lead
	_lead = 0.0
	return {"kicker": id, "lead": lead, "switch": rider.switch_stance, "grabs": {}, "tweaked": {}, "from_rail": rider.from_rail}


func _on_air() -> void:
	_air = _new_air()


func _physics_process(dt: float) -> void:
	if rider == null:
		return
	match rider.state:
		RiderBody.State.AIR:
			if _air.is_empty():
				_air = _new_air()
			if rider.grab != RiderInput.Grab.NONE:
				var n := RiderInput.GRAB_NAMES[rider.grab]
				_air.grabs[n] = _air.grabs.get(n, 0.0) + dt
				if absf(rider.tweak) > 0.5:
					_air.tweaked[n] = _air.tweaked.get(n, 0.0) + dt
			live_name = _air_name(_air_info(0.6)) if not rider.butter else _butter_name(_butter, _butter_spin(0.6))
		RiderBody.State.GRIND:
			if _grind.is_empty():
				return
			_grind["slide" if rider.grind.is_slide() else "straight"] += dt
			live_name = _grind_name(_grind)
		RiderBody.State.GROUND:
			live_name = ""
			if _butter_tick(dt): # en press håller liv i combon, men inte hur länge som helst
				return
			if combo.size():
				combo_left -= dt
				if combo_left <= 0.0:
					bank()


func _air_info(slack: float) -> Dictionary:
	var info := _air.duplicate(true)
	info.spin = int(floor((absf(rider.spin + _air.get("lead", 0.0)) + slack) / PI)) * 180
	info.flips = int(floor((absf(rider.flip) + slack * 1.4) / TAU))
	info.back = rider.flip > 0.0
	for g: String in _air.grabs:
		if _air.grabs[g] < 0.15:
			info.grabs.erase(g)
	return info


static func _air_name(i: Dictionary) -> String:
	var parts: Array[String] = []
	var multi: String = ["", "", "Double ", "Triple ", "Quad "][mini(i.flips, 4)]
	if i.flips > 0 and i.spin >= 180:
		parts.append("%sCork %d" % [multi, i.spin + 360 * (i.flips - 1) if i.flips > 1 else i.spin])
	elif i.flips > 0:
		parts.append(multi + ("Backflip" if i.back else "Frontflip"))
	elif i.spin >= 180:
		parts.append(str(i.spin))
	for g: String in i.grabs:
		parts.append(("Tweaked " if i.tweaked.get(g, 0.0) > 0.4 else "") + g)
	if parts.is_empty():
		return ""
	if i.switch:
		parts.push_front("Switch")
	return " ".join(parts)


static func _grind_name(g: Dictionary) -> String:
	var a: bool = g.straight > 0.2; var b: bool = g.slide > 0.2
	if a and b:
		return "50-50 Boardslide"
	return "Boardslide" if g.slide > g.straight else "50-50"


func _air_points(i: Dictionary) -> float:
	var turns: float = i.spin / 180.0
	var p: float = turns * 90.0 + turns * turns * 18.0 + i.flips * 380.0
	for g: String in i.grabs:
		p += 100.0 + 220.0 * minf(i.grabs[g], 3.0) + 180.0 * minf(i.tweaked.get(g, 0.0), 3.0)
	if i.switch:
		p *= 1.2
	return p


func _on_land(q: RiderBody.Landing, _impact: float) -> void:
	if q == RiderBody.Landing.BAIL or _air.is_empty():
		_air = {}
		return
	var i := _air_info(0.9)
	i.quality = q
	i.to_switch = rider.switch_stance
	i.name = _air_name(i)
	i.kind = "air"
	i.points = _air_points(i) * (1.25 if q == RiderBody.Landing.CLEAN else 0.7)
	_air = {}
	if not _pending_grind.is_empty():
		_pending_grind.landing = q
		var pg := _pending_grind
		_pending_grind = {}
		trick_landed.emit({"kind": "rail_exit", "name": "", "grind": pg, "quality": q, "points": 0})
	if i.name != "":
		_add(i)


# ---------------------------------------------------------------- butter

## Räknar tiden änden är nere. Att stå still och trycka ger ingenting, bara snurren gör det.
func _butter_tick(dt: float) -> bool:
	if _butter.is_empty() or not rider.butter:
		return false
	var alive := rider.speed() > 1.5 or absf(rider.swing_v) > 1.0
	if alive and rider.flex > 0.2:
		_butter.time += dt
		if rider.speed() > 1.5:
			_butter.press += dt * clampf(rider.flex, 0.0, 1.0)
	var turns := _butter_spin(0.6)
	if turns > 0 or _butter.press > 0.15:
		live_name = _butter_name(_butter, turns)
	return alive and _butter.time < BUTTER_MAX


func _butter_spin(slack: float) -> int:
	return int(floor((absf(rider.butter_angle) + slack) / PI)) * 180


static func _butter_name(b: Dictionary, turns: int) -> String:
	return ("Switch " if b.switch else "") + ("Nose Butter" if b.nose else "Tail Butter") + (" %d" % turns if turns >= 180 else "")


func _on_butter_end(_popped: bool) -> void:
	var b := _butter
	_butter = {}
	if b.is_empty():
		return
	b.spin = rider.butter_turns * 180
	if rider.state == RiderBody.State.AIR and not _air.is_empty():
		_air.lead = rider.butter_left
	else:
		_lead = rider.butter_left
	if b.spin < 180 and b.press < BUTTER_MIN:
		return
	var turns: float = b.spin / 180.0
	b.name = _butter_name(b, b.spin)
	b.points = (30.0 + 110.0 * minf(b.press, BUTTER_MAX) + turns * 60.0 + turns * turns * 12.0) * (1.2 if b.switch else 1.0)
	_add(b)


func _on_grind(r: GrindRail) -> void:
	if not _air.is_empty(): # tricket in på railet räknas direkt
		var i := _air_info(0.9)
		i.quality = RiderBody.Landing.CLEAN; i.to_switch = false
		i.name = _air_name(i); i.kind = "air"
		i.points = _air_points(i)
		if i.name != "":
			_add(i)
	_air = {}
	_pending_grind = {}
	_grind = {"kind": "grind", "rail": r.id, "box": r.kind == GrindRail.Kind.BOX, "slide": 0.0, "straight": 0.0,
		"entry": rider.grind.dist if rider.grind.spd > 0.0 else r.length - rider.grind.dist, "switch": rider.switch_stance}


func _on_grind_end(r: GrindRail, fell: bool) -> void:
	var g := _grind
	_grind = {}
	if g.is_empty():
		return
	if fell:
		lose()
		return
	g.full = g.entry < 2.5 and (rider.grind.dist >= r.length - 0.1 or rider.grind.dist <= 0.1)
	g.name = ("Switch " if g.switch else "") + _grind_name(g)
	g.points = 60.0 + 160.0 * g.straight + 220.0 * g.slide
	_pending_grind = g
	_add(g)


func _add(trick: Dictionary) -> void:
	var c: int = counts.get(trick.name, 0)
	counts[trick.name] = c + 1
	trick.repeat = c
	trick.points = int(round(trick.points * REPEAT[mini(c, REPEAT.size() - 1)] / 10.0)) * 10
	combo.append(trick)
	combo_points += trick.points
	combo_left = COMBO_WINDOW
	_revert_ok = true
	trick_landed.emit(trick)
	combo_changed.emit()


## En revert håller liv i combon en gång per trick
func _on_revert() -> void:
	if combo.size() and _revert_ok:
		_revert_ok = false
		combo_left = COMBO_WINDOW
