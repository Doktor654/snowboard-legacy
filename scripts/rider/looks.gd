class_name Looks
extends RefCounted
## Allt man kan välja på åkaren. Allt är öppet från start.

const TITLES := {"face": "Face", "skin": "Skin", "hair": "Hair", "haircol": "Hair color", "beard": "Beard",
	"under": "Shirt", "jacket": "Jacket", "pants": "Pants", "pantsfit": "Pants fit", "boxers": "Boxers with sagging pants", "gloves": "Gloves",
	"hat": "Hat", "hatfit": "Hat fit", "goggles": "Goggles", "frame": "Frame", "lens": "Lens", "buff": "Buff & balaclava", "buffcol": "Buff style", "board": "Board", "boots": "Boots", "back": "On the back"}
## Flikar i garderoben
const TABS := [["Rider", ["face", "skin", "hair", "haircol", "beard"]], ["Clothes", ["under", "jacket", "pants", "pantsfit", "boxers", "gloves", "boots"]],
	["Head", ["hat", "hatfit", "goggles", "frame", "lens", "buff", "buffcol"]], ["Board", ["board"]], ["Back", ["back"]]]
const DEFAULT := {"face": 0, "skin": 1, "hair": 1, "haircol": 1, "beard": 0, "under": 7, "jacket": 0, "pants": 0, "pantsfit": 0, "boxers": 0, "gloves": 1,
	"hat": 1, "hatfit": 0, "goggles": 1, "frame": 0, "lens": 0, "buff": 0, "buffcol": 0, "board": 0, "boots": 0, "back": 0}
## Tryck ritas av tools/make_prints.py: <id>_map täcker hela plagget, <id>_a och <id>_b är skarpa tryck i egna rutor
const PRINTS := "res://assets/textures/wear/"
## Var plaggens ytor ligger i meter: x, y, bredd, höjd
const MAP := {"under": Vector4(0, 0, 1.6, 1.8), "jacket": Vector4(0, 0, 1.6, 1.8), "pants": Vector4(0, 0, 1.6, 0.9), "boxers": Vector4(3.2, 3.2, 1.0, 0.12), "hat": Vector4(3.2, 3.2, 0.58, 0.58), "buff": Vector4(3.2, 3.2, 0.58, 0.4),
	"glove": Vector4(3.24, 3.17, 0.32, 0.22), "frame": Vector4(3.2, 3.17, 0.54, 0.07), "strap": Vector4(3.2, 3.175, 0.3, 0.05)}
