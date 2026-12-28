class_name TestHarness
extends Node
## Matar in riktiga joypad-händelser och stegar spelet. Körs av tests/run.gd.

var main: Node3D
var rider: RiderBody
var fails: Array[String] = []
var passed := 0
var part := "" ## Delsvit, tom = allt
var log_lines: Array[String] = []
var pad := 0 ## Handkontrollen som testet låtsas vara


## Stora hoppet och starten på långa räcket på The Hill, så att testen följer med när banan byggs om
var stora: SnowField.Kicker:
	get: return main.course.kicker_by_id["big"]
var langa: float:
	get: return -main.course.rail_by_id["long"].points[0].z


## Flyttar spelets handkontroll till ett eget nummer, så att en riktig kontroll inte stör fönsterkörningar
func own_pad() -> void:
	pad = 7
	for a in InputMap.get_actions():
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				var n := e.duplicate() as InputEvent
				n.device = pad
				InputMap.action_erase_event(a, e)
				InputMap.action_add_event(a, n)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		fails.append(what)
	print(("  ok   " if ok else "  FAIL ") + what)


func axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = pad; e.axis = a; e.axis_value = v
	Input.parse_input_event(e)


func left(x: float, y := 0.0) -> void:
	axis(JOY_AXIS_LEFT_X, x); axis(JOY_AXIS_LEFT_Y, y)


func right(x: float, y := 0.0) -> void:
	axis(JOY_AXIS_RIGHT_X, x); axis(JOY_AXIS_RIGHT_Y, y)


func button(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = pad; e.button_index = b; e.pressed = down
	Input.parse_input_event(e)


func trig(a: JoyAxis, v: float) -> void:
	axis(a, v)


func neutral() -> void:
	left(0); right(0)
	axis(JOY_AXIS_TRIGGER_LEFT, 0); axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	for b: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_BACK]:
		button(b, false)


func ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func secs(s: float) -> void:
	await ticks(int(s * 120.0))


func at(s: float, x: float, spd := 0.0, sw := false) -> void:
	neutral()
	await ticks(2)
	rider.place(Vector3(x, 0, -s), 0.0, sw)
	if spd > 0.0:
		rider.waiting = false
		var n := rider.ground_n
		var f := Vector3.FORWARD
		rider.velocity = (f - n * f.dot(n)).normalized() * spd


## Väntar tills villkoret gäller, högst max_s sekunder
func until(cond: Callable, max_s: float) -> bool:
	for i in int(max_s * 120.0):
		if cond.call():
			return true
		await get_tree().physics_frame
	return false


func shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(("res://shots/%s.png" if OS.has_feature("editor") else "user://%s.png") % file)


func runs(p: String) -> bool:
	return part == "" or part == p
