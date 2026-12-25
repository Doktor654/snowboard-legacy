extends Node
## Skärmbilder: godot res://tests/shot.tscn -- --shot <scenario>
## Spelar ett litet manus med joypad-händelser och sparar png i shots/.

func _ready() -> void:
	var name_ := "ride"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			name_ = a
		elif a.begins_with("--quality="): # 0 = Low, 1 = Medium, 2 = High
			Game.data.quality = int(a.trim_prefix("--quality="))
	seed(7)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var h: TestHarness = load("res://tests/scenes/shot_%s.gd" % name_.get_slice(":", 0)).new()
	h.part = name_.get_slice(":", 1) if ":" in name_ else ""
	h.own_pad()
	add_child(h)
	h.main = load("res://scenes/main.tscn").instantiate()
	if h.has_method("before"):
		h.call("before")
	add_child(h.main)
	await get_tree().physics_frame
	h.rider = h.main.rider
	await h.call("run")
	Game.quit()
