extends TestHarness
## Frisyrerna med krull i nacken: läses in först när de behövs, har rätt former och material, och ligger sist i listan.

const NYA: Array[String] = ["backslick", "mittbena", "surf", "hockey"]


func run() -> void:
	var v: RiderVisual = main.vis; var rows: Array = Looks.ITEMS.hair; var keps := -1; var first := rows.find_custom(func(d: Dictionary) -> bool: return d.get("extra", false))
	for i in Looks.ITEMS.hat.size():
		if Looks.ITEMS.hat[i].mesh == "cap": keps = i
	check(rows.slice(first).map(func(d: Dictionary) -> String: return d.mesh) == NYA, "de nya frisyrerna ligger sist i listan")
	v.apply_look(Looks.DEFAULT); check(not v.parts.has("hair_backslick"), "hair2.glb läses inte in i onödan")
	for n in NYA:
		var look := Looks.DEFAULT.merged({"hair": rows.find_custom(func(d: Dictionary) -> bool: return d.mesh == n), "hat": 0}, true)
		v.apply_look(look)
		var m: MeshInstance3D = v.parts.get("hair_" + n)
		check(m != null and m.visible and m.get_surface_override_material(0) == v.mats["hair"], n + " syns med spelets hårmaterial")
		if m == null: continue
		var tri := 0
		for i in m.mesh.get_surface_count(): tri += m.mesh.surface_get_array_index_len(i) / 3
		check(tri < 60000, "%s har %d trianglar" % [n, tri])
		var form := {}
		for f: String in ["hat", "hat_bak", "strap", "strap_up"]: form[f] = m.find_blend_shape_by_name(f)
		check(form.values().min() >= 0, n + " har alla formerna"); check(m.get_blend_shape_value(form.hat) == 0.0, n + " utan mössa")
		if keps < 0: continue
		v.apply_look(look.merged({"hat": keps, "hatfit": 1}, true)); check(m.get_blend_shape_value(form.hat) == 1.0 and m.get_blend_shape_value(form.hat_bak) == 1.0, n + " under bakvänd keps")
		v.apply_look(look.merged({"hat": keps, "hatfit": 0}, true)); check(m.get_blend_shape_value(form.hat_bak) == 0.0, n + " under keps")
	check(keps >= 0, "kepsen hittades")
	var palsen: int = Looks.ITEMS.hat.find_custom(func(d: Dictionary) -> bool: return d.mesh == "ushanka")
	for f in 2: # Flaps down täcker allt hår, Flaps up lämnar krullen framme
		for n in NYA:
			v.apply_look(Looks.DEFAULT.merged({"hair": rows.find_custom(func(d: Dictionary) -> bool: return d.mesh == n), "hat": palsen, "hatfit": f}, true))
			check((v.parts["hair_" + n] as MeshInstance3D).visible == (f == 0), "%s med björnfittans lappar %s" % [n, ["uppe", "nere"][f]])
	v.apply_look(Looks.DEFAULT); check(not (v.parts["hair_hockey"] as MeshInstance3D).visible, "borta igen med en annan frisyr")
