extends TestHarness
## Farten i siffror. down = rakt ner utan att röra något, tuck = framåtlutad, hop = studsa sig fram (speedglitchen, ska finnas kvar).
## Delar som börjar på s_ körs på gatan.

func before() -> void:
	main.course_id = "street" if part.begins_with("s_") else "hill"


func run() -> void:
	var kind := part.trim_prefix("s_")
	await at(main.course.start_s, main.field.center(main.course.start_s))
	var t := 0.0; var marks := PackedStringArray(); var top := 0.0; var t10 := -1.0; var t15 := -1.0; var sum := 0.0; var n := 0
	left(0.0, -1.0); await ticks(6)
	rider.bailed.connect(func(c: String) -> void: print("  fall: %s s%.0f x%.1f luft %.1f fart %.0f" % [c, -rider.global_position.z, rider.global_position.x, rider.air_time, rider.bail_from.length()]))
	while -rider.global_position.z < main.course.finish_s and t < 100.0:
		await get_tree().physics_frame
		t += 1.0 / 120.0; n += 1
		var v := rider.speed(); sum += v; top = maxf(top, v)
		if t10 < 0.0 and v >= 10.0: t10 = t
		if t15 < 0.0 and v >= 15.0: t15 = t
		if n % 480 == 0: marks.append("%.0f@%.0f" % [-rider.global_position.z, v])
		var s := -rider.global_position.z + 6.0
		var want := RiderBody.dir_yaw(Vector3(main.field.center(s) - rider.global_position.x, 0, -6.0))
		var x := clampf(-angle_difference(rider.heading, want) * 1.5, -0.5, 0.5) if rider.state == RiderBody.State.GROUND else 0.0
		left(x, -1.0 if (kind == "tuck" and rider.state == RiderBody.State.GROUND) or v < 4.0 and rider.state == RiderBody.State.GROUND else 0.0)
		if kind == "hop": button(JOY_BUTTON_A, n % 14 < 7)
	neutral()
	print("  FART %s %s: %.0f s ner, snitt %.1f, topp %.1f, till 10 m/s %.1f s, till 15 m/s %.1f s, fall %d" % [main.course.id, kind, t, sum / n, top, t10, t15, main.session.bails])
	print("  ", ", ".join(marks))
	check(t < 100.0, "nere")
