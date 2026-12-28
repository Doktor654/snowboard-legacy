extends Node
## Bakar granarnas impostorbilder: sh tools/godot.sh res://tools/make_impostors.tscn (inte --headless, den måste rita)
## Kör om när trädmodellerna (trees.glb), snön i treeload.gdshaderinc eller barrens material ändras.
## Ger assets/textures/tree_impostor.png (färg + täckning) och tree_impostor_n.png (riktning + barr), en ruta per sort
## i sidled och en rad per snönivå.

const SS := 4 ## Ritas så här många gånger större och skalas ner, för mjuka kanter

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var meshes := {}; SnowLoad.trees(meshes, "hill")
	var cell := Scenery.IMPOSTOR_CELL
	var vp := SubViewport.new()
	vp.size = cell * SS; vp.transparent_bg = true; vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR; env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	we.environment = env; vp.add_child(we)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 1.0; cam.far = 100.0
	vp.add_child(cam); cam.make_current()
	var mi := MeshInstance3D.new(); vp.add_child(mi)
	var shader: Shader = load("res://tools/impostor_bake.gdshader")
	var out: Array[Image] = [Image.create(cell.x * Scenery.TREE_KINDS.size(), cell.y * SnowLoad.LEVELS, false, Image.FORMAT_RGBA8), null]
	out[1] = out[0].duplicate()
	for k in Scenery.TREE_KINDS.size():
		var mesh: Mesh = meshes[Scenery.TREE_KINDS[k]]
		var box := Scenery.impostor_box(mesh)
		print("%s aabb %s  ruta b %.2f h %.2f botten %.2f" % [Scenery.TREE_KINDS[k], mesh.get_aabb(), box.x, box.y, box.z])
		cam.size = box.y; cam.position = Vector3(0, box.z + box.y * 0.5, 50.0)
		mi.mesh = mesh
		for step in 2 * SnowLoad.LEVELS:
			var mode := step % 2; var level := step / 2
			for i in mesh.get_surface_count():
				var name_ := mesh.surface_get_material(i).resource_name
				var src := Scenery.material(name_) as ShaderMaterial
				var m := ShaderMaterial.new(); m.shader = shader
				if name_ != "snowcap": for p: String in ["tex", "tint", "frost", "strands"]: m.set_shader_parameter(p, src.get_shader_parameter(p))
				m.set_shader_parameter("needle", 1.0 if name_ == "needle" else 0.0)
				m.set_shader_parameter("mode", mode); m.set_shader_parameter("level", float(level)); m.set_shader_parameter("snowy", 1.0 if name_ == "snowcap" else 0.0)
				mi.set_surface_override_material(i, m)
			for f in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8)
			for h in int(log(SS) / log(2)): img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
			_unpremultiply(img)
			out[mode].blit_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(k * cell.x, level * cell.y))
	out[0].save_png("res://assets/textures/tree_impostor.png")
	out[1].save_png("res://assets/textures/tree_impostor_n.png")
	print("klart")
	get_tree().quit()


## Bakgrunden är genomskinlig svart, så kanterna blir mörka när bilden skalas ner. Dela med täckningen.
func _unpremultiply(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0 and c.a < 1.0: img.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
