class_name Challenges
extends Node
## Åtta utmaningar knutna till spots. Klarade sparas.

signal completed(c: Dictionary)

## s/x = var skylten står.
const LIST: Array[Dictionary] = [
	{"id": "tracks", "name": "First Tracks", "text": "Ride top to bottom without a bail", "s": 14, "x": 5},
	{"id": "warm", "name": "Warmed Up", "text": "Clean 360 off the small jump", "s": 198, "x": -13},
	{"id": "rusty", "name": "Rusty", "text": "50-50 the whole first rail", "s": 248, "x": 11},
	{"id": "sideways", "name": "Sideways", "text": "Boardslide a box and land it clean", "s": 294, "x": -14},
	{"id": "send", "name": "Send It", "text": "720 with a grab off the big jump", "s": 384, "x": -16},
	{"id": "method", "name": "Method Acting", "text": "Tweak a method for one second off the big jump", "s": 390, "x": 2},
	{"id": "backwards", "name": "Backwards Day", "text": "Land a trick in switch, then chain another", "s": 486, "x": 3.2},
	{"id": "longway", "name": "The Long Way", "text": "One combo from the big jump to the end of the long rail", "s": 574, "x": 5},
]

var tracker: TrickTracker
var clean_run := false
var list: Array[Dictionary] = [] ## Den här banans utmaningar


func setup(tr: TrickTracker, course := "hill") -> void:
	tracker = tr
	if course != "hill": # gatans egna utmaningar kommer senare
		return
	list = LIST
	tr.trick_landed.connect(_on_trick)
	tr.rider.bailed.connect(func(_c: String) -> void: clean_run = false)


func is_done(id: String) -> bool:
	return Game.data.challenges.get(id, false)


func done_count() -> int:
	var n := 0
	for c in list:
		n += 1 if is_done(c.id) else 0
	return n


func run_started() -> void:
	clean_run = true


func teleported() -> void:
	clean_run = false


func finished() -> void:
	if clean_run and list.size():
		_complete("tracks")


func _complete(id: String) -> void:
	if is_done(id):
		return
	Game.data.challenges[id] = true
	Game.save()
	for c in list:
		if c.id == id:
			completed.emit(c)


func _on_trick(t: Dictionary) -> void:
	var clean: bool = t.get("quality", 0) == RiderBody.Landing.CLEAN
	match t.kind:
		"air":
			if t.kicker == "small" and t.spin >= 360 and clean:
				_complete("warm")
			if t.kicker == "big":
				if t.spin >= 720 and not t.grabs.is_empty():
					_complete("send")
				if t.tweaked.get("Method", 0.0) >= 1.0:
					_complete("method")
		"grind":
			if t.rail == "rust" and t.full and t.slide < 0.05:
				_complete("rusty")
			if t.rail == "long" and rider_at_end(t):
				for o in tracker.combo:
					if o.kind == "air" and o.kicker == "big":
						_complete("longway")
		"rail_exit":
			if t.grind.box and t.grind.slide > 0.2 and clean:
				_complete("sideways")
	if t.kind != "rail_exit" and tracker.combo.size() >= 2:
		var prev: Dictionary = tracker.combo[-2]
		if prev.kind == "air" and prev.to_switch and not prev.switch:
			_complete("backwards")


func rider_at_end(_t: Dictionary) -> bool:
	var g := tracker.rider.grind
	return g.dist >= tracker.course.rail_by_id["long"].length - 0.1
