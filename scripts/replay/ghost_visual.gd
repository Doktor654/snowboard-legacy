class_name GhostVisual
extends RivalVisual
## Åkaren som genomskinligt serietidningsspöke. Ställs från ett band (RideTape) av Ghost, har ingen fysik och ingen skugga.

const LOW := ["lash", "lash_f", "brow", "brow_f", "eyes"] ## syns inte i en färg

var fade := -1.0
var _chains := {} ## ytans namn -> [djup, tusch, färg]


func _ready() -> void:
	super()
	set_process(false)
	for n: String in LOW:
		if parts.has(n):
			var m: MeshInstance3D = parts[n]
			parts.erase(n); m.free()
	for m: MeshInstance3D in parts.values():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var n := m.mesh.surface_get_material(i).resource_name
			if not _chains.has(n): _chains[n] = _chain(n)
			m.set_surface_override_material(i, _chains[n][0])
	var pack := BackItem.on(self) # saken på ryggen är inte med i parts
	if pack: pack.ghost(func(n: String) -> Array[ShaderMaterial]: _chains[n] = _chain(n); return _chains[n])
	for s: Node in [_spliff, _bit]:
		if s: s.queue_free()
	_spliff = null; _bit = null
	show_at(1.0)


func _chain(n: String) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	var hidden: bool = mats[n].get_shader_parameter("under") == true
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % ["ghost_depth", "ghost_ink", "ghost"][i])
		m.render_priority = -20 + i # efter tuschen på världen, före snösprutet
		m.set_shader_parameter("under", hidden); m.set_shader_parameter("gone", n.ends_with("_a")); m.set_shader_parameter("stiff", n == "binding")
		if i: out[i - 1].next_pass = m
		out.append(m)
	out[2].set_shader_parameter("key", Atmosphere.key_dir())
	if Atmosphere.night: out[1].set_shader_parameter("ink", Color(0.02, 0.02, 0.08))
	return out


func _process(_dt: float) -> void:
	pass


func _mat(mat_: String, key: String, v: Variant) -> void:
	if _chains.is_empty():
		super(mat_, key, v)
		return
	for m: ShaderMaterial in _chains.get(mat_, []): m.set_shader_parameter(key, v)


func show_at(a: float) -> void:
	visible = a > 0.02
	if absf(a - fade) < 0.01: return
	fade = a
	for n: String in _chains:
		for i in [1, 2]: (_chains[n][i] as ShaderMaterial).set_shader_parameter("fade", a)
