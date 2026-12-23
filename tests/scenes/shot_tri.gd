extends TestHarness
## Var trianglarna kommer ifrån: --shot tri:berget_0
func before() -> void: main.course_id = part.get_slice("_", 0)
func n() -> int:
	for i in 4: await get_tree().process_frame
	return Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000
func run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080)); main.panel.visible = false; Game.data.quality = int(part.get_slice("_", 1)); main.atmo.set_quality(Game.data.quality)
	await at(125.0, 0.0, 8.0); await secs(0.6); get_tree().paused = true; process_mode = PROCESS_MODE_ALWAYS
	var all := await n(); var out := []
	var groups := {"snö": [main.terrain], "kulisser": [main.scenery], "åkare": [main.vis], "allt annat": []}
	for c in main.terrain.get_children(): if c is Node3D and not str(c.name).begins_with("@"): groups["snö/" + c.name] = [c]
	var kinds := {}
	for c in main.scenery.get_children(): if c is Node3D: kinds[c.get_class()] = kinds.get(c.get_class(), []) + [c]
	for k: String in kinds: groups["kuliss/" + k] = kinds[k]
	var fine: Array = main.terrain.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D and c.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	groups["snö/skuggkopia"] = fine
	for k: String in groups:
		var was := []
		for c: Node3D in groups[k]: was.append(c.visible); c.visible = false
		out.append("%s %d" % [k, all - await n()])
		for i in groups[k].size(): groups[k][i].visible = was[i]
	print("  %s: allt %dk, varav " % [part, all], ", ".join(out))
