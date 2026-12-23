class_name RiderInput
extends RefCounted
## Läser Input Map en gång per fysiktick. Egen radiell dödzon, inget försvinner på vägen.

enum Grab {NONE = -1, NOSE, TAIL, MELON, INDY, METHOD, MUTE, STALEFISH, SEATBELT, ROCKET, DRACULA, TRUCK, JAPAN, NUCLEAR, ROAST, CRAIL}
const GRAB_NAMES: Array[String] = ["Nose", "Tail", "Melon", "Indy", "Method", "Mute", "Stalefish", "Seatbelt",
	"Rocket Air", "Bloody Dracula", "Truck Driver", "Japan", "Nuclear", "Roast Beef", "Crail"]
## RB ger det svårare greppet åt samma håll
const STYLED := {Grab.NOSE: Grab.ROCKET, Grab.TAIL: Grab.DRACULA, Grab.MELON: Grab.TRUCK, Grab.MUTE: Grab.JAPAN, Grab.METHOD: Grab.NUCLEAR,
	Grab.STALEFISH: Grab.ROAST, Grab.INDY: Grab.CRAIL}
## Vinkel i grader, 0 = höger, medurs neråt
const GRAB_ANGLES := {0.0: Grab.INDY, 45.0: Grab.SEATBELT, 90.0: Grab.TAIL, 135.0: Grab.STALEFISH,
	180.0: Grab.MELON, 225.0: Grab.METHOD, 270.0: Grab.NOSE, 315.0: Grab.MUTE}

var t: RideTuning
var steer := Vector2.ZERO ## x höger, y bakåt
var look := Vector2.ZERO
var tweak := 0.0 ## -1 = LT, 1 = RT
var tweak_edge := 0 ## Ny tryckning denna tick
var jump := false
var jump_pressed := false
var jump_released := false
var revert_pressed := false
var style := false ## RB: svårare grepp i luften, lägger ner svängen på snön
var grab: Grab = Grab.NONE
var enabled := true
var _cand: Grab = Grab.NONE
var _cand_time := 0.0
var _held: Grab = Grab.NONE
var _tw_armed := true
var _ignore_jump := false
var _ignore_revert := false


static func raw_left() -> Vector2:
	return Vector2(Input.get_action_raw_strength("steer_right") - Input.get_action_raw_strength("steer_left"),
		Input.get_action_raw_strength("lean_back") - Input.get_action_raw_strength("lean_forward"))


static func raw_right() -> Vector2:
	return Vector2(Input.get_action_raw_strength("grab_right") - Input.get_action_raw_strength("grab_left"),
		Input.get_action_raw_strength("grab_down") - Input.get_action_raw_strength("grab_up"))


func poll(dt: float) -> void:
	if not enabled:
		steer = Vector2.ZERO; look = Vector2.ZERO; tweak = 0.0; tweak_edge = 0
		jump = false; jump_pressed = false; jump_released = false; revert_pressed = false; style = false
		grab = Grab.NONE; _cand = Grab.NONE
		return
	steer = _dead(raw_left(), t.stick_deadzone)
	var rs := raw_right()
	look = _dead(rs, t.stick_deadzone)
	var down := Input.is_action_pressed("jump")
	if _ignore_jump: # knappen som stängde menyn ska inte bli en ollie
		_ignore_jump = down
		down = false
	jump_pressed = down and not jump
	jump_released = jump and not down
	jump = down
	revert_pressed = Input.is_action_just_pressed("revert") and not _ignore_revert # B stängde menyn: ingen revert
	_ignore_revert = false
	tweak = Input.get_action_raw_strength("tweak_right") - Input.get_action_raw_strength("tweak_left")
	tweak_edge = 0
	if absf(tweak) > 0.5 and _tw_armed:
		tweak_edge = int(signf(tweak)); _tw_armed = false
	elif absf(tweak) < 0.25:
		_tw_armed = true
	var was := style
	style = Input.is_action_pressed("style")
	_poll_grab(rs, dt)
	if style and grab != Grab.NONE and (not was or grab != _held): grab = STYLED.get(grab, grab)
	_held = grab


func swallow() -> void:
	_ignore_jump = true; _ignore_revert = true
	jump = false


func _dead(v: Vector2, dz: float) -> Vector2:
	var l := v.length()
	if l <= dz:
		return Vector2.ZERO
	return v / l * minf((l - dz) / (0.96 - dz), 1.0)


## En grab låses när spaken legat still i en zon ett ögonblick, och behålls tills spaken släpps.
func _poll_grab(rs: Vector2, dt: float) -> void:
	var l := rs.length()
	if grab != Grab.NONE:
		if l < t.grab_release:
			grab = Grab.NONE; _cand = Grab.NONE; _cand_time = 0.0
		return
	var z := zone(rs, t.grab_deadzone, t.grab_zone_margin_deg)
	if z == Grab.NONE or z != _cand:
		_cand = z; _cand_time = 0.0
		return
	_cand_time += dt
	if _cand_time >= t.grab_settle:
		grab = z


static func zone(rs: Vector2, dz: float, margin_deg: float) -> Grab:
	if rs.length() < dz:
		return Grab.NONE
	var a := fposmod(rad_to_deg(rs.angle()), 360.0)
	var c := fposmod(roundf(a / 45.0) * 45.0, 360.0)
	if absf(rad_to_deg(angle_difference(deg_to_rad(a), deg_to_rad(c)))) > 22.5 - margin_deg * 0.5:
		return Grab.NONE # mellan två zoner: hellre ingen grab än fel grab
	return GRAB_ANGLES[c]
