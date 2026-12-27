class_name TapeBody
extends RiderBody
## En åkare utan fysik: bär bara de värden från bandet som snösprutet, ljudet och tuschen läser av. Den riktiga åkaren rörs aldrig.

var _rails: Array[GrindRail] = []


func setup_tape(f: SnowField, tuning: RideTuning, rl: Array[GrindRail]) -> void:
	field = f; t = tuning; _rails = rl; waiting = false
	process_mode = PROCESS_MODE_DISABLED


func put(tape: RideTape, f: RideTape.Frame) -> void:
	var G := RideTape.F
	state = f.state as State
	cur_q = f.q; prev_q = f.q; velocity = f.vel; focus = f.focus; prev_focus = f.focus
	flex = f.flex; prev_flex = f.flex; press_end = f.end
	lean = tape.mixed(f, G.LEAN); brake = tape.mixed(f, G.BRAKE); slash = tape.mixed(f, G.SLASH); laid = tape.mixed(f, G.LAID)
	in_powder = tape.mixed(f, G.POWDER); deep = tape.mixed(f, G.DEEP); sunk = tape.mixed(f, G.SUNK); prev_sunk = sunk
	butter = f.bits & RideTape.BUTTER != 0; switch_stance = f.bits & RideTape.SWITCH != 0; waiting = f.bits & RideTape.WAIT != 0
	global_position = f.pos + Vector3.UP * sunk; prev_pos = global_position
	ground_n = field.normal(f.pos.x, f.pos.z)
	var r := int(tape.get_f(f.i, G.RAIL))
	grind.rail = _rails[r] if r >= 0 and r < _rails.size() else null
	grind.turn_to = PI * 0.5 if f.bits & RideTape.SLIDE else 0.0
