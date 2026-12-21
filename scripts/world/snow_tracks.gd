class_name SnowTracks
extends SubViewport
## Spårkarta för en banbit. Rensas aldrig av sig själv, så spåren ligger kvar.

const RES := 2048
var _s0: float
var _len: float
var _half: float
var _canvas: Node2D
var _quads: Array[PackedVector2Array] = []
var _cols: Array[Color] = []


func setup(s0: float, length: float, half: float) -> void:
	_s0 = s0; _len = length; _half = half


func _ready() -> void:
	size = Vector2i(RES, RES)
	disable_3d = true
	transparent_bg = false
	render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_canvas = Node2D.new()
	add_child(_canvas)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(RES, RES)
	black.name = "Black"
	_canvas.add_child(black)
	_canvas.draw.connect(_draw_quads)
	_hide_black.call_deferred()


func _hide_black() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_canvas):
		(_canvas.get_node("Black") as ColorRect).visible = false


func wipe() -> void:
	(_canvas.get_node("Black") as ColorRect).visible = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_hide_black()


func _uv(p: Vector3) -> Vector2:
	return Vector2((p.x + _half) / (2.0 * _half), (p.z + _s0 + _len) / _len) * RES


func paint(a: Vector3, b: Vector3, axis: Vector3, hl: float, hw: float, depth: float) -> void:
	var s := -b.z
	if s < _s0 - 2.0 or s > _s0 + _len + 2.0:
		return
	var side := Vector3(-axis.z, 0, axis.x)
	# svept yta: konvext hölje av brädan i a och b
	var pts := PackedVector2Array()
	for c: Vector3 in [a, b]:
		for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
			pts.append(_uv(c + axis * hl * q.x + side * hw * q.y))
	_quads.append(Geometry2D.convex_hull(pts))
	_cols.append(Color(depth, depth, depth, 1.0))
	_canvas.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw_quads() -> void:
	for i in _quads.size():
		if _quads[i].size() > 3:
			var q := _quads[i]
			q.remove_at(q.size() - 1) # höljet upprepar första punkten
			_canvas.draw_colored_polygon(q, _cols[i])
	_quads.clear(); _cols.clear()
