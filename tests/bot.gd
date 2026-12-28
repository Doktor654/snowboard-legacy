class_name RideBot
extends RefCounted
## Styr mot vägpunkter (s, x) med vänster spak, balanserar på rails. Används i tester.

var h: TestHarness
var way: Array[Vector2] = []
var jumps: Array[float] = [] ## s där A släpps
var tuck := false
var calm := false ## Släpper spaken strax före avstampet, så att ingen uppvridning kommer med


func _init(harness: TestHarness) -> void:
	h = harness


func target(s: float) -> float:
	for i in range(1, way.size()):
		if s < way[i].x:
			return lerpf(way[i - 1].y, way[i].y, smoothstep(way[i - 1].x, way[i].x, s))
	return way[-1].y


## Ett tick. Rör inte spaken i luften.
func drive() -> void:
	var r := h.rider
	var p := r.global_position
	match r.state:
		RiderBody.State.GRIND:
			var g := r.grind
			h.left(clampf(-(g.balance * 2.5 + g.balance_v * 1.2), -1, 1))
		RiderBody.State.GROUND:
			var v := maxf(r.speed(), 4.0)
			var look := clampf(v * 0.7, 5.0, 20.0 if calm else 13.0) # i hög fart ser man längre fram, annars vobblar den
			var want := RiderBody.dir_yaw(Vector3(target(-p.z + look) - p.x, 0, -look))
			var e := angle_difference(r.heading, want)
			h.left(clampf(-e * 2.6, -1, 1), -0.8 if (tuck and absf(e) < 0.15) or v < 6.0 else 0.0)
		_:
			h.left(0)
	if jumps.size():
		var s := -p.z
		if s > jumps[0]:
			h.button(JOY_BUTTON_A, false)
			jumps.pop_front()
		elif s > jumps[0] - maxf(7.0, 0.62 * r.speed()):
			h.button(JOY_BUTTON_A, true)
			if calm and s > jumps[0] - 0.4 * r.speed(): h.left(0)
	await h.ticks(1)
