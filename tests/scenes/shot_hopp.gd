extends TestHarness
## Lite vriden i avstampet: samma spakar varje gång, för att jämföra gammal och ny kod. Filmas med --write-movie.
## hopp:spel = spelets kamera, hopp:bak = nära bakifrån, hopp:rad = stillbilder runt avstampet.
## Slow motion runt avstampet.

const RIDES := [ # fart, spak x, spak y, tid innan, tid med A, goofy
	[12.0, 0.6, 0.0, 0.5, 0.12, true], [12.0, -0.6, 0.0, 0.5, 0.12, true], [12.0, 0.35, 0.0, 0.5, 0.45, true], [12.0, 0.0, 0.5, 0.5, 0.2, true], [12.0, 0.6, 0.0, 0.5, 0.12, false]]
var near: Camera3D
var _d := Vector3.FORWARD
var _p := Vector3.ZERO


func before() -> void:
	main.course_id = "hill"
	Game.data.goofy = true
	Game.data.look = Looks.DEFAULT.merged({"under": 21, "jacket": 9, "pants": 9, "hat": 13, "board": 19}, true)


func _process(dt: float) -> void:
	if near == null or main.vis == null: return
	var v := rider.velocity; v.y = 0
	if v.length() > 1.0: _d = _d.slerp(v.normalized(), 1.0 - exp(-3.0 * dt)).normalized() if _d.dot(v) > 0.0 else v.normalized()
	var p := rider.prev_pos.lerp(rider.global_position, Engine.get_physics_interpolation_fraction())
	_p = Vector3(p.x, lerpf(_p.y, p.y, 1.0 - exp(-14.0 * dt)) if absf(_p.y - p.y) < 1.5 else p.y, p.z)
	near.look_at_from_position(_p - _d * 3.3 + Vector3.UP * 1.35 + _d.cross(Vector3.UP) * 0.35, _p + Vector3.UP * 0.8)


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	if part != "spel":
		near = Camera3D.new(); near.fov = 46.0; near.near = 0.05; near.far = 1600.0; near.process_priority = 0; main.add_child(near); near.make_current()
	var n := 0
	for r: Array in RIDES:
		Game.data.goofy = r[5]
		await at(60.0, 0.0, r[0]); _d = Vector3.FORWARD
		left(r[1], r[2]); await secs(r[3])
		button(JOY_BUTTON_A, true); await secs(r[4] - 0.05)
		if part != "rad": Engine.time_scale = 0.2
		await secs(0.05); button(JOY_BUTTON_A, false)
		await until(func() -> bool: return rider.state == RiderBody.State.AIR, 1.0); left(0)
		if part == "rad":
			for i in 6:
				await shot("hopp_%s_%d_%d" % [OS.get_environment("NAMN"), n, i]); await ticks(1 if i < 2 else [0, 0, 5, 12, 18, 0][i])
		await until(func() -> bool: return rider.air_time > 0.3, 1.0); Engine.time_scale = 0.5
		await until(func() -> bool: return rider.state != RiderBody.State.AIR, 3.0); await secs(0.3); Engine.time_scale = 1.0; await secs(0.4)
		n += 1
