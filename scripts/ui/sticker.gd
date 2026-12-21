class_name Sticker
extends PanelContainer
## Ett klistermärke som smäller fast på skärmen

var title: Label
var sub: Label
var tilt := 0.0


func _init(bg := Style.RED, size_px := 54, sub_px := 24) -> void:
	add_theme_stylebox_override("panel", Style.sticker_box(bg))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	add_child(v)
	title = Style.label("", size_px, Style.on(bg))
	sub = Style.label("", sub_px, Style.on(bg), Style.pen())
	v.add_child(title); v.add_child(sub)


func put(t: String, s := "") -> void:
	title.text = t
	sub.text = s
	sub.visible = s != ""
	reset_size()


func color(bg: Color) -> void:
	add_theme_stylebox_override("panel", Style.sticker_box(bg))
	title.add_theme_color_override("font_color", Style.on(bg))
	sub.add_theme_color_override("font_color", Style.on(bg))


func slap(angle := 0.0) -> void:
	tilt = angle
	pivot_offset = size * 0.5
	visible = true
	modulate.a = 1.0
	scale = Vector2.ONE * 1.7
	rotation = deg_to_rad(angle + 9.0)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2.ONE, 0.16)
	t.tween_property(self, "rotation", deg_to_rad(angle), 0.18)


func peel(time := 0.3) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 0.0, time)
	t.tween_property(self, "rotation", rotation - 0.2, time)
	t.chain().tween_callback(func() -> void: visible = false)
