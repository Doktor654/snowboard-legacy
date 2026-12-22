class_name Looks
extends RefCounted
## Allt man kan välja på åkaren. Allt är öppet från start.

const TITLES := {"face": "Face", "skin": "Skin", "hair": "Hair", "haircol": "Hair color", "beard": "Beard",
	"under": "Shirt", "jacket": "Jacket", "pants": "Pants", "gloves": "Gloves",
	"hat": "Hat", "hatcol": "Hat color", "goggles": "Goggles", "lens": "Lens", "buff": "Buff", "buffcol": "Buff color", "board": "Board"}
## Flikar i garderoben
const TABS := [["Rider", ["face", "skin", "hair", "haircol", "beard"]], ["Clothes", ["under", "jacket", "pants", "gloves"]],
	["Head", ["hat", "hatcol", "goggles", "lens", "buff", "buffcol"]], ["Board", ["board"]]]
const DEFAULT := {"face": 0, "skin": 1, "hair": 1, "haircol": 1, "beard": 0, "under": 5, "jacket": 0, "pants": 0, "gloves": 1,
	"hat": 1, "hatcol": 0, "goggles": 1, "lens": 0, "buff": 0, "buffcol": 0, "board": 0}
const S := "res://assets/textures/sticker_%d.png"
const FRONT := Vector4(0.36, 1.33, 0.20, 0.10)
const BACK := Vector4(1.08, 1.30, 0.32, 0.16)
const PATCH := Vector4(0.46, 1.33, 0.085, 0.0425)
const ITEMS := { # col = linjära värden
	"face": [{"name": "Nisse", "iris": Vector3(0.13, 0.27, 0.36)}, {"name": "Räkan", "iris": Vector3(0.12, 0.075, 0.04)}, {"name": "Tjocke", "iris": Vector3(0.15, 0.30, 0.20), "freckles": 0.5},
		{"name": "Vega", "iris": Vector3(0.12, 0.30, 0.18), "freckles": 0.35, "fem": true}, {"name": "Dizzy", "iris": Vector3(0.10, 0.05, 0.025)}],
	"skin": [{"name": "Pale", "col": Vector3(0.68, 0.42, 0.32)}, {"name": "Fair", "col": Vector3(0.60, 0.335, 0.225)}, {"name": "Warm", "col": Vector3(0.50, 0.265, 0.155)},
		{"name": "Tan", "col": Vector3(0.38, 0.19, 0.105)}, {"name": "Brown", "col": Vector3(0.215, 0.105, 0.060)}, {"name": "Deep", "col": Vector3(0.115, 0.055, 0.034)}],
	"hair": [{"name": "Buzz cut", "mesh": "buzz"}, {"name": "Crop", "mesh": "crop"}, {"name": "Spikes", "mesh": "spikes"}, {"name": "Slicked back", "mesh": "slick"}, {"name": "Mohawk", "mesh": "mohawk"},
		{"name": "Mullet", "mesh": "mullet"}, {"name": "Shag", "mesh": "shag"}, {"name": "Curls", "mesh": "curls"}, {"name": "Afro", "mesh": "afro"}, {"name": "Bob", "mesh": "bob"}, {"name": "Long", "mesh": "long"},
		{"name": "Bun", "mesh": "bun"}, {"name": "Braids", "mesh": "braids"}, {"name": "Dreads", "mesh": "dreads"}, {"name": "Shaved", "mesh": ""}],
	"haircol": [{"name": "Black", "col": Vector3(0.022, 0.015, 0.012)}, {"name": "Brown", "col": Vector3(0.12, 0.062, 0.030)}, {"name": "Dirty blond", "col": Vector3(0.30, 0.18, 0.085)},
		{"name": "Blond", "col": Vector3(0.58, 0.40, 0.19)}, {"name": "Ginger", "col": Vector3(0.42, 0.15, 0.045)}, {"name": "Bleached", "col": Vector3(0.80, 0.68, 0.46), "root": Vector3(0.12, 0.07, 0.04)},
		{"name": "Frosted tips", "col": Vector3(0.10, 0.052, 0.026), "tip": Vector3(0.80, 0.62, 0.32)}, {"name": "Cherry", "col": Vector3(0.36, 0.022, 0.045), "root": Vector3(0.10, 0.03, 0.03)},
		{"name": "Slime", "col": Vector3(0.20, 0.46, 0.05), "root": Vector3(0.05, 0.05, 0.02)}, {"name": "Blue tips", "col": Vector3(0.03, 0.022, 0.020), "tip": Vector3(0.03, 0.22, 0.60)}, {"name": "Grey", "col": Vector3(0.34, 0.33, 0.32)}],
	"beard": [{"name": "None", "mesh": "", "stub": 0.0}, {"name": "Stubble", "mesh": "", "stub": 0.85}, {"name": "Chin", "mesh": "chin", "stub": 0.35}, {"name": "Goatee", "mesh": "goatee", "stub": 0.5}, {"name": "Full", "mesh": "full", "stub": 0.6}],
	"under": [
		{"name": "Bone tee", "mesh": "tee", "color": "cfc6b0", "print": [S % 0, FRONT, S % 0, BACK]}, {"name": "Black tee", "mesh": "tee", "color": "262527", "print": [S % 1, FRONT, S % 1, BACK]},
		{"name": "Rust tee", "mesh": "tee", "color": "96452c", "print": [S % 5, FRONT, S % 5, BACK]}, {"name": "Teal tee", "mesh": "tee", "color": "2c6f6a", "print": [S % 2, FRONT, S % 2, BACK]},
		{"name": "Grey tee", "mesh": "tee", "color": "85837f", "print": [S % 4, FRONT, S % 4, BACK]},
		{"name": "Black hoodie", "mesh": "hoodie", "color": "2b2a2d", "print": [S % 0, FRONT, S % 0, BACK]}, {"name": "Grey hoodie", "mesh": "hoodie", "color": "7f7d79", "print": [S % 5, FRONT, S % 5, BACK]},
		{"name": "Mustard hoodie", "mesh": "hoodie", "color": "bd8a24", "print": [S % 1, FRONT, S % 1, BACK]}, {"name": "Wine hoodie", "mesh": "hoodie", "color": "6d2430", "print": [S % 2, FRONT, S % 2, BACK]},
		{"name": "Pine hoodie", "mesh": "hoodie", "color": "2f5546", "print": [S % 4, FRONT, S % 4, BACK]}],
	"jacket": [
		{"name": "Olive drab", "color": "5f6636", "print": [S % 0, PATCH, S % 1, BACK]}, {"name": "Blackout", "color": "2a2a2d", "print": [S % 5, PATCH, S % 5, BACK]},
		{"name": "Rust coat", "color": "a5442a", "print": [S % 1, PATCH, S % 1, BACK]}, {"name": "Grape soda", "color": "5d4585", "print": [S % 2, PATCH, S % 2, BACK]},
		{"name": "Hazard", "color": "d98a1f", "print": [S % 1, PATCH, S % 4, BACK]}, {"name": "Bone", "color": "d9d0bb", "print": [S % 3, PATCH, S % 0, BACK]}, {"name": "No jacket", "color": ""}],
	"pants": [{"name": "Charcoal", "color": "3a3835"}, {"name": "Sand", "color": "b59d72"}, {"name": "Faded denim", "color": "5c6f86"}, {"name": "Brick", "color": "7f3a2c"}, {"name": "Army", "color": "565a38"}],
	"gloves": [{"name": "Bare hands", "mesh": ""}, {"name": "Black gloves", "mesh": "gloves", "color": "26231f"}, {"name": "Tan gloves", "mesh": "gloves", "color": "a5763f"},
		{"name": "Black mittens", "mesh": "mittens", "color": "26231f"}, {"name": "Red mittens", "mesh": "mittens", "color": "93301f"}, {"name": "Work mittens", "mesh": "mittens", "color": "c19a4e"}],
	"hat": [{"name": "None", "mesh": ""}, {"name": "Beanie", "mesh": "beanie"}, {"name": "Slouch beanie", "mesh": "slouch"}, {"name": "Cap", "mesh": "cap"}, {"name": "Cap backwards", "mesh": "cap_back"}],
	"hatcol": [{"name": "Black", "color": "1d1d1f"}, {"name": "Mustard", "color": "d3a22c"}, {"name": "Pine", "color": "2f5546"}, {"name": "Red", "color": "a83226"}, {"name": "Bone", "color": "cfc6b0"}, {"name": "Navy", "color": "27344f"}],
	"goggles": [{"name": "Off", "mesh": ""}, {"name": "On", "mesh": "on"}, {"name": "Pushed up", "mesh": "up"}],
	"lens": [{"name": "Lava", "color": "ff6a1a", "low": "d0203f"}, {"name": "Ice", "color": "39c0e0", "low": "2f4fc8"}, {"name": "Rose", "color": "f0709a", "low": "8a3fc0"},
		{"name": "Smoke", "color": "8a93a0", "low": "2c3038"}, {"name": "Gold", "color": "ffcf3a", "low": "e0701c"}, {"name": "Toxic", "color": "a8e23a", "low": "1f9a72"}],
	"buff": [{"name": "Off", "mesh": ""}, {"name": "Around the neck", "mesh": "buff"}, {"name": "Over the face", "mesh": "buff_up"}],
	"buffcol": [{"name": "Red", "color": "b8442a"}, {"name": "Black", "color": "222123"}, {"name": "Teal", "color": "2b7d77"}, {"name": "Bone", "color": "d6cdb6"}],
	"board": [{"name": "Rat Bones"}, {"name": "Checkout"}, {"name": "First Tracks"}, {"name": "Rust Never Sleeps"}, {"name": "Send Help"}, {"name": "Backwards"}],
}


static func index(cat: String, look: Dictionary) -> int:
	return clampi(int(look.get(cat, DEFAULT[cat])), 0, ITEMS[cat].size() - 1)


static func item(cat: String, look: Dictionary) -> Dictionary:
	return ITEMS[cat][index(cat, look)]


static func current(cat: String) -> int:
	return index(cat, Game.data.look)
