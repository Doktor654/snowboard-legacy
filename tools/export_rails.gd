extends SceneTree
## Skriver railens exakta punkter och marken under dem till data/rails_geo.json (läses av props.py)

func _init() -> void:
	var c := Course.new()
	var f := c.load_field()
	c.build_rails()
	var out := []
	for r in c.rails:
		var pts := []
		for p in r.points:
			pts.append([p.x, p.y, p.z])
		var posts := []
		var n := maxi(2, int(round(r.length / 3.6)) + 1)
		for i in n:
			var p := r.at(lerpf(0.35, r.length - 0.35, i / float(n - 1)))
			posts.append([p.x, p.y, p.z, f.height(p.x, p.z)])
		out.append({"id": r.id, "box": r.kind == GrindRail.Kind.BOX, "points": pts, "posts": posts})
	FileAccess.open("res://data/rails_geo.json", FileAccess.WRITE).store_string(JSON.stringify(out, " "))
	print("rails: ", out.size())
	c.free()
	quit()
