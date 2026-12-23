class_name Rival
extends RiderBody
## En av de andra åkarna. Samma fysik, tricks och poäng som spelaren, men en hjärna håller i spakarna.

var info: Dictionary
var brain: RivalBrain
var tracker: TrickTracker
var vis: RivalVisual
var fx: RivalFx
var bails := 0
var time := 0.0
var done := false
var since_done := 0.0
var stuck := 0.0
var raw := 0.0 ## Tävling: trickpoängen utan spelets combo, jämnare från gång till gång
var gain := 0.0 ## Tävling: hur mycket raw är värt, se Contest. 0 = vanliga poäng
var calm := 0.0 ## Tid kvar då ingen krock räknas, efter en placering
var coarse := false ## Långt bort eller ur bild: varannan tick
var map: RivalMap
var _odd := false
var _n1 := Vector3.UP ## Snöns lutning vid nos och svans, räknas varannan gång var
var _n2 := Vector3.UP
var _part := 0


func setup_rival(i: Dictionary, n: int, course: Course, m: RivalMap, tuning: RideTuning) -> void:
	info = i; map = m
	name = "Rival_" + String(i.name).validate_node_name()
	brain = RivalBrain.new()
	inp = brain
	setup(course.field, course.rails, tuning)
	brain.setup(self, m, i, 101 + n * 37)
	tracker = TrickTracker.new()
	add_child(tracker)
	tracker.setup(self, course)
	tracker.trick_landed.connect(func(d: Dictionary) -> void: raw += d.points * (1.0 + 0.25 * mini(tracker.combo.size(), 5)))
	bailed.connect(func(_c: String) -> void: bails += 1)


func s() -> float:
	return -global_position.z


## Allt hen har samlat, med combon som fortfarande lever
func score() -> int:
	if gain > 0.0: return int(raw * gain / 10.0) * 10
	return tracker.total + tracker.combo_points * tracker.multiplier()


func fresh_run() -> void:
	bails = 0; time = 0.0; raw = 0.0
	tracker.reset_run(); next_run()


## Ett åk till med poängen kvar
func next_run() -> void:
	done = false; since_done = 0.0; stuck = 0.0
	tracker.counts.clear(); brain.restart()


## Ut på banan, i fart om speed_ är mer än noll
func launch(pos: Vector3, speed_: float) -> void:
	field = map.piece(-pos.z)
	place(pos, 0.0)
	calm = 1.0
	if speed_ > 0.0:
		waiting = false
		velocity = (Vector3.FORWARD - ground_n * Vector3.FORWARD.dot(ground_n)).normalized() * speed_


func _physics_process(dt: float) -> void:
	if field == null: return
	calm = maxf(0.0, calm - dt)
	field = map.piece(-global_position.z)
	if not waiting and not done: time += dt
	if not coarse or state == State.BAIL:
		_odd = false
		step(dt)
		return
	_odd = not _odd
	if _odd: step(dt * 2.0)
	else: prev_pos = global_position; prev_q = cur_q; prev_recover = recover; prev_flex = flex; prev_focus = focus


## Bara snö ligger under dem, så strålen mot kollisionen behövs inte. Marken frågar efter mitten, nosen och svansen i
## tur och ordning: nos och svans får turas om, det märks inte men halverar räknandet.
func _probe(p: Vector3) -> Array:
	var d := p - global_position
	if state != State.GROUND or d.x * d.x + d.z * d.z < 0.09:
		_part = 1 - _part
		return _snow(p)
	if d.dot(yaw_dir(heading)) > 0.0:
		if _part == 0: _n1 = _snow(p)[1]
		return [0.0, _n1]
	if _part == 1: _n2 = _snow(p)[1]
	return [0.0, _n2]


func _snow(p: Vector3) -> Array:
	const E := SnowField.E
	var y := field.height(p.x, p.z)
	return [y, field.slant(y, field.height(p.x - E, p.z), field.height(p.x + E, p.z), field.height(p.x, p.z - E), field.height(p.x, p.z + E))]
