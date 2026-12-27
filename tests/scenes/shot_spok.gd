extends TestHarness
## Spöket: ett åk blir spöke, sedan åks samma väg bredvid. spok:backe, spok:gata, spok:berg. Med _bild sparas stillbilder,
## annars för --write-movie. Skriver ut bildnumren att klippa vid.

const HILL: Array[Vector2] = [Vector2(0, 0), Vector2(42, 0), Vector2(88, 11), Vector2(142, -9), Vector2(186, -8), Vector2(236, -8), Vector2(256, -9.4), Vector2(300, -9.5), Vector2(338, -9), Vector2(394, -8), Vector2(470, -8), Vector2(800, 0)]
const TOWN: Array[Vector2] = [Vector2(0, 0), Vector2(150, 2), Vector2(196, 0), Vector2(320, 0), Vector2(600, 0)]
var still := false

func before() -> void:
	still = part.ends_with("_bild"); part = part.trim_suffix("_bild")
	main.course_id = {"gata": "street", "berg": "berget"}.get(part, "hill")
	Game.data.goofy = true
	Game.data.look = Looks.DEFAULT.merged({"under": 21, "jacket": 9, "pants": 9, "hat": 13, "board": 19}, true)


func run() -> void:
	main.panel.visible = false
	var g: Ghost = main.ghost; var to := {"gata": 230.0, "berg": 200.0}.get(part, 250.0) as float
	await _go(0.0, to, false)
	g._use(g.run.clip(g.run.first(), g.run.last()), 2400, 60.0, (Game.data.look as Dictionary).duplicate())
	print("  spöke: %d bilder, %.1f s, start bild %d" % [g.tape.count, g.tape.last(), Engine.get_frames_drawn()])
	await _go(2.2, to - 8.0, true)
	print("  klart bild ", Engine.get_frames_drawn())


func _go(side: float, to: float, seen: bool) -> void:
	neutral(); main.session.restart_top(); await secs(0.6)
	var bot := RideBot.new(self)
	for p: Vector2 in (TOWN if part == "gata" else HILL):
		if part == "berg": bot.way.append(Vector2(p.x, main.field.center(p.x) + side * smoothstep(0.0, 40.0, p.x)))
		else: bot.way.append(p + Vector2(0, side * smoothstep(0.0, 40.0, p.x)))
	bot.tuck = seen # spöket åker upprätt, så att man hinner ikapp det
	var n := 0; var k := 0
	while -rider.global_position.z < to and n < 120 * 40:
		n += 1
		if seen and n == 200: rider.velocity *= 0.45 # en seg start, så att det finns något att ta igen
		await bot.drive()
		if seen and still and n % 240 == 150: await shot("spok_%s_%02d" % [part, k]); k += 1
	neutral()
