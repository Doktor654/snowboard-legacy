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
var calm := 0.0 ## Tid kvar då ingen krock räknas, efter en placering
var coarse := false ## Långt bort eller ur bild: varannan tick
var _odd := false


func setup_rival(i: Dictionary, n: int, course: Course, map: RivalMap, tuning: RideTuning) -> void:
	info = i
	name = "Rival_" + String(i.name).validate_node_name()
	brain = RivalBrain.new()
	inp = brain
	setup(course.field, course.rails, tuning)
	brain.setup(self, map, i, 101 + n * 37)
	tracker = TrickTracker.new()
	add_child(tracker)
	tracker.setup(self, course)
	bailed.connect(func(_c: String) -> void: bails += 1)


func s() -> float:
	return -global_position.z


## Allt hen har samlat, med combon som fortfarande lever
func score() -> int:
	return tracker.total + tracker.combo_points * tracker.multiplier()


func fresh_run() -> void:
	bails = 0; time = 0.0; done = false; since_done = 0.0; stuck = 0.0
	tracker.reset_run(); brain.restart()


## Ut på banan, i fart om speed_ är mer än noll
func launch(pos: Vector3, speed_: float) -> void:
	place(pos, 0.0)
	calm = 1.0
	if speed_ > 0.0:
		waiting = false
		velocity = (Vector3.FORWARD - ground_n * Vector3.FORWARD.dot(ground_n)).normalized() * speed_


func _physics_process(dt: float) -> void:
	if field == null: return
	calm = maxf(0.0, calm - dt)
	if not waiting and not done: time += dt
	if not coarse or state == State.BAIL:
		_odd = false
		step(dt)
		return
	_odd = not _odd
	if _odd: step(dt * 2.0)
	else: prev_pos = global_position; prev_q = cur_q; prev_recover = recover; prev_flex = flex; prev_focus = focus


## Bara snö ligger under dem, så strålen mot kollisionen behövs inte
func _probe(p: Vector3) -> Array:
	return [field.height(p.x, p.z), field.normal(p.x, p.z)]
