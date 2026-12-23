extends TestHarness
## De nya kläderna och brädorna, stort. --shot nyakladder:troj1 | troj2 | plagg | bradtopp | bradbelag
const BOARD0 := 14
const SETS := { # namn ur Looks, så att platsen i listan inte spelar någon roll
	"troj1": [{"under": "Brown Slask hoodie", "pants": "Stone"}, {"under": "White rat hoodie", "pants": "Black jeans", "hat": "Slask beanie"}, {"under": "Black pigeon hoodie", "pants": "Washed jeans"}, {"under": "Sky Folköl hoodie", "pants": "Cream"}],
	"troj2": [{"under": "Red Fan vad kallt hoodie", "pants": "Plain black", "hat": "Flame beanie"}, {"under": "Lilac grin hoodie", "pants": "Washed jeans"}, {"under": "Sage sleeve hoodie", "pants": "Chocolate"}, {"under": "Charcoal Plogbil hoodie", "pants": "Stone", "hat": "Hagel cap"}],
	"plagg": [{"under": "Kladd tee", "pants": "Washed jeans", "hat": "Checker cap"}, {"under": "Plain white tee", "jacket": "Navy block jacket", "pants": "Plain black"}, {"under": "White rat hoodie", "jacket": "Navy block jacket", "pants": "Chocolate"}, {"under": "Lilac grin hoodie", "pants": "Chocolate", "pantsfit": "Sagging"}]}
static func pick(d: Dictionary) -> Dictionary:
	var o := {}
	for c: String in d: o[c] = Looks.ITEMS[c].find_custom(func(i: Dictionary) -> bool: return i.name == d[c]); assert(o[c] >= 0, d[c])
	return o
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var root := Node3D.new(); add_child(root); get_viewport().msaa_3d = Viewport.MSAA_4X; DisplayServer.window_set_size(Vector2i(1700, 1000))
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8f9aa5")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color("b8c4dc"); env.environment.ambient_light_energy = 0.9
	root.add_child(env)
	var sun := DirectionalLight3D.new(); sun.light_color = Color("ffe6c4"); sun.light_energy = 1.3; root.add_child(sun); sun.rotation_degrees = Vector3(-38, 30, 0)
	var cam := Camera3D.new(); root.add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.make_current(); cam.position = Vector3(0, 0, 9)
	if part.begins_with("brad"): # brädorna stående, bara brädan syns
		cam.size = 1.72; sun.rotation_degrees = Vector3(-42, 48, 0); sun.light_energy = 3.0; env.environment.ambient_light_energy = 1.8; env.environment.ambient_light_color = Color("dfe4ee")
		for i in 8:
			var v := RiderVisual.new(); v.force_pose = "idle"; root.add_child(v); v.apply_look(Looks.DEFAULT.merged({"board": BOARD0 + i}, true))
			for n: String in v.parts: v.parts[n].visible = n == "Board" or (n == "Bindings" and part == "bradtopp")
			v.basis = Basis(Vector3.BACK, PI / 2) * Basis(Vector3.RIGHT, PI / 2 if part == "bradtopp" else -PI / 2) * Basis(Vector3.UP, PI / 2)
			v.position = Vector3((i - 3.5) * 0.35, 0, 0)
	else:
		cam.size = 2.02
		for i in 4:
			for b in 2:
				var v := RiderVisual.new(); v.force_pose = "idle"; root.add_child(v)
				var d := {"jacket": 6, "hat": 0, "goggles": 0, "gloves": 0, "board": BOARD0 + i, "hair": [1, 6, 2, 7][i], "skin": [1, 3, 2, 4][i], "face": [0, 3, 1, 4][i], "haircol": [1, 0, 3, 0][i]}
				v.apply_look(Looks.DEFAULT.merged(d.merged(pick(SETS[part][i]), true), true)); v.rotation.y = (-PI / 2 if b == 0 else PI / 2) + (0.75 if b == 1 and Looks.item("under", pick(SETS[part][i])).name == "Sage sleeve hoodie" else 0.2)
				v.position = Vector3((i - 1.5) * 0.86, -1.15, 0); v.visible = b == 0; v.set_meta("bak", b)
		await secs(0.2); await shot("nya_%s_f" % part)
		for v in root.get_children():
			if v is RiderVisual: v.visible = v.get_meta("bak") == 1
	await secs(0.2); await shot("nya_%s%s" % [part, "" if part.begins_with("brad") else "_b"])
