extends TestHarness
## Tecknad stil och kraschfärgen: av/på byter hela världen, och färgen kommer alltid tillbaka

func tree_shader() -> String:
	return Scenery._mats["needle"].shader.resource_path.get_file()

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var c: Comic = main.comic; var a: Atmosphere = main.atmo
	check(c.visible and tree_shader() == "prop_toon.gdshader" and a.sky.get_shader_parameter("toon") == 1.0, "på från start: tusch, granar och himmel")
	var tint: Variant = Scenery._mats["needle"].get_shader_parameter("tint")
	main.menu.open_pause(); main.menu._settings()
	var b: Button = null
	for k in main.menu._list.get_children(): if k is Button and "Cartoon" in k.text: b = k
	check(b != null and "On" in b.text, "knappen finns i Settings")
	b.grab_focus(); await get_tree().process_frame
	button(JOY_BUTTON_A, true); await get_tree().create_timer(0.06).timeout; button(JOY_BUTTON_A, false); await get_tree().create_timer(0.06).timeout
	check(not Game.data.toon and not c.visible and tree_shader() == "prop.gdshader" and a.sky.get_shader_parameter("toon") == 0.0, "av ger tillbaka allt som förut (%s)" % b.text.replace("\n", " "))
	check(Scenery._mats["needle"].get_shader_parameter("tint") == tint, "granarnas värden följer med")
	c.enable(true); check(c.visible and tree_shader() == "prop_toon.gdshader", "på igen")
	main.menu.close()
	await at(120, 0, 14.0); await secs(0.3)
	check(a.numb == 0.0, "full färg i vanlig åkning")
	rider.do_bail("test"); await secs(0.25)
	check(a.numb == 1.0, "färgen är borta vid krasch")
	await until(func() -> bool: return rider.state != RiderBody.State.BAIL, 8.0); await secs(1.1)
	check(a.numb == 0.0 and (a.post.material as ShaderMaterial).get_shader_parameter("numb") == 0.0, "färgen är tillbaka när hen är uppe")
	rider.do_bail("test"); await secs(0.2); main.session.restart_top(); await secs(1.1)
	check(a.numb == 0.0, "omstart mitt i en krasch ger också färgen tillbaka")
	await at(60, 0, 8.0); await secs(0.4)
	check(a.rush == 0.0, "inga fartstreck i låg fart")
	await at(60, 0, 24.0); await secs(0.5)
	check(a.rush > 0.3 and (a.post.material as ShaderMaterial).get_shader_parameter("rush") == a.rush, "fartstreck när det går fort (%.1f)" % a.rush)
	c.enable(false); await secs(0.5)
	check(a.rush == 0.0 and (a.post.material as ShaderMaterial).get_shader_parameter("rush") == 0.0, "borta när Cartoon är av")
	c.enable(true)