# mitt och storlek i meter för trycken
const FRONT := Vector4(0.36, 1.31, 0.30, 0.30)
const BACK := Vector4(1.08, 1.28, 0.36, 0.36)
const CHEST := Vector4(0.45, 1.37, 0.10, 0.10)
const PATCH := Vector4(0.46, 1.33, 0.10, 0.10)
const ITEMS := { # col = linjära värden
	"face": [{"name": "Nisse", "iris": Vector3(0.13, 0.27, 0.36)}, {"name": "Räkan", "iris": Vector3(0.12, 0.075, 0.04)}, {"name": "Tjocke", "iris": Vector3(0.15, 0.30, 0.20), "freckles": 0.5},
		{"name": "Vega", "iris": Vector3(0.12, 0.30, 0.18), "freckles": 0.35, "fem": true}, {"name": "Dizzy", "iris": Vector3(0.10, 0.05, 0.025)}],
	"skin": [{"name": "Pale", "col": Vector3(0.68, 0.42, 0.32)}, {"name": "Fair", "col": Vector3(0.60, 0.335, 0.225)}, {"name": "Warm", "col": Vector3(0.50, 0.265, 0.155)},
		{"name": "Tan", "col": Vector3(0.38, 0.19, 0.105)}, {"name": "Brown", "col": Vector3(0.215, 0.105, 0.060)}, {"name": "Deep", "col": Vector3(0.115, 0.055, 0.034)}],
	"hair": [{"name": "Buzz cut", "mesh": "buzz"}, {"name": "Crop", "mesh": "crop"}, {"name": "Spikes", "mesh": "spikes"}, {"name": "Slicked back", "mesh": "slick"}, {"name": "Mohawk", "mesh": "mohawk"},
		{"name": "Mullet", "mesh": "mullet"}, {"name": "Shag", "mesh": "shag"}, {"name": "Curls", "mesh": "curls"}, {"name": "Afro", "mesh": "afro"}, {"name": "Bob", "mesh": "bob"}, {"name": "Long", "mesh": "long"},
		{"name": "Bun", "mesh": "bun"}, {"name": "Braids", "mesh": "braids"}, {"name": "Dreads", "mesh": "dreads"}, {"name": "Shaved", "mesh": ""},
		{"name": "Backslick flip", "mesh": "backslick", "extra": true}, {"name": "Middle part", "mesh": "mittbena", "extra": true}, {"name": "Surf shag", "mesh": "surf", "extra": true}, {"name": "Hockeyfrilla", "mesh": "hockey", "extra": true}],
	"haircol": [{"name": "Black", "col": Vector3(0.022, 0.015, 0.012)}, {"name": "Brown", "col": Vector3(0.12, 0.062, 0.030)}, {"name": "Dirty blond", "col": Vector3(0.30, 0.18, 0.085)},
		{"name": "Blond", "col": Vector3(0.58, 0.40, 0.19)}, {"name": "Ginger", "col": Vector3(0.42, 0.15, 0.045)}, {"name": "Bleached", "col": Vector3(0.80, 0.68, 0.46), "root": Vector3(0.12, 0.07, 0.04)},
		{"name": "Frosted tips", "col": Vector3(0.10, 0.052, 0.026), "tip": Vector3(0.80, 0.62, 0.32)}, {"name": "Cherry", "col": Vector3(0.36, 0.022, 0.045), "root": Vector3(0.10, 0.03, 0.03)},
		{"name": "Slime", "col": Vector3(0.20, 0.46, 0.05), "root": Vector3(0.05, 0.05, 0.02)}, {"name": "Blue tips", "col": Vector3(0.03, 0.022, 0.020), "tip": Vector3(0.03, 0.22, 0.60)}, {"name": "Grey", "col": Vector3(0.34, 0.33, 0.32)}],
	"beard": [{"name": "None", "mesh": "", "stub": 0.0}, {"name": "Stubble", "mesh": "", "stub": 0.85}, {"name": "Chin", "mesh": "chin", "stub": 0.35}, {"name": "Goatee", "mesh": "goatee", "stub": 0.5}, {"name": "Full", "mesh": "full", "stub": 0.6}],
	"under": [
		{"name": "Slask tee", "mesh": "tee", "color": "d6cdb8", "id": "t_slask", "len": "m", "a": Vector4(0.360, 1.345, 0.480, 0.240), "b": Vector4(1.085, 1.265, 0.479, 0.427)}, {"name": "Hailstorm tee", "mesh": "tee", "color": "232326", "id": "t_hagel", "len": "l", "a": Vector4(0.360, 1.330, 0.492, 0.304), "b": Vector4(1.085, 1.270, 0.492, 0.400)},
		{"name": "Local pest tee", "mesh": "tee", "color": "96452c", "id": "t_ratta", "len": "s", "a": Vector4(0.364, 1.310, 0.495, 0.378), "b": Vector4(1.085, 1.295, 0.494, 0.343)}, {"name": "Smoke break tee", "mesh": "tee", "color": "e3a9ab", "id": "t_fimp", "len": "m", "a": Vector4(0.360, 1.310, 0.486, 0.360), "b": Vector4(1.085, 1.260, 0.490, 0.437)},
		{"name": "Fan vad kallt tee", "mesh": "tee", "color": "e8e4da", "id": "t_fan", "len": "s", "a": Vector4(0.360, 1.300, 0.466, 0.408), "b": Vector4(1.085, 1.270, 0.490, 0.408)}, {"name": "Bärs 03 jersey", "mesh": "tee", "color": "2d6a45", "id": "t_bars", "len": "l", "a": Vector4(0.360, 1.330, 0.492, 0.360), "b": Vector4(1.085, 1.270, 0.494, 0.431)},
		{"name": "Gnag tie-dye", "mesh": "tee", "color": "6a4a92", "id": "t_gnag", "len": "m", "a": Vector4(0.360, 1.320, 0.492, 0.216), "b": Vector4(1.085, 1.280, 0.501, 0.388)},
		{"name": "Slask sleeve hoodie", "mesh": "hoodie", "color": "252427", "id": "h_slask", "len": "l", "a": Vector4(0.360, 1.230, 0.351, 0.090), "b": Vector4(1.085, 1.240, 0.484, 0.500)}, {"name": "Gnag split hoodie", "mesh": "hoodie", "color": "a83c50", "id": "h_gnag", "len": "s", "a": Vector4(0.360, 1.300, 0.498, 0.140), "b": Vector4(1.085, 1.270, 0.502, 0.380)},
		{"name": "Hagel varsity", "mesh": "hoodie", "color": "c08d25", "id": "h_hagel", "len": "s", "a": Vector4(0.360, 1.312, 0.491, 0.210), "b": Vector4(1.085, 1.285, 0.504, 0.336)}, {"name": "Duvslag hoodie", "mesh": "hoodie", "color": "8b929a", "id": "h_duva", "len": "m", "a": Vector4(0.360, 1.375, 0.480, 0.320), "b": Vector4(1.085, 1.275, 0.501, 0.383)},
		{"name": "Knuckle hoodie", "mesh": "hoodie", "color": "6d2430", "id": "h_knuckle", "len": "m", "a": Vector4(0.360, 1.330, 0.463, 0.242), "b": Vector4(1.085, 1.280, 0.486, 0.336)}, {"name": "Helvete bleach", "mesh": "hoodie", "color": "24332c", "id": "h_helvete", "len": "l", "a": Vector4(0.360, 1.350, 0.491, 0.177), "b": Vector4(1.085, 1.270, 0.502, 0.418)},
		{"name": "Plain white tee", "mesh": "tee", "color": "e9e6de", "len": "m", "clean": true},
		{"name": "Plain black tee", "mesh": "tee", "color": "212124", "len": "l", "clean": true},
		{"name": "Small Slask tee", "mesh": "tee", "color": "2c3a55", "id": "t_lslask", "len": "s", "clean": true, "a": Vector4(0.448, 1.400, 0.203, 0.054)},
		{"name": "Small smoke tee", "mesh": "tee", "color": "a9b39a", "id": "t_lfimp", "len": "m", "clean": true, "a": Vector4(0.448, 1.400, 0.175, 0.045)},
		{"name": "Small grin tee", "mesh": "tee", "color": "d9cdb4", "id": "t_lgnag", "len": "l", "clean": true, "a": Vector4(0.448, 1.400, 0.162, 0.081)},
		{"name": "Plain black hoodie", "mesh": "hoodie", "color": "212124", "len": "m", "clean": true},
		{"name": "Plain grey hoodie", "mesh": "hoodie", "color": "a3a5a8", "len": "l", "clean": true},
		{"name": "Cream flake hoodie", "mesh": "hoodie", "color": "ddd3bd", "id": "h_lhagel", "len": "s", "clean": true, "a": Vector4(0.448, 1.390, 0.175, 0.099)},
		{"name": "Forest rat hoodie", "mesh": "hoodie", "color": "2f4a3a", "id": "h_lrat", "len": "m", "clean": true, "a": Vector4(0.448, 1.390, 0.162, 0.108)},
		{"name": "Navy Duvslag hoodie", "mesh": "hoodie", "color": "26324c", "id": "h_lduva", "len": "s", "clean": true, "a": Vector4(0.448, 1.390, 0.216, 0.054)},
		{"name": "Dusty pink FAN hoodie", "mesh": "hoodie", "color": "cf9a98", "id": "h_lfan", "len": "l", "clean": true, "a": Vector4(0.448, 1.400, 0.189, 0.063)},
		{"name": "Brown Slask hoodie", "mesh": "hoodie", "color": "4f3527", "id": "h_brun", "len": "m", "clean": true, "a": Vector4(0.360, 1.308, 0.461, 0.159)},
		{"name": "White rat hoodie", "mesh": "hoodie", "color": "e9e5da", "id": "h_vitratt", "len": "l", "clean": true, "a": Vector4(0.500, 1.400, 0.175, 0.045), "b": Vector4(1.085, 1.275, 0.485, 0.372)},
		{"name": "Black pigeon hoodie", "mesh": "hoodie", "color": "1f1f22", "id": "h_svartduva", "len": "l", "clean": true, "a": Vector4(0.500, 1.400, 0.081, 0.054), "b": Vector4(1.085, 1.270, 0.500, 0.372)},
		{"name": "Sky Folköl hoodie", "mesh": "hoodie", "color": "8fb4cc", "id": "h_folk", "len": "m", "clean": true, "a": Vector4(0.360, 1.288, 0.456, 0.176)},
		{"name": "Red Fan vad kallt hoodie", "mesh": "hoodie", "color": "a62a20", "id": "h_rodfan", "len": "m", "clean": true, "a": Vector4(0.500, 1.400, 0.148, 0.050), "b": Vector4(1.085, 1.280, 0.500, 0.353)},
		{"name": "Lilac grin hoodie", "mesh": "hoodie", "color": "a694c6", "id": "h_lila", "len": "s", "clean": true, "a": Vector4(0.508, 1.396, 0.203, 0.090)},
		{"name": "Sage sleeve hoodie", "mesh": "hoodie", "color": "8d9c7e", "id": "h_salvia", "len": "l", "clean": true},
		{"name": "Charcoal Plogbil hoodie", "mesh": "hoodie", "color": "414247", "id": "h_kol", "len": "m", "clean": true, "a": Vector4(0.510, 1.400, 0.175, 0.045)},
		{"name": "Kladd tee", "mesh": "tee", "color": "e2c465", "id": "t_kladd", "len": "l", "clean": true, "a": Vector4(0.360, 1.330, 0.465, 0.150)},
		{"name": "Bone flake hoodie", "mesh": "hoodie", "color": "dcd5c4", "id": "h_ben", "len": "m", "clean": true, "a": Vector4(0.500, 1.400, 0.148, 0.040), "b": Vector4(1.085, 1.275, 0.441, 0.294)},
		{"name": "Pine Duvslag hoodie", "mesh": "hoodie", "color": "2b4a3b", "id": "h_tall", "len": "l", "clean": true, "a": Vector4(0.500, 1.400, 0.121, 0.054), "b": Vector4(1.085, 1.275, 0.485, 0.294)},
		{"name": "Rust Folköl hoodie", "mesh": "hoodie", "color": "94401f", "id": "h_rost", "len": "m", "clean": true, "a": Vector4(0.500, 1.400, 0.162, 0.054)},
		{"name": "Navy Slask tee", "mesh": "tee", "color": "26324c", "id": "t_marin", "len": "l", "clean": true, "a": Vector4(0.448, 1.400, 0.148, 0.045), "b": Vector4(1.085, 1.290, 0.421, 0.136)}],
	"jacket": [
		{"name": "Olive drab", "color": "5f6636", "id": "j_army", "len": "m", "a": Vector4(0.466, 1.438, 0.204, 0.048), "b": Vector4(1.085, 1.275, 0.508, 0.339)}, {"name": "No lift blackout", "color": "2a2a2d", "id": "j_nolift", "len": "l", "a": Vector4(0.452, 1.330, 0.117, 0.078), "b": Vector4(1.085, 1.302, 0.470, 0.351)},
		{"name": "Rust flannel", "color": "a5442a", "id": "j_flannel", "len": "m", "a": Vector4(0.452, 1.428, 0.119, 0.108), "b": Vector4(1.085, 1.275, 0.503, 0.335)}, {"name": "Grape soda 93", "color": "5d4585", "id": "j_grape", "len": "s", "a": Vector4(0.452, 1.338, 0.122, 0.075), "b": Vector4(1.085, 1.260, 0.487, 0.271)},
		{"name": "Plogbil hi-vis", "color": "e0701a", "id": "j_plog", "len": "l", "a": Vector4(0.452, 1.330, 0.135, 0.068), "b": Vector4(1.085, 1.320, 0.503, 0.302)}, {"name": "Tagged bone", "color": "ddd4c0", "id": "j_tagged", "len": "s", "a": Vector4(0.452, 1.330, 0.140, 0.079), "b": Vector4(1.085, 1.280, 0.499, 0.301)}, {"name": "No jacket", "color": ""},
		{"name": "Plain black jacket", "color": "232326", "len": "s", "clean": true},
		{"name": "Sand jacket", "color": "bba987", "id": "j_lgnag", "len": "m", "clean": true, "a": Vector4(0.452, 1.330, 0.175, 0.045)},
		{"name": "Forest jacket", "color": "33493b", "id": "j_lslask", "len": "l", "clean": true, "a": Vector4(0.452, 1.330, 0.175, 0.045)},
		{"name": "Dusty blue jacket", "color": "6d8398", "id": "j_lhagel", "len": "s", "clean": true, "a": Vector4(0.452, 1.330, 0.148, 0.099)},
		{"name": "Bone jacket", "color": "dcd5c4", "len": "m", "clean": true},
		{"name": "Navy block jacket", "color": "26324c", "id": "j_block", "len": "m", "clean": true, "b": Vector4(1.085, 1.318, 0.465, 0.120)},
		{"name": "Half and Half jacket", "color": "8fb4cc", "id": "j_halv", "len": "m", "clean": true, "b": Vector4(1.085, 1.318, 0.465, 0.120)},
		{"name": "Lights Out jacket", "color": "1c1c1f", "id": "j_natt", "len": "m", "clean": true, "b": Vector4(1.085, 1.318, 0.465, 0.120)},
		{"name": "Hotell Slask bathrobe", "mesh": "robe", "color": "e9e6de", "trim": "26324c", "id": "r_hotell", "clean": true, "a": Vector4(0.582, 1.225, 0.113, 0.090), "b": Vector4(1.085, 1.270, 0.420, 0.210)},
		{"name": "Direktör bathrobe", "mesh": "robe", "color": "5e1a28", "trim": "c9982f", "id": "r_vin", "clean": true, "a": Vector4(0.588, 1.225, 0.135, 0.030)},
		{"name": "Pale blue Duvslag bathrobe", "mesh": "robe", "color": "9dbdd2", "trim": "e9e6de", "id": "r_duva", "clean": true, "a": Vector4(0.582, 1.225, 0.113, 0.060)},
		{"name": "Folköl bathrobe", "mesh": "robe", "color": "2b4a3b", "trim": "ddd4c0", "id": "r_folk", "clean": true, "b": Vector4(1.085, 1.270, 0.450, 0.170)}],
	"pants": [{"name": "Pin charcoal", "color": "3a3835", "id": "p_pins"}, {"name": "Painter sand", "color": "b59d72", "id": "p_painter"}, {"name": "Patched denim", "color": "5c6f86", "id": "p_denim"},
		{"name": "Red tartan", "color": "8a2a22", "id": "p_tartan"}, {"name": "Rat camo", "color": "565a38", "id": "p_camo"}, {"name": "Checker side", "color": "1f1f21", "id": "p_checker"},
		{"name": "Plain black", "color": "222225", "cargo": false, "clean": true},
		{"name": "Washed jeans", "color": "6d86a2", "id": "p_jeans", "cargo": false, "clean": true},
		{"name": "Black jeans", "color": "29292d", "id": "p_bjeans", "cargo": false, "clean": true},
		{"name": "Stone", "color": "b9ad94", "cargo": false, "clean": true},
		{"name": "Olive cargos", "color": "4e5437", "cargo": true, "clean": true},
		{"name": "Cream", "color": "ddd4c0", "cargo": false, "clean": true},
		{"name": "Navy track pants", "color": "232e49", "id": "p_track", "cargo": false, "clean": true},
		{"name": "Grey", "color": "85878b", "cargo": false, "clean": true},
		{"name": "Red piping", "color": "2b2b2f", "id": "p_pipe", "cargo": false, "clean": true},
		{"name": "Burnt orange", "color": "b3581f", "cargo": false, "clean": true},
		{"name": "Chocolate", "color": "4a382c", "id": "p_choklad", "cargo": false, "clean": true},
		{"name": "Pine pants", "color": "2b4a3b", "id": "p_tall", "cargo": false, "clean": true},
		{"name": "Ice pants", "color": "a9bcc8", "id": "p_is", "cargo": false, "clean": true}],
	"pantsfit": [{"name": "Regular"}, {"name": "Sagging"}],
	"boxers": [{"name": "Slask plaid", "color": "b9301f", "id": "x_slask"}, {"name": "Hagel ball boxers", "color": "ddd6c4", "id": "x_hagel"}, {"name": "Folköl boxers", "color": "e4dcc6", "id": "x_beer"},
		{"name": "Last smoke boxers", "color": "86b4c6", "id": "x_fimp"}, {"name": "Gnag leopard", "color": "c98f3a", "id": "x_gnag"}, {"name": "Fan vad kallt hearts", "color": "e9e4da", "id": "x_fan"}],
	"gloves": [{"name": "Bare hands", "mesh": ""}, {"name": "Slas kigt gloves", "mesh": "gloves", "color": "26231f", "id": "g_letters"}, {"name": "Work gloves", "mesh": "gloves", "color": "b98a4c", "id": "g_work"},
		{"name": "Checker gloves", "mesh": "gloves", "color": "d8d0bc", "id": "g_checker"}, {"name": "Flame mittens", "mesh": "mittens", "color": "211f1f", "id": "g_flame"},
		{"name": "Grandma mittens", "mesh": "mittens", "color": "9a2c22", "id": "g_knit", "knit": true}, {"name": "Tape mittens", "mesh": "mittens", "color": "c19a4e", "id": "g_tape"}],
	"hat": [{"name": "None", "mesh": ""}, {"name": "Slask beanie", "mesh": "beanie", "color": "1d1d1f", "id": "b_slask"}, {"name": "Beer knit beanie", "mesh": "beanie", "color": "23442f", "id": "b_beer"},
		{"name": "Traffic beanie", "mesh": "beanie", "color": "d9641c", "id": "b_stripe"}, {"name": "Burglar beanie", "mesh": "beanie", "color": "2a3558", "id": "b_fan"}, {"name": "Flame beanie", "mesh": "beanie", "color": "cfc6b0", "id": "b_flame"},
		{"name": "Rat trucker", "mesh": "cap", "color": "ddd5c2", "id": "c_ratta"}, {"name": "Hagel cap", "mesh": "cap", "color": "c4922a", "id": "c_hagel"}, {"name": "Checker cap", "mesh": "cap", "color": "1d1d1f", "id": "c_checker"},
		{"name": "Rat camo cap", "mesh": "cap", "color": "565a38", "id": "c_camo"}, {"name": "Marker cap", "mesh": "cap", "color": "b8b4aa", "id": "c_marker"},
		{"name": "Bone Hagel beanie", "mesh": "beanie", "color": "dcd5c4", "id": "b_ben", "clean": true},
		{"name": "Pine pigeon beanie", "mesh": "beanie", "color": "2b4a3b", "id": "b_tall", "clean": true},
		{"name": "Navy Slask beanie", "mesh": "beanie", "color": "26324c", "id": "b_marin", "clean": true},
		{"name": "Half and Half beanie", "mesh": "beanie", "color": "26324c", "id": "b_halv", "clean": true},
		{"name": "Lights Out beanie", "mesh": "beanie", "color": "1c1c1f", "id": "b_natt", "clean": true},
		{"name": "Rust Folköl beanie", "mesh": "beanie", "color": "94401f", "id": "b_rost", "clean": true},
		{"name": "Mustard rat beanie", "mesh": "beanie", "color": "c9982f", "id": "b_senap", "clean": true},
		{"name": "Grey stripe beanie", "mesh": "beanie", "color": "85878b", "id": "b_gra", "clean": true},
		{"name": "Bone pigeon cap", "mesh": "cap", "color": "dcd5c4", "id": "c_ben", "clean": true},
		{"name": "Lights Out cap", "mesh": "cap", "color": "1f1f22", "id": "c_natt", "clean": true},
		{"name": "Björnfitta", "mesh": "ushanka", "color": "5d6350", "cord": "3f4436", "fur": ["2c1c12", "6b4529", "a97b4e"], "badge": "u_slask"},
		{"name": "Black björnfitta", "mesh": "ushanka", "color": "232326", "cord": "3a3a3e", "fur": ["0c0c0f", "26262b", "55565e"], "badge": "u_hagel"},
		{"name": "Leopard björnfitta", "mesh": "ushanka", "color": "d8568c", "cord": "ddd4c0", "fur": ["6e451c", "cf9440", "f0cd86", "2a1a12"], "badge": "u_grin"}],
	"hatfit": [{"name": "Regular"}, {"name": "Slouchy / backwards"}],
	"goggles": [{"name": "Off", "mesh": ""}, {"name": "On", "mesh": "on"}, {"name": "Pushed up", "mesh": "up"}],
	"frame": [{"name": "Hagel black", "color": "17171a", "strap": "1b1b1d", "id": "f_hagel"}, {"name": "Slask white", "color": "e2dccd", "strap": "b8381f", "id": "f_slask"}, {"name": "Checker", "color": "1a1a1c", "strap": "e2dccd", "id": "f_checker"},
		{"name": "Tape job", "color": "8f9296", "strap": "303033", "id": "f_tape"}, {"name": "Leopard", "color": "b9812f", "strap": "b9812f", "id": "f_leo"}, {"name": "Toxic drip", "color": "2b1f3d", "strap": "2b1f3d", "id": "f_drip"}],
	"lens": [{"name": "Lava", "color": "ff6a1a", "low": "d0203f"}, {"name": "Ice", "color": "39c0e0", "low": "2f4fc8"}, {"name": "Rose", "color": "f0709a", "low": "8a3fc0"},
		{"name": "Smoke", "color": "8a93a0", "low": "2c3038"}, {"name": "Gold", "color": "ffcf3a", "low": "e0701c"}, {"name": "Toxic", "color": "a8e23a", "low": "1f9a72"}],
	"buff": [{"name": "Off", "mesh": ""}, {"name": "Around the neck", "mesh": "buff"}, {"name": "Over the face", "mesh": "buff_up"},
		{"name": "Tube, ear to ear", "mesh": "tube"}, {"name": "Balaclava", "mesh": "bala"}, {"name": "Robber hood", "mesh": "robber"}, {"name": "Balaclava, face out", "mesh": "bala_down"}, {"name": "Spliff", "mesh": "spliff"},
		{"name": "Toothpick", "mesh": "toothpick"}, {"name": "Lollipop", "mesh": "lollipop"}, {"name": "Snus", "mesh": "snus"}],
	"buffcol": [{"name": "Red", "color": "b8442a"}, {"name": "Black", "color": "222123"}, {"name": "Teal", "color": "2b7d77"}, {"name": "Bone", "color": "d6cdb6"},
		{"name": "Ash", "color": "7d8186"}, {"name": "Navy", "color": "26324c"}, {"name": "Olive", "color": "565c38"}, {"name": "Plogbil orange", "color": "d8611c"},
		{"name": "Rånare", "color": "1b1b1e", "rim": "b32a22", "id": "m_ran"}, {"name": "Slask tab", "color": "2a2a2d", "id": "m_slask"}, {"name": "Hagel classic", "color": "e2dccd", "rim": "c4922a", "id": "m_hagel"}, {"name": "Grandma stripes", "color": "2e4a3a", "rim": "d6cdb6", "id": "m_rand"},
		{"name": "Checker", "color": "1b1b1d", "id": "m_check"}, {"name": "Rat paisley", "color": "8c241f", "id": "m_pais"}, {"name": "Gnag leopard", "color": "c4893a", "rim": "1b1a1a", "id": "m_leo"}, {"name": "Flames", "color": "19181a", "id": "m_flam"},
		{"name": "Big grin", "color": "1c1c1f", "id": "m_grin"}, {"name": "Tape job", "color": "8d9094", "rim": "2a2a2d", "id": "m_tape"}],
	"board": [{"name": "Rat Bones"}, {"name": "Checkout"}, {"name": "First Tracks"}, {"name": "Rust Never Sleeps"}, {"name": "Send Help"}, {"name": "Backwards"},
		{"name": "Folköl"}, {"name": "Last Smoke"}, {"name": "Helvete"}, {"name": "Ransom"}, {"name": "Tape Job"}, {"name": "Duvslag"}, {"name": "Ej i trafik"}, {"name": "Skitsamma"},
		{"name": "Bone Line"}, {"name": "Half and Half"}, {"name": "Birch"}, {"name": "Pine Line"}, {"name": "Lights Out"}, {"name": "Big Slask"}, {"name": "Big Hagel"}, {"name": "Big Grin"},
		{"name": "Serveringsbricka", "ride": "tray"}, {"name": "Ytterdörr", "ride": "door"}, {"name": "Strykbräda", "ride": "iron"}, {"name": "Vilt på lyset", "ride": "sign"}],
	"boots": Shoes.ITEMS,
	"back": [{"name": "Nothing", "mesh": ""}, # sakerna finns i back_item.gd
		{"name": "Black Hagel skolväska", "mesh": "pack", "tex": "pack_hagel", "strap": "1d1d20", "stripe": "3a3a40"}, {"name": "Red Råtta skolväska", "mesh": "pack", "tex": "pack_ratta", "strap": "8c2215", "stripe": "232326"},
		{"name": "Half and Half skolväska", "mesh": "pack", "tex": "pack_halv", "strap": "26324c", "stripe": "8fb4cc"}, {"name": "Brown Gnag snow pack", "mesh": "slim", "tex": "pack_gnag", "strap": "33221a", "stripe": "d3a22c"},
		{"name": "Pine Duvslag snow pack", "mesh": "slim", "tex": "pack_duva", "strap": "1a2e25", "stripe": "c9982f"}, {"name": "Bone Hagel snow pack", "mesh": "slim", "tex": "pack_ben", "strap": "26262a", "stripe": "e8662a"},
		{"name": "Bröl speaker, black", "mesh": "speaker", "col": "26262a", "front": "161618", "accent": "ff7a1c", "strap": "1c1c1f", "stripe": "ff7a1c"},
		{"name": "Bröl speaker, bone", "mesh": "speaker", "col": "e3dbc8", "front": "2a2a2d", "accent": "e2402a", "strap": "2a2a2d", "stripe": "e3dbc8"},
		{"name": "Bröl speaker, pine", "mesh": "speaker", "col": "2b4a3b", "front": "e3dbc8", "accent": "e0a92c", "strap": "1f3529", "stripe": "e0a92c"},
		{"name": "Bröl speaker, sky", "mesh": "speaker", "col": "8fb4cc", "front": "1f2b45", "accent": "f4efe2", "strap": "1f2b45", "stripe": "8fb4cc"},
		{"name": "Kladd Livs bag", "mesh": "bag", "strap": "f1eee4"}, {"name": "Whole flakmacka", "mesh": "flak", "strap": "26262a", "stripe": "3a3a40"},
		{"name": "Flak of Folköl", "mesh": "crate", "strap": "26262a", "stripe": "d3a22c"}, {"name": "Duvslag sun lounger", "mesh": "chair", "strap": "2f7f7a", "stripe": "e8e0cc"}],
}


