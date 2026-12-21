extends Node
## Skärmbilder: godot res://tests/shot.tscn -- --shot <scenario>
## Spelar ett litet manus med joypad-händelser och sparar png i shots/.

func _ready() -> void:
	var name_ := "ride"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			name_ = a
	seed(7)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var h: TestHarness = load("res://tests/scenes/shot_%s.gd" % name_).new()
	add_child(h)
	h.main = load("res://scenes/main.tscn").instantiate()
	if h.has_method("before"):
		h.call("before")
	add_child(h.main)
	await get_tree().physics_frame
	h.rider = h.main.rider
	await h.call("run")
	get_tree().quit()
