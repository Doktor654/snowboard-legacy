extends TestHarness
## Jämnhet i 144 bilder/s mot 120 fysiksteg/s: åkaren får aldrig rycka i bild.
const C := preload("res://tests/test_course.gd")
var _p: Array[Vector3] = []
var _worst := {}
var _where := {}
var _st := -1
var _since := 0
var _v := Vector3.INF
var _knocks: Array[float] = [] ## Brädans verkliga fartändring de senaste fysikstegen i en krasch, m/s


func _physics_process(_d: float) -> void:
	if main == null or rider == null or not rider.ragdoll or not rider.ragdoll.active: _v = Vector3.INF; _knocks.clear(); return
	var v: Vector3 = (rider.ragdoll.body.board as RigidBody3D).linear_velocity
	_knocks.append(v.distance_to(_v) if _v != Vector3.INF else 0.0); _v = v
	if _knocks.size() > 4: _knocks.pop_front()


func _process(_d: float) -> void:
	if main == null or rider == null: return
	if rider.state != _st:
		_st = rider.state; _since = 0
	_since += 1
	var c: Camera3D = main.cam
	_p.append(c.global_transform.affine_inverse() * main.vis.global_position)
	if _p.size() > 3: _p.pop_front()
	if _p.size() == 3 and _since > (14 if main.cam.juice.dip.x > 0.05 else 8): # själva nedslaget och kamerans duns (0,1 s) räknas inte, det ska kännas
		var j := (_p[2] - _p[1] * 2.0 + _p[0]).length() * 100.0
		if _knocks.size(): j -= maxf(0.0, _knocks.max() / 144.0 * 100.0 - 0.5) # en verklig stöt mot snön är ingen hackig bild
		var k: String = RiderBody.State.keys()[_st] + ("" if CameraJuice.on() else " utan juice")
		if j > _worst.get(k, 0.0):
			_worst[k] = j; _where[k] = "s%.0f" % -rider.global_position.z

func run() -> void:
	var bails: Array[String] = []
	rider.bailed.connect(func(c: String) -> void: bails.append("%s s%.0f x%.1f" % [c, -rider.global_position.z, rider.global_position.x]))
	rider.teleported.connect(func() -> void: _p.clear(); _since = -4)
	if runs("ride"):
		var bot := RideBot.new(self); bot.way.assign(C.LEFT)
		while -rider.global_position.z < 640.0: await bot.drive()
	if runs("bail"):
		rider.slammed.connect(func(_h: Dictionary) -> void: if CameraJuice.on(): _since = 0) # varje smäll dunsar kameran, precis som ett nedslag
		for m: int in [1, 0]: # utan juice räknas varje bild: då är det bara kroppen och den vanliga kameran
			Game.data.juice = m
			for i in 5:
				await at(330 + i * 20, 3, 9.0 + i * 3.0); await secs(0.3)
				rider.do_bail("test"); await secs(3.0)
		Game.data.juice = 1
	print("  ryck i cm per bild: ", _worst, " ", _where, " bails ", bails)
	for k: String in _worst:
		check(_worst[k] < 2.6, "jämnt: %s (%.2f cm)" % [k, _worst[k]])
