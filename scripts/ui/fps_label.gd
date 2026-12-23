class_name FpsLabel
extends CanvasLayer
## Bilder per sekund längst upp i vänstra hörnet, även i menyerna. Slås på med Show FPS i inställningarna.

var label: Label
var _n := 0
var _from := 0


func _ready() -> void:
	layer = 60
	process_mode = PROCESS_MODE_ALWAYS
	label = Style.label("", 28, Style.PAPER)
	label.add_theme_color_override("font_outline_color", Style.INK); label.add_theme_constant_override("outline_size", 10)
	label.position = Vector2(16, 4)
	add_child(label)
	enable(Game.data.show_fps)


func enable(on: bool) -> void:
	visible = on; set_process(on)
	_n = 0; _from = Time.get_ticks_usec(); label.text = "-- FPS"


## Räknas om två gånger i sekunden, så att siffran går att läsa
func _process(_dt: float) -> void:
	_n += 1
	var t := (Time.get_ticks_usec() - _from) / 1000000.0
	if t < 0.5: return
	var fps := roundi(_n / t)
	label.text = "%d FPS" % fps
	label.add_theme_color_override("font_color", Tagg.LIME if fps >= 58 else (Style.GOLD if fps >= 40 else Tagg.HOT))
	_n = 0; _from = Time.get_ticks_usec()
