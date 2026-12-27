extends TestHarness
## sh tools/shot.sh radio : skylten när radion pratar, och raderna i inställningarna

func run() -> void:
	await secs(0.5)
	var k: SnowField.Kicker = main.course.kicker_by_id["big"]
	await at(k.s0 - 60, k.x, 16.0)
	var r: Radio = main.hud.sound.radio
	var c: Array[Dictionary] = [Radio.data().clips.filter(func(x: Dictionary) -> bool: return x.id == "d_mandag")[0]]
	r.talk(c); await secs(0.6); await shot("v_radio_skylt")
	r.cut(); await secs(0.4)
	main.menu.open_pause(); main.menu.front.visit("settings"); await get_tree().create_timer(0.5).timeout
	(main.menu._list.get_children().filter(func(x: Button) -> bool: return x.text.begins_with("Radio language"))[0] as Button).grab_focus()
	await get_tree().create_timer(0.3).timeout; await shot("v_radio_meny")
	main.menu.close()
