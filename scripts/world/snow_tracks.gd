class_name SnowTracks
extends SubViewport
## Spårkarta för en banbit. Rensas aldrig av sig själv, så spåren ligger kvar.
## Röd = höjd (0.5 = orörd snö), grön = uppkört, blå = lösa klumpar. Profilen ritas i track.gdshader.

const SPAN := 0.95 ## Djupsnöns höjdkanal i meter, från botten till högsta vall
const DEEPEST := 0.42 ## Så djup kan en fåra bli i djupsnö
var RES := 3072
var MARGIN := 0.24 ## Plats för vallen utanför fåran
var deep := false
const CLEAN := Color(0.5, 0.0, 0.0)
var _s0: float
var _len: float
var _half: float
var _canvas: Node2D
var _quads: Array[PackedVector2Array] = []
var _uvs: Array[PackedVector2Array] = []
var _cols: Array[PackedColorArray] = []


func setup(s0: float, length: float, half: float, in_deep := false) -> void:
	_s0 = s0; _len = length; _half = half; deep = in_deep
	if deep: RES = 2048; MARGIN = 0.55 # breda spår behöver inte lika fina rutor, och banan är dubbelt så lång


func _ready() -> void:
	size = Vector2i(RES, RES)
	disable_3d = true
	transparent_bg = false
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_canvas = Node2D.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/track.gdshader")
	if deep:
		mat.set_shader_parameter("deepest", DEEPEST); mat.set_shader_parameter("span", SPAN); mat.set_shader_parameter("big", 1.0)
	_canvas.material = mat
	add_child(_canvas)
	var clean := ColorRect.new()
	clean.color = CLEAN
	clean.size = Vector2(RES, RES)
	clean.name = "Clean"
	_canvas.add_child(clean)
	_canvas.draw.connect(_draw_quads)
	_hide_clean.call_deferred()


func _hide_clean() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_canvas):
		(_canvas.get_node("Clean") as ColorRect).visible = false


func wipe() -> void:
	(_canvas.get_node("Clean") as ColorRect).visible = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_hide_clean()


func _uv(p: Vector3) -> Vector2:
	return Vector2((p.x + _half) / (2.0 * _half), (p.z + _s0 + _len) / _len) * RES


## En bit spår mellan två tvärsnitt. a/b = {pos, side (enhetsvektor åt höger), half, depth, edge, churn, along}
func paint(a: Dictionary, b: Dictionary) -> void:
	var s: float = -b.pos.z
	if s < _s0 - 2.0 or s > _s0 + _len + 2.0:
		return
	var pts := PackedVector2Array(); var uvs := PackedVector2Array(); var cols := PackedColorArray()
	for q: Array in [[a, -1.0], [a, 1.0], [b, 1.0], [b, -1.0]]:
		var c: Dictionary = q[0]
		var w: float = (c.half + MARGIN) * q[1]
		pts.append(_uv(c.pos + c.side * w))
		uvs.append(Vector2(w, c.half))
		cols.append(Color(c.depth, c.edge * 0.5 + 0.5, c.churn, c.along))
	_quads.append(pts); _uvs.append(uvs); _cols.append(cols)


## En omritning per bild. Begärs den direkt i fysiken hinner flera ske före bilden, och då försvinner bitar av spåret.
func _process(_dt: float) -> void:
	if _quads.size():
		_canvas.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_quads() -> void:
	for i in _quads.size():
		var q := _quads[i]; var u := _uvs[i]; var c := _cols[i]
		for t: Array in [[0, 1, 2], [0, 2, 3]]: # två trianglar tål även hopvikta hörn i snäva svängar
			_canvas.draw_primitive(PackedVector2Array([q[t[0]], q[t[1]], q[t[2]]]), PackedColorArray([c[t[0]], c[t[1]], c[t[2]]]), PackedVector2Array([u[t[0]], u[t[1]], u[t[2]]]))
	_quads.clear(); _uvs.clear(); _cols.clear()
