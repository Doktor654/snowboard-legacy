class_name Wipe
extends TextureRect
## Färgen som sveper över skärmen mellan två skärmar. Med en bild blir det bilden som målas fram.

var p := 0.0: set = _set_p
var _m := ShaderMaterial.new()
var _tw: Tween


func _init(img: Texture2D = null) -> void:
	_m.shader = load("res://shaders/wipe.gdshader")
	_m.set_shader_parameter("wall", img != null)
	material = _m
	if img == null:
		var g := PlaceholderTexture2D.new(); g.size = Vector2(4, 4); img = g
	texture = img
	expand_mode = EXPAND_IGNORE_SIZE; stretch_mode = STRETCH_KEEP_ASPECT_COVERED
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_set_p(0.0)


func _set_p(v: float) -> void:
	p = v
	visible = v > 0.0 and v < 2.0
	_m.set_shader_parameter("p", v)
	if is_inside_tree(): _m.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))


func cover(time := 0.42) -> Signal:
	return _go(0.0, 1.0, time)


func reveal(time := 0.50) -> Signal:
	return _go(1.0, 2.0, time)


func _go(a: float, b: float, time: float) -> Signal:
	if _tw: _tw.kill()
	_set_p(a)
	_tw = create_tween()
	_tw.tween_property(self, "p", b, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _tw.finished
