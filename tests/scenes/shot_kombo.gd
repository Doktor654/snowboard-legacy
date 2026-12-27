extends "res://tests/scenes/shot_rock.gd"
## Nya saker tillsammans: badrock, badtofflor, åkdon och björnfitta. --shot kombo:ark | kombo:hals (kragen nära) | kombo:kant (rockens kantband i åkläge)

func run() -> void:
	var slip: int = Looks.ITEMS.boots.find_custom(func(d: Dictionary) -> bool: return "socks" in str(d.name) or "badtofflor" in str(d.name).to_lower())
	var r := robes(); var h := hats()
	if part == "hals":
		var bas := {"under": 13, "goggles": 0, "gloves": 0, "hat": 0, "hair": 1, "jacket": 0}
		await sheet("kombo_hals", [[bas, "idle", [0.5, -0.5, 0.0]], [bas.merged({"under": 9}, true), "idle", [0.5, -0.5, 0.0]], [bas.merged({"jacket": r[0]}, true), "idle", [0.5, -0.5, 0.0]]], 600, 420, Vector3(0.02, 1.50, 0), 0.34)
		return
	if part == "kant":
		await sheet("kombo_kant", [[LOOK[0].merged({"jacket": r[0]}, true), "ride", [0.0, 0.8]], [LOOK[1].merged({"jacket": r[1]}, true), "ride", [0.0, 0.8]]], 900, 900, Vector3(0, 1.05, 0), 0.95)
		return
	var n := Looks.ITEMS.board.size(); var rows := []
	for i in 4: rows.append([LOOK[i].merged({"jacket": r[i], "boots": slip + i, "board": n - 4 + i, "hat": h[i % 3], "hatfit": i % 2, "hair": 1}, true), "ride", [0.0, 0.8, PI, -PI / 2]])
	await sheet("kombo_ark", rows, 480, 480, Vector3(0, 0.85, 0), 2.1)
