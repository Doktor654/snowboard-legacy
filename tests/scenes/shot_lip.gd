extends TestHarness
func run() -> void:
	main.panel.visible = false
	var k: SnowField.Kicker = main.course.kicker_by_id["big"]
	await at(k.s0 - 14, k.x, 0.0)
	await secs(0.3); await shot("l1")
	var c := Camera3D.new(); main.add_child(c)
	var y: float = main.field.height(k.x, -k.lip)
	c.look_at_from_position(Vector3(k.x + 9, y + 3, -k.lip + 9), Vector3(k.x, y, -k.lip)); c.make_current()
	await secs(0.1); await shot("l2")
