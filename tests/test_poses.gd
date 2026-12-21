extends TestHarness
## Var ligger varje pose jämfört med vad lederna klarar?
func run() -> void:
	var vis: RiderVisual = main.vis
	vis.set_process(false)
	var range_ := {}; var bad: Array[String] = []
	for n: String in RiderVisual._lib:
		var src: Array = RiderVisual._lib[n]
		for i in vis._rot.size(): vis._rot[i] = (src[0][i] as Quaternion).normalized()
		vis._hips = src[1]; vis._feet()
		var q := vis.body_rotations()
		for j: String in JointLimits.JOINTS:
			var d: Array = JointLimits.JOINTS[j]
			var m := JointLimits.measure(j, q[d[0]], q[d[1]])
			var e := JointLimits.excess(j, q[d[0]], q[d[1]])
			if not range_.has(j): range_[j] = [999.0, -999.0, 0.0, "", ""]
			if m.x < range_[j][0]: range_[j][0] = m.x
			if m.x > range_[j][1]: range_[j][1] = m.x; range_[j][3] = n
			if m.y > range_[j][2]: range_[j][2] = m.y; range_[j][4] = n
			if e > 1.0: bad.append("%s/%s +%.0f" % [n, j, e])
	for j: String in range_: print("  %-11s %4.0f .. %4.0f (%s)  | andra %3.0f (%s)  gräns %s" % [j, range_[j][0], range_[j][1], range_[j][3], range_[j][2], range_[j][4], JointLimits.JOINTS[j][3]])
	print("  utanför: %d  %s" % [bad.size(), ", ".join(bad.slice(0, 40))])
	check(bad.is_empty(), "alla poser inom ledernas gränser")