static func index(cat: String, look: Dictionary) -> int:
	return clampi(int(look.get(cat, DEFAULT[cat])), 0, ITEMS[cat].size() - 1)


static func item(cat: String, look: Dictionary) -> Dictionary:
	return ITEMS[cat][index(cat, look)]


static func current(cat: String) -> int:
	return index(cat, Game.data.look)


## Bild som hör till ett val, eller null
static func art(id: String, part: String) -> Texture2D:
	var p := PRINTS + id + "_" + part + ".png"
	return load(p) if id != "" and ResourceLoader.exists(p) else null


## Alla bildfiler ett utseende behöver, för att kunna läsa dem i bakgrunden
static func files(look: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for c: String in ITEMS:
		var id: String = item(c, look).get("id", "")
		for part: String in ["map", "a", "b", "strap_map"]:
			if id != "": out.append(PRINTS + id + "_" + part + ".png")
	for side: String in ["top", "base"]: out.append("res://assets/textures/board_%d_%s.png" % [index("board", look), side])
	out.append_array(Rides.files(look))
	return out.filter(func(f: String) -> bool: return ResourceLoader.exists(f))


## Delen i modellen för vald huvudbonad: passformen väljer slapp mössa eller bakvänd keps
static func hat_mesh(look: Dictionary) -> String:
	var m: String = item("hat", look).mesh
	return {"beanie": "slouch", "cap": "cap_back", "ushanka": "ushanka_down"}.get(m, "") if index("hatfit", look) == 1 else m


## Namnet i garderoben. Björnfittans passform är öronlapparna
static func shown_name(cat: String, i: int) -> String:
	if cat == "hatfit" and item("hat", Game.data.look).mesh == "ushanka": return ["Flaps up", "Flaps down"][i]
	return ITEMS[cat][i].name
