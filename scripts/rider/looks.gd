class_name Looks
extends RefCounted
## Allt man kan välja på åkaren. lock = utmaning som låser upp, tom = från start.

const CATS: Array[String] = ["jacket", "pants", "beanie", "goggles", "board"]
const TITLES := {"jacket": "Jacket", "pants": "Pants", "beanie": "Beanie", "goggles": "Goggles", "board": "Board"}
const ITEMS := {
	"jacket": [
		{"name": "Olive drab", "color": "5f6636", "lock": ""}, {"name": "Blackout", "color": "2a2a2d", "lock": ""},
		{"name": "Rust coat", "color": "a5442a", "lock": "warm"}, {"name": "Grape soda", "color": "5d4585", "lock": "sideways"},
		{"name": "Hazard", "color": "d98a1f", "lock": "method"}, {"name": "Bone", "color": "d9d0bb", "lock": "longway"}],
	"pants": [
		{"name": "Charcoal", "color": "3a3835", "lock": ""}, {"name": "Sand", "color": "b59d72", "lock": ""},
		{"name": "Faded denim", "color": "5c6f86", "lock": ""}, {"name": "Brick", "color": "7f3a2c", "lock": ""}],
	"beanie": [
		{"name": "Black", "color": "1d1d1f", "lock": ""}, {"name": "Mustard", "color": "d3a22c", "lock": ""},
		{"name": "Pine", "color": "2f5546", "lock": ""}, {"name": "Red", "color": "a83226", "lock": ""}],
	"goggles": [
		{"name": "Orange", "color": "ef8420", "lock": ""}, {"name": "Teal", "color": "2fa39a", "lock": ""},
		{"name": "Rose", "color": "d1526f", "lock": ""}, {"name": "Smoke", "color": "4a4e55", "lock": ""}],
	"board": [
		{"name": "Rat Bones", "lock": ""}, {"name": "Checkout", "lock": ""},
		{"name": "First Tracks", "lock": "tracks"}, {"name": "Rust Never Sleeps", "lock": "rusty"},
		{"name": "Send Help", "lock": "send"}, {"name": "Backwards", "lock": "backwards"}],
}


static func unlocked(cat: String, i: int) -> bool:
	var l: String = ITEMS[cat][i].lock
	return l == "" or Game.data.challenges.get(l, false)


static func current(cat: String) -> int:
	return clampi(int(Game.data.look.get(cat, 0)), 0, ITEMS[cat].size() - 1)
