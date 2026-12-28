class_name FollowCamera
extends Camera3D
## Låg följkamera. Följer färdriktningen, aldrig åkarens rotation, och arbetar i åkarens
## interpolerade rum så att den inte släpar efter i hög fart.

var rider: RiderBody
var t: RideTuning
var yaw := 0.0
var _y := 0.0
var _air := 0.0
var _air_goal := 0.0
var _side := 0.0
var _fov := 66.0
var _look := Vector2.ZERO
var _shake := 0.0
var _roll := 0.0
var _pitch := 0.0
var _time := 0.0
var juice := CameraJuice.new()


func setup(r: RiderBody, tuning: RideTuning) -> void:
	rider = r; t = tuning
	near = 0.08; far = 1600.0
	juice.setup(r, tuning)
	r.landed.connect(func(q: RiderBody.Landing, impact: float) -> void:
		if CameraJuice.on(): return # dunsen i stället för darret, och i en bail kommer smällarna för sig
		shake(clampf((impact - 4.0) / 9.0, 0.0, 1.0) + (0.5 if q == RiderBody.Landing.BAIL else 0.0)))
	r.bailed.connect(func(_c: String) -> void: shake(0.3 if CameraJuice.on() else 0.7))
	r.slammed.connect(func(h: Dictionary) -> void: if CameraJuice.on(): shake(0.2 + 0.6 * h.size))
	r.teleported.connect(snap)
	snap()


func shake(a: float) -> void:
	_shake = maxf(_shake, a)


func snap() -> void:
	yaw = rider.heading
	_y = rider.global_position.y
	_air = 0.0; _air_goal = 0.0; _shake = 0.0; _look = Vector2.ZERO; _roll = 0.0
	_side = t.cam_side
	_fov = t.cam_fov
	_pitch = _ground_pitch(rider.global_position)
	juice.clear()
	_apply(rider.global_position, 1.0)


func _ground_pitch(p: Vector3) -> float:
	var d := RiderBody.yaw_dir(yaw)
	var q := p + d * 9.0; var w := p - d * 4.0
	return atan2(rider.field.height(q.x, q.z) - rider.field.height(w.x, w.z), 13.0)


func _process(dt: float) -> void:
	if rider == null or rider.field == null:
		return
	_time += dt
	var p := rider.prev_pos.lerp(rider.global_position, Engine.get_physics_interpolation_fraction())
	p += rider.prev_focus.lerp(rider.focus, Engine.get_physics_interpolation_fraction()) # i en butter bär änden, inte mitten
	var v := rider.velocity
	var flat := Vector2(v.x, v.z).length()
	if flat > 1.5 and rider.state != RiderBody.State.BAIL:
		var k := t.cam_follow * smoothstep(1.0, 6.0, flat) * (0.5 if rider.state == RiderBody.State.AIR else 1.0)
		yaw = lerp_angle(yaw, RiderBody.dir_yaw(v), 1.0 - exp(-k * dt))
	elif rider.state == RiderBody.State.GROUND:
		yaw = lerp_angle(yaw, rider.heading, 1.0 - exp(-1.5 * dt))
	var in_air := rider.state == RiderBody.State.AIR and rider.air_time > 0.15
	_air_goal = lerpf(_air_goal, 1.0 if in_air else 0.0, 1.0 - exp(-7.0 * dt)) # två led: mjuk start
	_air = lerpf(_air, _air_goal, 1.0 - exp(-4.5 * dt))
	_pitch = lerpf(_pitch, _ground_pitch(p), 1.0 - exp(-3.0 * dt))
	_side = lerpf(_side, t.cam_side, 1.0 - exp(-3.0 * dt))
	_fov = lerpf(_fov, t.cam_fov + t.cam_fov_speed * smoothstep(8.0, 26.0, flat), 1.0 - exp(-3.0 * dt))
	_roll = lerpf(_roll, -rider.lean * t.cam_roll if rider.state == RiderBody.State.GROUND else 0.0, 1.0 - exp(-4.0 * dt))
	_shake = move_toward(_shake, 0.0, dt * 2.2)
	var lk := rider.inp.look if rider.state == RiderBody.State.GROUND else Vector2.ZERO
	_look = _look.lerp(lk, 1.0 - exp(-7.0 * dt))
	juice.step(dt)
	_apply(p, dt)


func _apply(p: Vector3, dt: float) -> void:
	_y = lerpf(_y, p.y, 1.0 - exp(-t.cam_vertical * dt))
	_y = clampf(_y, p.y - 0.9, p.y + 0.9)
	var focus := Vector3(p.x, _y, p.z)
	var cy := yaw - _look.x * 2.4
	var dir := RiderBody.yaw_dir(cy)
	var right := dir.cross(Vector3.UP)
	var dist := t.cam_distance + t.cam_air_back * _air
	var slope := _pitch * cos(_look.x * 2.4)
	var h := t.cam_height + 0.5 * _air - _look.y * 0.9
	var pos := focus - dir * dist + Vector3.UP * (h - tan(slope) * dist * 0.85)
	pos -= right * _side
	var ground := rider.field.height(pos.x, pos.z) + 0.6
	if pos.y < ground:
		pos.y = lerpf(pos.y, ground, 1.0) # aldrig in i snön
	var aim := focus + Vector3.UP * (1.0 + 0.1 * _air) - right * _side + dir * 2.0 + Vector3.UP * tan(slope) * 2.0
	if juice.gain > 0.0:
		juice.place(self, pos, aim, _roll)
	else:
		global_position = pos
		look_at(aim, Vector3.UP)
		rotate_object_local(Vector3.BACK, _roll)
	if _shake > 0.0:
		var s := _shake * _shake * t.cam_shake
		rotate_object_local(Vector3.RIGHT, s * 0.10 * sin(_time * 47.0))
		rotate_object_local(Vector3.UP, s * 0.07 * sin(_time * 39.0 + 1.0))
	fov = _fov
