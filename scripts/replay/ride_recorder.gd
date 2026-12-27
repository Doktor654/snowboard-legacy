class_name RideRecorder
extends Node
## Läser av åkaren efter varje bild och skriver till ett eller flera band (RideTape). Ringen håller alltid de senaste
## sekunderna, för filmaren. Fler band kan läggas till med egen takt och egen klocka, som spökets.
## Ligger efter åkarens bild i trädet, så att posen är färdig.

const RING := 1020 ## Bilder: 17 sekunder i 60 per sekund
const STEP := 1.0 / 60.0

var rider: RiderBody
var vis: RiderVisual
var tracker: TrickTracker
var rails: Array[GrindRail] = []
var ring: RideTape
var now := 0.0 ## Sekunder spelad tid, står still i paus
var extra: Array[Dictionary] = [] ## {tape, step, clock (Callable), left, cut}
var _left := 0.0
var _cut := true
var _row := PackedFloat32Array()


func setup(r: RiderBody, v: RiderVisual, k: TrickTracker, rl: Array[GrindRail]) -> void:
	rider = r; vis = v; tracker = k; rails = rl
	_row.resize(RideTape.F.N)
	ring = RideTape.new(v._rot.size(), RING) # bara åkarens egna ben: badrocken lägger till sina sist i skelettet
	r.teleported.connect(func() -> void:
		_cut = true
		for e in extra: e.cut = true)


## Ett band till: clock ger tiden som skrivs, eller mindre än noll när inget ska spelas in
func attach(tape: RideTape, step: float, clock: Callable) -> void:
	extra.append({"tape": tape, "step": step, "clock": clock, "left": 0.0, "cut": true})


func _process(dt: float) -> void:
	if ring == null: return
	now += dt; _left -= dt
	var made := false
	if _left < dt * 0.5: # närmaste bilden, så att takten håller i genomsnitt
		_left = maxf(_left + STEP, 0.0)
		_make(); made = true
		if _cut: _row[RideTape.F.BITS] = float(int(_row[RideTape.F.BITS]) | RideTape.CUT)
		ring.add(now, _row, vis._rot)
		if _cut: _row[RideTape.F.BITS] = float(int(_row[RideTape.F.BITS]) & ~RideTape.CUT)
		_cut = false
	for e in extra:
		var t: float = e.clock.call()
		if t < 0.0:
			e.left = 0.0
			continue
		e.left -= dt
		if e.left >= dt * 0.5: continue
		e.left = maxf(e.left + e.step, 0.0)
		if not made: _make(); made = true
		var b := int(_row[RideTape.F.BITS])
		if e.cut: _row[RideTape.F.BITS] = float(b | RideTape.CUT)
		(e.tape as RideTape).add(t, _row, vis._rot)
		_row[RideTape.F.BITS] = float(b); e.cut = false


func _make() -> void:
	var r := rider; var w := _row
	var p := vis.global_position; var q := vis.global_basis.get_rotation_quaternion(); var h := vis._hips
	w[0] = p.x; w[1] = p.y; w[2] = p.z; w[3] = q.x; w[4] = q.y; w[5] = q.z; w[6] = q.w; w[7] = h.x; w[8] = h.y; w[9] = h.z
	w[10] = r.flex; w[11] = vis._model_end()
	w[12] = r.velocity.x; w[13] = r.velocity.y; w[14] = r.velocity.z
	w[15] = r.lean; w[16] = r.brake; w[17] = r.slash; w[18] = r.laid; w[19] = r.in_powder; w[20] = r.deep; w[21] = r.sunk
	w[22] = r.focus.x; w[23] = r.focus.y; w[24] = r.focus.z
	var on := r.state == RiderBody.State.GRIND
	w[25] = float(r.state | (RideTape.SWITCH if r.switch_stance else 0) | (RideTape.BUTTER if r.butter else 0) | (RideTape.SLIDE if on and r.grind.is_slide() else 0) | (RideTape.WAIT if r.waiting else 0))
	w[26] = float(rails.find(r.grind.rail)) if on else -1.0
	w[27] = float(tracker.total + tracker.combo_points * tracker.multiplier()) if tracker else 0.0
	w[28] = float(r.grab); w[29] = float(Looks.current("board"))
