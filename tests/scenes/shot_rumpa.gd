extends TestHarness
## Rumpa, kalsonger och linning nära, i tecknat läge. En karta per körning: en rad per klädsel och pose, fem håll per rad.
## --shot rumpa:<namn>[+<urval>]  -> shots/rumpa_<namn>_<urval>.png   urval: meny, ride, pose, bak, vanlig, korta, langa, sida
const Byxor := preload("res://tests/scenes/shot_byxor.gd")
const HALL := [PI / 2, PI * 0.75, PI, -PI / 2, 0.35] # från åkarens högra sida, snett bakifrån, rakt bakifrån, vänster sida, framifrån
const CELL := Vector2i(330, 400)
const TARTAN := {"jacket": 6, "under": 1, "pants": 3, "pantsfit": 1, "boxers": 0} # klädseln på spelarens bild
const URVAL := {
	"meny": [["meny", TARTAN], ["meny", {"jacket": 6, "under": 7, "pants": 9, "pantsfit": 1, "boxers": 2}], ["meny", {"jacket": 6, "under": 13, "pants": 7, "pantsfit": 1, "boxers": 4}]],
	"ride": [["ride", TARTAN], ["ride", {"jacket": 6, "under": 7, "pants": 9, "pantsfit": 1, "boxers": 2}], ["ride", {"jacket": 0, "pants": 12, "pantsfit": 1, "boxers": 1}]],
	"pose": [["crouch", TARTAN], ["grab_method_b", TARTAN], ["grab_indy", TARTAN], ["deep_heel", TARTAN], ["tail_press", TARTAN], ["air", TARTAN]],
	"vanlig": [["meny", {"jacket": 6, "under": 14, "pants": 9, "pantsfit": 0}], ["ride", {"jacket": 6, "under": 14, "pants": 7, "pantsfit": 0}], ["ride", {"jacket": 6, "under": 8, "pants": 10, "pantsfit": 0}]],
	"korta": [["meny", {"jacket": 6, "under": 14, "pants": 15, "pantsfit": 1, "boxers": 3}], ["ride", {"jacket": 6, "under": 14, "pants": 15, "pantsfit": 1, "boxers": 3}], ["meny", {"jacket": 1, "pants": 6, "pantsfit": 1, "boxers": 5}]],
	"langa": [["meny", {"jacket": 6, "under": 8, "pants": 13, "pantsfit": 1, "boxers": 0}], ["ride", {"jacket": 2, "pants": 11, "pantsfit": 1, "boxers": 0}], ["ride", {"jacket": 6, "under": 4, "pants": 2, "pantsfit": 1, "boxers": 4}]],
	"bar": [["meny", TARTAN], ["ride", TARTAN], ["idle", TARTAN]], # utan tröja, så att hela formen syns
	"barpose": [["crouch", TARTAN], ["grab_method_b", TARTAN], ["grab_indy", TARTAN], ["deep_heel", TARTAN], ["tail_press", TARTAN], ["air", TARTAN]],
	"barvanlig": [["meny", {"pants": 9, "pantsfit": 0}], ["ride", {"pants": 9, "pantsfit": 0}]]}


func run() -> void:
	main.queue_free(); await get_tree().process_frame; await get_tree().process_frame
	var sel := part.get_slice("+", 1) if "+" in part else "meny"; var st: Array = Byxor.studio(self, CELL * 2); var cam: Camera3D = st[1]; cam.fov = 14.0
	await get_tree().process_frame; await get_tree().process_frame
	var rows: Array = URVAL[sel]; var sheet := Image.create(CELL.x * HALL.size(), CELL.y * rows.size(), false, Image.FORMAT_RGB8)
	st[2].visible = true; st[3].set_shader_parameter("rider", Vector3(0, 0.75, 0))
	for r in rows.size():
		var v: RiderVisual = MenuRider.new() if rows[r][0] == "meny" else RiderVisual.new()
		if rows[r][0] != "meny": v.force_pose = rows[r][0]
		if "_press" in rows[r][0]: v.force_flex = Vector2(1.0, 1.0)
		st[0].add_child(v); v.apply_look(Looks.DEFAULT.merged({"goggles": 0, "gloves": 0}).merged(rows[r][1], true))
		for n: String in v.parts:
			if n in ["Board", "Bindings"] or (sel.begins_with("bar") and n.get_slice("_", 0) in ["tee", "hoodie", "jacket", "arms"]): v.parts[n].visible = false
		if "_deck" in v: v._deck.visible = false
		await get_tree().process_frame; await get_tree().process_frame
		var c: Vector3 = v.skel.global_transform * v._global(v._b["hips"]).origin + Vector3(0, -0.06, 0)
		for h in HALL.size():
			cam.look_at_from_position(c + Vector3(4.6, 0.35, 0).rotated(Vector3.UP, HALL[h]), c); await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(Vector2i.ZERO, CELL), Vector2i(h * CELL.x, r * CELL.y))
		v.queue_free()
	sheet.save_png("res://shots/rumpa_%s_%s.png" % [part.get_slice("+", 0), sel])
