class_name GrindState
extends RefCounted
## Balans och rörelse på ett rail.

enum Result {ON, END, SLIP, BAIL}

var rail: GrindRail
var dist := 0.0
var spd := 0.0 ## Längs railen, med tecken
var lat := 0.0
var balance := 0.0 ## -1..1, negativt = vänster
var balance_v := 0.0
var time := 0.0
var turn := 0.0 ## Brädans vinkel mot färdriktningen
var turn_to := 0.0
var turn_v := 0.0 ## Hur fort brädan vrids just nu
var end := 0.0 ## Änden som bär: 1 = brädans nos, -1 = svansen, 0 = mitten
var nose := false ## Och om det är den främre änden
var shift := 0.0 ## Så långt brädan skjutits längs sig själv, meter
var turned := 0.0 ## Hållet man senast vred brädan på räcket, 0 = inte alls
var over := false ## Kom in med bakänden över räcket: lipslide i stället för boardslide
var _seed := 0.0
const REACH := 0.55


func start(b: RiderBody, r: GrindRail) -> void:
	rail = r
	dist = r.closest(b.global_position)
	var tg := r.tangent(dist)
	var full := Vector3(b.velocity.x, minf(b.velocity.y, 0.0) * 0.3, b.velocity.z).length()
	spd = full * signf(b.velocity.dot(tg))
	var right := _travel().cross(Vector3.UP).normalized()
	lat = (b.global_position - r.at(dist)).dot(right)
	time = 0.0
	turn = wrapf(RiderBody.dir_yaw(-Basis(b.cur_q).z) - RiderBody.dir_yaw(_travel()), -PI, PI)
	# närmaste kvarts varv: 0/180 = 50-50, +-90 = boardslide
	turn_to = roundf(turn / (PI * 0.5)) * PI * 0.5
	end = 0.0; shift = 0.0; over = false; turned = 0.0
	if is_slide():
		var from := (b.left_at - r.at(r.closest(b.left_at))).dot(right) # sidan man hoppade från
		var front := (-Basis(b.cur_q).z).dot(right) * (-1.0 if b.switch_stance else 1.0)
		over = absf(from) > 0.35 and from * front > 0.0
	balance = clampf(lat * 0.5 + randf_range(-0.12, 0.12), -0.35, 0.35)
	balance_v = 0.0
	turn_v = 0.0
	_seed = randf() * 100.0


func _travel() -> Vector3:
	return rail.tangent(dist) * (signf(spd) if spd != 0.0 else 1.0)


func is_slide() -> bool:
	return absf(sin(turn_to)) > 0.5


func fall_dir() -> Vector3:
	return _travel().cross(Vector3.UP).normalized() * signf(balance)


func step(b: RiderBody, dt: float) -> Result:
	time += dt
	var t := b.t
	var tg := rail.tangent(dist)
	spd += -9.8 * tg.y * dt
	spd = move_toward(spd, 0.0, t.grind_friction * dt)
	if absf(spd) < 1.0: # fastna aldrig på ett rail
		spd = signf(spd if spd != 0.0 else -tg.y) * 1.0
	dist += spd * dt
	lat = lerpf(lat, 0.0, 1.0 - exp(-12.0 * dt))
	if b.inp.tweak_edge != 0:
		turn_to -= b.inp.tweak_edge * PI * 0.5; turned = -signf(b.inp.tweak_edge)
	var was := turn
	turn = lerpf(turn, turn_to, 1.0 - exp(-t.rail_turn_speed * dt))
	turn_v = (turn - was) / dt
	_end_step(b, dt)
	var travel := _travel()
	b.velocity = travel * absf(spd)
	b.heading = RiderBody.dir_yaw(travel)
	var right := travel.cross(Vector3.UP).normalized()
	b.global_position = rail.at(clampf(dist, 0.0, rail.length)) + right * lat + Vector3.UP * 0.02 + travel.rotated(Vector3.UP, turn) * shift
	# balans: omvänd pendel som blir svårare med tiden, lugnare på bred box
	var ease_in := smoothstep(0.0, 0.5, time)
	var hard := (t.press_harder if end != 0.0 else 1.0) * (0.55 if rail.kind == GrindRail.Kind.BOX else 1.0) * (1.0 + t.balance_harder * time) * ease_in
	var noise := sin(time * 2.3 + _seed) + 0.6 * sin(time * 5.1 + _seed * 2.0)
	balance_v += (balance * t.balance_fall * 3.0 * hard + noise * t.balance_wobble * hard \
		+ b.inp.steer.x * t.balance_control) * dt
	balance_v *= exp(-1.6 * dt)
	balance += balance_v * dt
	b.steer_s = b.inp.steer.x
	b.lean = balance * 0.5
	if absf(balance) >= 1.0:
		return Result.BAIL if absf(balance_v) > t.balance_bail_rate else Result.SLIP
	if dist <= 0.0 or dist >= rail.length:
		return Result.END
	return Result.ON


## Spaken framåt lägger vikten på främre änden, bakåt på den bakre. På tvären skjuts brädan så att räcket hamnar under änden.
func _end_step(b: RiderBody, dt: float) -> void:
	var y := b.inp.steer.y
	if absf(y) < (0.35 if end != 0.0 else 0.55) or time < 0.12: end = 0.0
	else:
		nose = y < 0.0
		end = 1.0 if nose else -1.0
		if (b.switch_stance if is_slide() else cos(turn_to) < 0.0): end = -end
	shift = lerpf(shift, -end * REACH if is_slide() else 0.0, 1.0 - exp(-11.0 * dt))


func orientation() -> Quaternion:
	var tr := _travel()
	var right := tr.cross(Vector3.UP).normalized()
	var up := right.cross(tr).normalized()
	var base := Basis(right, up, -tr)
	return base.get_rotation_quaternion() * Quaternion(Vector3.UP, turn)
