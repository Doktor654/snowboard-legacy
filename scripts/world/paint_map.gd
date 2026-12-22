class_name PaintMap
extends SubViewport
## Färgkarta för en banbit, ligger ovanpå SnowTracks. Tar inget minne förrän någon målar på biten.
## Färgen är förmultiplicerad med alfa. Mönstret ritas i graffiti.gdshader.

const RES := Vector2i(2048, 3072)
const MARGIN := 0.55 ## Plats för droppar och stjärnor utanför spåret
var _s0: float
var _len: float
var _half: float
var _canvas: Node2D
var _quads: Array[Array] = [] ## [punkter, uv, färger]


func setup(s0: float, length: float, half: float) -> void:
	_s0 = s0; _len = length; _half = half


func _ready() -> void:
	size = Vector2i(2, 2)
	disable_3d = true
	transparent_bg = true
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_canvas = Node2D.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/graffiti.gdshader")
	_canvas.material = mat
	add_child(_canvas)
	_canvas.draw.connect(_draw_quads)


func colors(c: Array) -> void:
	for i in 3:
		(_canvas.material as ShaderMaterial).set_shader_parameter("c%d" % (i + 1), Vector3(c[i].r, c[i].g, c[i].b))


func wipe() -> void:
	_quads.clear()
	_canvas.queue_redraw()
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _uv(p: Vector3) -> Vector2:
	return Vector2((p.x + _half) / (2.0 * _half), (p.z + _s0 + _len) / _len) * Vector2(RES)


func _touches(p: Vector3, r: float) -> bool:
	return -p.z > _s0 - r and -p.z < _s0 + _len + r


## En bit färgspår mellan två tvärsnitt {pos, side, half, level, alpha, along}
func strip(a: Dictionary, b: Dictionary) -> void:
	if not _touches(b.pos, 2.0):
		return
	var pts := PackedVector2Array(); var uvs := PackedVector2Array(); var cols := PackedColorArray()
	for q: Array in [[a, -1.0], [a, 1.0], [b, 1.0], [b, -1.0]]:
		var c: Dictionary = q[0]
		var w: float = (c.half + MARGIN) * q[1]
		pts.append(_uv(c.pos + c.side * w)); uvs.append(Vector2(w, c.half))
		cols.append(Color(c.level * 0.1, c.alpha, c.along, 0.0))
	_add([pts, uvs, cols])


func splat(p: Vector3, r: float, alpha: float, rnd: float) -> void:
	var k := r * 1.6
	if not _touches(p, k):
		return
	var pts := PackedVector2Array(); var uvs := PackedVector2Array(); var cols := PackedColorArray()
	for c: Vector2 in [Vector2(-k, -k), Vector2(k, -k), Vector2(k, k), Vector2(-k, k)]:
		pts.append(_uv(p + Vector3(c.x, 0, c.y))); uvs.append(c); cols.append(Color(r, alpha, rnd, 1.0))
	_add([pts, uvs, cols])


func _add(q: Array) -> void:
	if size != RES: # första färgen på den här biten
		size = RES
		render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_quads.append(q)


func _process(_dt: float) -> void:
	if _quads.size():
		_canvas.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_quads() -> void:
	for q in _quads:
		for t: Array in [[0, 1, 2], [0, 2, 3]]:
			_canvas.draw_primitive(PackedVector2Array([q[0][t[0]], q[0][t[1]], q[0][t[2]]]), PackedColorArray([q[2][t[0]], q[2][t[1]], q[2][t[2]]]), PackedVector2Array([q[1][t[0]], q[1][t[1]], q[1][t[2]]]))
	_quads.clear()
