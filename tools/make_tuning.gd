extends SceneTree
func _init() -> void:
	print(ResourceSaver.save(RideTuning.new(), "res://data/ride_tuning.tres"))
	quit()
