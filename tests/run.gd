extends Node
## godot --headless --fixed-fps 120 res://tests/run.tscn -- --test [svit]

func _ready() -> void:
	var suite := "ride"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			suite = a
	var part := ""
	if ":" in suite:
		part = suite.get_slice(":", 1)
		suite = suite.get_slice(":", 0)
	seed(7)
	var h: TestHarness = load("res://tests/test_%s.gd" % suite).new()
	h.part = part
	add_child(h)
	h.main = load("res://scenes/main.tscn").instantiate()
	h.main.set("test_slope", suite in ["ride", "air", "grab", "rail"])
	if suite == "street": h.main.course_id = "street"
	if h.has_method("before"):
		h.call("before")
	add_child(h.main)
	await get_tree().physics_frame
	h.rider = h.main.rider
	await h.call("run")
	print("SVIT %s: %d ok, %d fel" % [suite + (":" + part if part else ""), h.passed, h.fails.size()])
	for f in h.fails:
		print("  -> ", f)
	Game.quit(1 if h.fails.size() else 0)
