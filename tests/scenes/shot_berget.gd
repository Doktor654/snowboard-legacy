extends TestHarness
## Berget: --shot berget:form (uppifrån, del för del), berget:spot (från åkaren vid varje del)

func before() -> void:
	main.course_id = "berget"


func run() -> void:
	main.panel.visible = false; main.hud.visible = false
	await secs(0.3)
	call(part if part else "form"); await done


signal done

func look(n: String, from: Vector3, to: Vector3, fov := 55.0) -> void: ## x, meter över marken, s
	var c := Camera3D.new(); main.add_child(c); c.far = 3000; c.fov = fov
	var f: SnowField = main.field
	c.look_at_from_position(Vector3(from.x, f.height(from.x, -from.z) + from.y, -from.z), Vector3(to.x, f.height(to.x, -to.z) + to.y, -to.z)); c.make_current()
	await secs(0.15); await shot("berget_" + n); c.queue_free()


func form() -> void:
	await look("form_1", Vector3(34, 26, -10), Vector3(-6, 0, 90))
	await look("form_2", Vector3(40, 34, 380), Vector3(-8, 0, 480))
	await look("form_3", Vector3(26, 34, 585), Vector3(-4, 0, 690))
	await look("form_4", Vector3(38, 6, 925), Vector3(-8, 6, 862))
	await look("form_5", Vector3(36, 30, 940), Vector3(0, 0, 1080))
	await look("form_6", Vector3(34, 26, 1160), Vector3(0, 0, 1270))
	done.emit()


## Sakerna på nära håll
func saker() -> void:
	await look("sak_1", Vector3(0, 3.0, 28), Vector3(-9, 1.0, 10), 50.0)
	await look("sak_2", Vector3(-2, 2.0, 70), Vector3(-9, 2, 48), 60.0)
	await look("sak_3", Vector3(-6, 2.5, 512), Vector3(-16, 1.5, 488), 60.0)
	await look("sak_4", Vector3(-6, 4, 900), Vector3(-6, 10, 862), 60.0)
	await look("sak_5", Vector3(-6, 2, 758), Vector3(8, 3, 800), 60.0)
	await look("sak_6", Vector3(11.5, 2.2, 812), Vector3(12, 2.0, 850), 70.0)
	await look("sak_7", Vector3(4, 3, 905), Vector3(12, 2, 868), 60.0)
	await look("sak_8", Vector3(-13, 2.5, 1240), Vector3(-4, 1.5, 1228), 60.0)
	await look("sak_10", Vector3(8, 3, 1208), Vector3(-4, 3, 1226), 55.0)
	await look("sak_11", Vector3(-8, 2.5, 890), Vector3(-10, 9, 864), 70.0)
	await look("sak_12", Vector3(14, 1.8, 780), Vector3(12, 2.5, 812), 65.0)
	await look("sak_9", Vector3(8, 4, 1320), Vector3(0, 1, 1365), 60.0)
	done.emit()


func spot() -> void:
	var i := 0
	for a: Array in [[30, 0, 9], [90, 0, 14], [420, -14, 14], [612, 0, 14], [690, -4, 15], [835, -9, 18], [965, 0, 14], [1190, -3, 17], [1330, 0, 14]]:
		i += 1
		await at(a[0], a[1], a[2]); await secs(0.4); await shot("berget_spot_%d" % i)
	done.emit()


func eye(n: String, off: Vector3, aim := Vector3(0, 0.5, 0), fov := 50.0) -> void: ## runt åkaren: höger, upp, framåt
	var c := Camera3D.new(); main.add_child(c); c.fov = fov; c.far = 3000
	var p: Vector3 = main.vis.global_position; var d := RiderBody.yaw_dir(rider.heading); var r := d.cross(Vector3.UP)
	var q := p + r * off.x + d * off.z; q.y = main.field.height(q.x, q.z) + off.y
	c.look_at_from_position(q, p + r * aim.x + Vector3.UP * aim.y + d * aim.z); c.make_current()
	await secs(0.03); await shot("berget_" + n); main.cam.make_current(); c.queue_free()


## Djupsnön: carving i stora fältet
func deep() -> void:
	await at(110, 4, 15.0); await secs(0.5)
	await shot("berget_deep_1")
	left(-0.9); await secs(0.75); await shot("berget_deep_2"); await eye("deep_3", Vector3(-3.4, 0.9, 2.6))
	left(0.95); await secs(1.0); await shot("berget_deep_4"); await eye("deep_5", Vector3(1.2, 1.6, -4.5), Vector3(0, 0.3, 1.0))
	left(-0.95); await secs(1.0); left(0.95); await secs(0.9)
	await eye("deep_6", Vector3(3, 5.5, 6), Vector3(0, 0, -6), 60.0)
	left(0); await secs(0.5); await eye("deep_7", Vector3(0.6, 0.55, -2.2), Vector3(0, 0.1, 0.5), 55.0)
	left(0, 1.0); await secs(2.6); left(0); await secs(0.5); await eye("deep_8", Vector3(1.8, 0.8, 1.8), Vector3(0, 0.6, 0), 50.0)
	done.emit()
