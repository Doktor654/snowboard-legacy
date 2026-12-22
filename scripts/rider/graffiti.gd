class_name Graffiti
extends Node
## Sprayfärg efter brädan när combon växer. Tvåan ger en ren linje, trean ränder och kontur, fyran stjärnor.
## Färgerna hör till brädan. Slås av i inställningarna.

const START := 2 ## Så många tricks i combon innan färgen kommer
const LOOP := 19.0 ## Meter tills mönstret börjar om, jämnt delbart med stjärnor, pilar och rinn
## Färg, kontur och detalj per bräda, i samma ordning som Looks "board"
const PALETTE := [["f04a26", "1b181a", "ffb81c"], ["ffc800", "17151a", "ee3524"], ["ff6f12", "4b2170", "ffc52e"], ["e8500f", "4a1f10", "ffb020"], ["ff2f70", "17131a", "2ec9ee"], ["ffb70f", "2f1f7c", "f0452a"], ["0c9a55", "123a26", "ffb81a"],
	["ff8512", "2b2a2d", "ffd23c"], ["5a55ff", "121016", "b9c6ff"], ["10b3a4", "17151a", "ff86b4"], ["ff9420", "5b2d12", "34b6e6"], ["ffbe12", "24324d", "ee3f2a"], ["f0301f", "17151a", "46bfea"], ["6fdc12", "42208f", "ff3f92"]]

var rider: RiderBody
var terrain: Terrain
var tracker: TrickTracker
var fx: SnowFx
var level := 0.0 ## Mjukt följd nivå, 0 = ingen färg
var on := true
var _last := {}
var _along := 0.0
var _splat := false
var _board := -1


func setup(r: RiderBody, t: Terrain, k: TrickTracker, f: SnowFx) -> void:
	rider = r; terrain = t; tracker = k; fx = f
	f.tracked.connect(_on_track)
	k.combo_changed.connect(func() -> void: _splat = k.combo.size() >= START)
	r.teleported.connect(func() -> void: _last = {}; level = 0.0; _splat = false)
	enable(Game.data.graffiti)


func enable(v: bool) -> void:
	on = v
	terrain.show_paint(v)
	if not v:
		level = 0.0; _last = {}
		fx.tint(Color.WHITE, 0.0)


static func palette(board: int) -> Array:
	return PALETTE[posmod(board, PALETTE.size())].map(func(h: String) -> Color: return Color(h))


func goal() -> float:
	var n := tracker.combo.size()
	return float(mini(n, 8)) if on and n >= START else 0.0


func _physics_process(dt: float) -> void:
	if rider == null or not on:
		return
	level = lerpf(level, goal(), 1.0 - exp(-7.0 * dt))
	if level < 0.05:
		level = 0.0
	var b: int = Game.data.look.board
	if level > 0.0 and b != _board:
		_board = b
		for m in terrain.paints: m.colors(palette(b))
	fx.tint(palette(b)[0], clampf(level / 4.0, 0.0, 1.0))
	if rider.state != RiderBody.State.GROUND:
		_last = {}
	elif _splat: # färgen smäller i snön där tricket landade
		_splat = false
		for m in terrain.paints: m.splat(rider.global_position, 0.55 + 0.11 * goal(), 1.0, randf())


func _on_track(a: Dictionary, b: Dictionary) -> void:
	if level <= 0.0 or rider.state != RiderBody.State.GROUND:
		_last = {}
		return
	var c := {"pos": b.pos, "side": b.side, "level": level, "alpha": clampf(level / float(START), 0.0, 1.0),
		"half": minf(0.05 + 0.055 * level, 0.42) * clampf(level / float(START), 0.0, 1.0)}
	_along += a.pos.distance_to(b.pos)
	if _along > LOOP: # små tal, annars räcker inte precisionen till rena kanter
		_along -= LOOP
		if not _last.is_empty(): _last.along -= LOOP
	c.along = _along
	if not _last.is_empty() and _last.pos.distance_to(c.pos) < 2.0:
		for m in terrain.paints: m.strip(_last, c)
	_last = c
