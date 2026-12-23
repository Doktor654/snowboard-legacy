extends TestHarness
## Förslag på rena kläder, stort. --shot clean:huvud (ansiktet framifrån och snett, en bild per mössa) | clean:plagg (fram och bak) | clean:hela (outfit med brädan bredvid)
const HATS := [["Bone Hagel beanie", 0], ["Pine pigeon beanie", 0], ["Navy Slask beanie", 0], ["Half and Half beanie", 0], ["Lights Out beanie", 0], ["Rust Folköl beanie", 1], ["Mustard rat beanie", 0], ["Grey stripe beanie", 1], ["Bone pigeon cap", 0], ["Lights Out cap", 1]]
const PLAGG := [{"under": "Bone flake hoodie", "pants": "Pine pants"}, {"under": "Pine Duvslag hoodie", "pants": "Cream"}, {"under": "Rust Folköl hoodie", "pants": "Washed jeans"}, {"under": "Navy Slask tee", "pants": "Stone"},
	{"under": "Plain white tee", "jacket": "Half and Half jacket", "pants": "Ice pants"}, {"under": "Plain black hoodie", "jacket": "Lights Out jacket", "pants": "Plain black"}, {"under": "Plain white tee", "pants": "Pine pants"}, {"under": "Plain white tee", "pants": "Ice pants"}]
const HELA := [{"hat": "Half and Half beanie", "under": "Plain white tee", "jacket": "Half and Half jacket", "pants": "Ice pants", "board": "Half and Half"}, {"hat": "Pine pigeon beanie", "under": "Pine Duvslag hoodie", "pants": "Cream", "board": "Pine Line"},
	{"hat": "Lights Out beanie", "under": "Plain black hoodie", "jacket": "Lights Out jacket", "pants": "Plain black", "board": "Lights Out"}, {"hat": "Rust Folköl beanie", "hatfit": "Slouchy / backwards", "under": "Rust Folköl hoodie", "pants": "Stone", "board": "Birch"}]
const Klader := preload("res://tests/scenes/shot_nyakladder.gd")
func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var vp := SubViewport.new(); vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("8f9aa5"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("b8c4dc"); env.ambient_light_energy = 0.8
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-32, 0, 0); sun.light_color = Color("ffe6c4"); sun.light_energy = 0.95; vp.add_child(sun)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 19; cam.environment = env; cam.make_current(); vp.size = Vector2i(560, 560)
	var v := RiderVisual.new(); v.force_pose = "idle"; vp.add_child(v); await secs(0.1)
	if part != "huvud":
		var L: Array = PLAGG if part == "plagg" else HELA
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		for i in L.size():
			v.apply_look(Looks.DEFAULT.merged({"jacket": 6, "hat": 0, "goggles": 0, "gloves": 0, "hair": [1, 6, 2, 7][i % 4], "skin": [1, 3, 2, 4][i % 4], "face": [0, 3, 1, 4][i % 4], "haircol": [1, 0, 3, 0][i % 4]}.merged(Klader.pick(L[i]), true), true))
			var ben: bool = part == "plagg" and i >= 6; var hel := part == "hela"
			sun.rotation_degrees = Vector3(-38, 30, 0); sun.light_energy = 1.1; env.ambient_light_energy = 0.85
			vp.size = Vector2i(560, 1000) if hel else Vector2i(520, 640)
			cam.size = 1.95 if hel else (1.12 if ben else 1.06); cam.position = Vector3(0, 0.96 if hel else (0.56 if ben else 1.25), 6); cam.rotation = Vector3.ZERO
			for n: String in v.parts:
				if n in ["Board", "Bindings"]: v.parts[n].visible = false
			for k in 2:
				v.basis = Basis(Vector3.UP, (PI / 2 if k else -PI / 2) + 0.2); await secs(0.25); await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_png("res://shots/clean_%s%d_%d.png" % [part, i + 1, k])
			if hel: # brädan för sig, stående, ovansidan mot kameran
				for n: String in v.parts: v.parts[n].visible = n == "Board"
				sun.rotation_degrees = Vector3(-42, 48, 0); sun.light_energy = 3.0; env.ambient_light_energy = 1.8
				vp.size = Vector2i(230, 1000); cam.size = 1.72; cam.position = Vector3(0, 0, 6); v.basis = Basis(Vector3.BACK, PI / 2) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI / 2)
				await secs(0.1); await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("res://shots/clean_brad%d.png" % (i + 1))
		return
	for i in HATS.size():
		var d := Klader.pick({"hat": HATS[i][0], "under": ["Plain black hoodie", "Plain grey hoodie"][i % 2]})
		v.apply_look(Looks.DEFAULT.merged(d.merged({"hatfit": HATS[i][1], "jacket": 6, "goggles": 0, "gloves": 0, "hair": [1, 6, 2, 7][i % 4], "skin": [1, 3, 2, 4][i % 4], "face": [0, 3, 1, 4][i % 4], "haircol": [1, 0, 3, 0][i % 4]}), true))
		await secs(0.1)
		for k in 3:
			var h := v.skel.global_transform * v.skel.get_bone_global_pose(v._b["head"]); var a: float = [0.0, 0.62, 2.5][k]
			cam.look_at_from_position(h * Vector3(sin(a) * 1.05, 0.13, cos(a) * 1.05), h * Vector3(0, 0.075, 0.0))
			sun.global_basis = cam.global_basis * Basis.from_euler(Vector3(-0.6, 0.55, 0)); await get_tree().process_frame; await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("res://shots/clean_h%02d_%d.png" % [i + 1, k])
