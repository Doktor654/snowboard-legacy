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
var _seed := 0.0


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
		turn_to -= b.inp.tweak_edge * PI * 0.5
	var was := turn
	turn = lerpf(turn, turn_to, 1.0 - exp(-t.rail_turn_speed * dt))
	turn_v = (turn - was) / dt
	var travel := _travel()
	b.velocity = travel * absf(spd)
	b.heading = RiderBody.dir_yaw(travel)
	var right := travel.cross(Vector3.UP).normalized()
	b.global_position = rail.at(clampf(dist, 0.0, rail.length)) + right * lat + Vector3.UP * 0.02
	# balans: omvänd pendel som blir svårare med tiden, lugnare på bred box
	var ease_in := smoothstep(0.0, 0.5, time)
	var hard := (0.55 if rail.kind == GrindRail.Kind.BOX else 1.0) * (1.0 + t.balance_harder * time) * ease_in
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


func orientation() -> Quaternion:
	var tr := _travel()
	var right := tr.cross(Vector3.UP).normalized()
	var up := right.cross(tr).normalized()
	var base := Basis(right, up, -tr)
	return base.get_rotation_quaternion() * Quaternion(Vector3.UP, turn)
