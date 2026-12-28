extends TestHarness
## Bilder från The Hill: --shot hill:<del>. bild = fasta kameror, uppe = hela backen från luften

func look(n: String, from: Vector3, to: Vector3, fov := 60.0) -> void: ## x, meter över marken, s
	var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = fov
	var f: SnowField = main.field
	c.look_at_from_position(Vector3(from.x, f.height(from.x, -from.z) + from.y, -from.z), Vector3(to.x, f.height(to.x, -to.z) + to.y, -to.z)); c.make_current()
	await secs(0.2); await shot("hill_" + n); c.queue_free()


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	match part.get_slice("_", 0):
		"mega": await _mega_look()
		"alla": await _all()
	Game.quit()


func _mega_look() -> void:
	await at(640, 0)
	await look("m1_ansats", Vector3(0, 3.0, 655), Vector3(0, 3, 718), 65)
	await look("m1_lapp", Vector3(-14, 7, 706), Vector3(-6, 0, 760), 70)
	await look("m1_nedifran", Vector3(9, 3, 806), Vector3(-3, 4, 730), 62)
	await look("m1_gubben", Vector3(-10, 5, 724), Vector3(-29, 7, 744), 65)
	await at(940, 0)
	await look("m2_ansats", Vector3(0, 3.0, 950), Vector3(0, 3, 1012), 65)
	await look("m2_lapp", Vector3(15, 8, 998), Vector3(6, 0, 1060), 70)
	await look("m2_nedifran", Vector3(-9, 3, 1110), Vector3(4, 4, 1025), 62)


func _all() -> void:
	for a: Array in [["r_mitten", Vector3(4, 4, 272), Vector3(-1, 0, 305)], ["r_long", Vector3(-6, 4, 584), Vector3(1, 0, 625)], ["r_ormen", Vector3(5, 6, 880), Vector3(0, 0, 925)], ["r_trossen", Vector3(11, 5, 700), Vector3(17, 0, 745)],
			["r_mormor", Vector3(-12, 5, 990), Vector3(-18, 0, 1035)], ["stora", Vector3(-1, 6, 384), Vector3(-6, 0, 430)], ["mal", Vector3(4, 6, 1140), Vector3(0, 2, 1185)], ["uppifran", Vector3(30, 60, 640), Vector3(0, 0, 780)]]:
		await at(a[1].z, a[1].x); await look(a[0], a[1], a[2], 65)
