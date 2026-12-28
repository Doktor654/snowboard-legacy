extends Node3D
## Sätter ihop världen. `--test-slope` ger den grå testslänten.

var field: SnowField
var terrain: Terrain
var rider: RiderBody
var cam: FollowCamera
var panel: DebugPanel
var rails: Array[GrindRail] = []
var course: Course
var test_slope := false
var course_id := "" ## Tom = den bana spelaren valt
var vis: RiderVisual
var lamp: Headlamp
var atmo: Atmosphere
var menu: Menu
var hud: Hud
var session: Session
var graffiti: Graffiti
var comic: Comic
var scenery: Scenery
var rivals: Rivals
var contest: Contest
var talk: RivalTalk
var fps: FpsLabel
var recorder: RideRecorder
var film: Film
var ghost: Ghost
var riders := -1 ## Andra åkare i tester: antal, -1 = som inställningen (tester börjar tomma)


func _ready() -> void:
	if test_slope:
		_build_test_slope()
	else:
		_build_course()
	rider = RiderBody.new()
	add_child(rider)
	rider.setup(field, rails, Game.tuning)
	rider.place(course.start_pos() if course else Vector3(0, 0, -5), 0.0)
	if course:
		session = Session.new()
		add_child(session)
		session.setup(rider, course)
		session.restart_top()
	vis = RiderVisual.new()
	vis.rider = rider
	add_child(vis)
	lamp = Headlamp.new()
	lamp.setup(vis); lamp.mine = true
	var fx := SnowFx.new()
	add_child(fx)
	fx.setup(rider, terrain, vis)
	if session:
		atmo.rider = rider
		if scenery is Street: scenery.rider = rider
		comic = Comic.new()
		add_child(comic)
		comic.setup(rider, vis, atmo, terrain, scenery)
		graffiti = Graffiti.new()
		add_child(graffiti)
		graffiti.setup(rider, terrain, session.tracker, fx)
		rivals = Rivals.new()
		add_child(rivals)
		rivals.setup(rider, session, terrain, comic, scenery)
		contest = Contest.new()
		add_child(contest)
		contest.setup(session, rivals)
	cam = FollowCamera.new()
	add_child(cam)
	cam.setup(rider, Game.tuning)
	cam.make_current()
	if rivals:
		if riders > 0: rivals.start(riders)
		elif riders < 0 and not Game.testing: rivals.enable(Game.data.riders)
	if session:
		var sound := Sound.new()
		add_child(sound)
		sound.setup(rider)
		sound.boombox.bodies.append(func() -> RiderVisual: return vis)
		hud = Hud.new()
		add_child(hud)
		hud.setup(session, sound)
		hud.add_contest(contest)
		menu = Menu.new()
		add_child(menu)
		menu.hud = hud
		menu.setup(session, sound, atmo)
		menu.graffiti = graffiti
		menu.comic = comic
		menu.rivals = rivals
		menu.set_contest(contest)
		talk = RivalTalk.new()
		add_child(talk)
		talk.setup(rider, session, rivals, contest, hud)
		fps = FpsLabel.new()
		add_child(fps)
		menu.fps = fps
		menu.look_changed.connect(func() -> void: vis.apply_look(Game.data.look); get_tree().call_group("headlamp", "fit"))
		menu.lamp = lamp
		var flag := MarkerFlag.new()
		add_child(flag)
		session.marker_changed.connect(flag.place)
		recorder = RideRecorder.new(); add_child(recorder) # sist, efter att åkaren ritats
		recorder.setup(rider, vis, session.tracker, rails)
		film = Film.new(); add_child(film)
		film.setup(self, recorder, fx)
		menu.film = film
		ghost = Ghost.new(); add_child(ghost)
		ghost.setup(self, recorder)
		menu.ghost = ghost
		if not Game.testing:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		menu.start.call_deferred()
	panel = DebugPanel.new()
	panel.rider = rider
	add_child(panel)


## Släpp delade resurser så att spelet stänger rent
func _exit_tree() -> void:
	Scenery.free_shared()
	Style.free_shared()
	RiderVisual.free_shared()
	SnowFx.free_shared()


func _build_course() -> void:
	course = Course.new()
	course.id = course_id if course_id else str(Game.data.course)
	if not Course.LIST.has(course.id): course.id = "hill"
	add_child(course)
	Atmosphere.choose(course.id)
	field = course.load_field()
	course.build_rails()
	rails = course.rails
	_ground_and_light()
	match course.id:
		"street": scenery = Street.new()
		"berget": scenery = Mountain.new()
		_: scenery = Scenery.new()
	add_child(scenery)
	scenery.build(course)
	if Atmosphere.night: # åkarens eget ljus träffar bara lager 1, världen flyttas till lager 2
		for root: Node in [scenery, terrain, course]:
			for q: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false): q.layers = 2


func _build_test_slope() -> void:
	field = SnowField.new()
	field.setup(PackedVector2Array([Vector2(-60, 4), Vector2(0, 8), Vector2(40, 17), Vector2(420, 17), Vector2(480, 3), Vector2(700, 3)]), 500.0)
	field.add_kicker(130, -8, 9, 1.7, 7, 14, 5)
	field.add_kicker(230, 0, 14, 3.6, 16, 28, 7)
	_ground_and_light()
	for i in 24: # grå lådor som riktmärken
		var side := -1.0 if i % 2 == 0 else 1.0
		var s := 30.0 + i * 16.0
		_box(Vector3(side * 12.0, field.height(side * 12.0, -s) + 0.6, -s))
	_rail(300, 6, 14, 0.55, GrindRail.Kind.RAIL)
	_rail(340, -6, 9, 0.45, GrindRail.Kind.BOX)


func _ground_and_light() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/snow.gdshader")
	for n: String in ["fine", "wind", "broken"]:
		m.set_shader_parameter(n + "_tex", load("res://assets/textures/snow_%s.png" % n))
	m.set_shader_parameter("sun_dir", Atmosphere.sun_dir())
	terrain = Terrain.new()
	add_child(terrain)
	terrain.build(field, m)
	atmo = Atmosphere.new()
	add_child(atmo)


func _box(p: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 2
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.2, 1.6, 1.2)
	c.shape = sh
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sh.size
	mi.mesh = bm
	b.add_child(c); b.add_child(mi)
	b.position = p
	add_child(b)


func _rail(s: float, x: float, len_m: float, h: float, kind: GrindRail.Kind) -> void:
	var r := GrindRail.new()
	var a := Vector3(x, field.height(x, -s) + h, -s)
	var b := Vector3(x, field.height(x, -s - len_m) + h, -s - len_m)
	r.setup(PackedVector3Array([a, b]), kind, 0.05 if kind == GrindRail.Kind.RAIL else 0.3, "test")
	add_child(r)
	rails.append(r)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.1 if kind == GrindRail.Kind.RAIL else 0.6, 0.1, a.distance_to(b))
	mi.mesh = bm
	add_child(mi)
	mi.look_at_from_position((a + b) * 0.5 - Vector3.UP * 0.05, b)
