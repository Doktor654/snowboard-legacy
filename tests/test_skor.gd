extends TestHarness
## Skorna: gamla sparfiler ser ut som förut, varje val visar rätt nät och färger, och fötterna sitter i bindningarna

const RAIL := 0.061 ## bindningens skenor, halva avståndet inuti (tools/blender/board.py)

func worn(v: RiderVisual) -> Array:
	return v.parts.keys().filter(func(n: String) -> bool: return n.begins_with("boots") and v.parts[n].visible)

func run() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var v: RiderVisual = main.vis
	check(Looks.DEFAULT.boots == 0 and worn(v) == ["boots"], "kängorna från förr är valda från början %s" % [worn(v)])
	var old := Looks.DEFAULT.duplicate(); old.erase("boots")
	v.apply_look(old); check(worn(v) == ["boots"], "en sparad åkare utan skor får samma kängor som förut")
	check(RivalCrew.LIST.all(func(r: Dictionary) -> bool: return Looks.index("boots", r.look) == 0), "de andra åkarna behåller sina kängor")
	var bad: Array[String] = []; var names := {}
	for i in Shoes.ITEMS.size():
		var it: Dictionary = Shoes.ITEMS[i]; names[it.name] = true
		v.apply_look(Looks.DEFAULT.merged({"boots": i, "skin": i % 6}, true))
		if worn(v) != it.mesh and not (worn(v).size() == it.mesh.size() and worn(v).all(func(n: String) -> bool: return n in it.mesh)): bad.append(it.name)
		if i == 0: continue
		var m: ShaderMaterial = v.mats.shoe
		if (m.get_shader_parameter("pal") as PackedColorArray).size() != Shoes.NAMES.size() or m.get_shader_parameter("logo") == null or m.get_shader_parameter("tone") != Looks.ITEMS.skin[i % 6].col: bad.append(it.name + " (färg)")
	check(bad.is_empty() and names.size() == Shoes.ITEMS.size(), "alla %d par visar rätt nät, färg och märke %s" % [Shoes.ITEMS.size(), bad])
	for n: String in v.parts: if n.begins_with("boots_"): fits(v, n)
	# varje fot sitter fast i sin bindning, vänster och höger fot fram, i åkning och i vurpa
	for g: bool in [false, true]:
		Game.data.goofy = g; v.apply_look(Looks.DEFAULT.merged({"boots": 6}, true)); await at(60, -6, 15.0); left(0.9); await secs(0.6)
		check(v.foot_error() < 0.012, "%s: fötterna sitter i bindningarna i sväng (%.4f m)" % ["goofy" if g else "regular", v.foot_error()])
		left(0); rider.do_bail("test"); await secs(0.5); var e := 0.0
		for s: String in RiderVisual.SIDES: e = maxf(e, v._global(v._b["foot_" + s]).basis.get_rotation_quaternion().angle_to((v._foot[s] as Transform3D).basis.get_rotation_quaternion()))
		check(e < 0.02, "%s: och skorna ligger plant mot brädan i vurpan (%.3f rad)" % ["goofy" if g else "regular", e]); await until(func() -> bool: return rider.state != RiderBody.State.BAIL, 8.0)
	Game.data.goofy = false; await locker()


## Måtten i fotens rum: står på plattan, får plats mellan skenorna och har bara fotens ben
func fits(v: RiderVisual, n: String) -> void:
	var m: MeshInstance3D = v.parts[n]; var a := m.mesh.surface_get_arrays(0); var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var inv := v.skel.get_bone_global_rest(v._b["foot_L"]).affine_inverse(); var low := 9.0; var wide := 0.0; var toe := 0.0
	for q in p:
		if q.z > 0.0: continue # vänster fot är mot nosen
		var l := inv * q; low = minf(low, q.y); toe = maxf(toe, l.y)
		if q.y < 0.07 and l.y < 0.12: wide = maxf(wide, absf(l.x))
	var flat := n in ["boots_strumpa", "boots_barfot"] # de står på toffelns sula
	check(m.mesh.get_surface_count() == 1 and wide < RAIL and toe < 0.22 and (low > 0.045 if flat else absf(low - 0.035) < 0.003), "%s: en yta, bredd %.3f, tå %.3f, sula %.3f" % [n, wide * 2.0, toe, low])


func locker() -> void:
	var m: Menu = main.menu; m.front.open(); await get_tree().create_timer(1.5).timeout; m.front.choose("locker"); m._locker_tab(1)
	var rows := m._list.get_children().filter(func(c: Node) -> bool: return c is Chooser and c.cat == "boots")
	check(rows.size() == 1, "Boots är en rad under Clothes")
	(rows[0] as Chooser).grab_focus(); (rows[0] as Chooser).step(6); await get_tree().process_frame
	check(m.front.stage.frame == "feet" and worn(m._model) == Shoes.ITEMS[6].mesh and worn(main.vis) == Shoes.ITEMS[6].mesh, "kameran går ner till fötterna och skorna byts direkt, i menyn och i spelet")
	check(m._list.position.y + m._list.size.y < m._root.size.y - 62.0, "alla rader får plats (%.0f av %.0f)" % [m._list.position.y + m._list.size.y, m._root.size.y])
