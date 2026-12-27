class_name Shoes
extends RefCounted
## Skorna i garderoben. Formerna byggs av tools/blender/shoes.py, färgerna sätts här: en yta per par, se shoe.gdshader.
## Första valet är de gamla kängorna i rider.glb, så att sparade åkare ser ut som förut.

const MODEL := "res://assets/models/shoes.glb"
const WEAR := "res://assets/textures/wear/"
const FLAKE := "j_lhagel_a"
const HAGEL := "h_ben_a"
const SLASK := "t_lslask_a"
## Färgerna i ordning: ovandel, sidopanel, tåhätta, sula, yttersula, snöre, plös, plöskant, plast, -, strumpa, rand, -, -
const NAMES: Array[String] = ["over", "side", "toe", "sole", "out", "lace", "tongue", "edge", "hard", "", "sock", "stripe", "", ""]
const ITEMS: Array = [
	{"name": "Old brown boots", "mesh": ["boots"]},
	{"name": "Bone Hagel dials", "mesh": ["boots_ratt"], "logo": FLAKE, "mark": "8fb4cc", "over": "dcd5c4", "side": "c9bfa8", "toe": "dcd5c4", "sole": "e9e4d6", "out": "26324c", "lace": "26324c", "tongue": "26324c", "edge": "8fb4cc", "hard": "26324c"},
	{"name": "Lights Out Hagel dials", "mesh": ["boots_ratt"], "logo": FLAKE, "mark": "c9982f", "over": "26262a", "side": "323237", "toe": "26262a", "sole": "1a1a1d", "out": "3c3c42", "lace": "85878b", "tongue": "36363b", "edge": "c9982f", "hard": "17171a"},
	{"name": "Navy Hagel dials", "mesh": ["boots_ratt"], "logo": FLAKE, "mark": "dcd5c4", "over": "2c3a5a", "side": "8fb4cc", "toe": "2c3a5a", "sole": "e2dccd", "out": "94401f", "lace": "dcd5c4", "tongue": "8fb4cc", "edge": "dcd5c4", "hard": "94401f"},
	{"name": "Pine Hagel dials", "mesh": ["boots_ratt"], "logo": FLAKE, "mark": "dcd5c4", "over": "2f5242", "side": "26422f", "toe": "2f5242", "sole": "ddd4c0", "out": "b07a3c", "lace": "dcd5c4", "tongue": "ddd4c0", "edge": "c9982f", "hard": "232326"},
	{"name": "Black Slask fatsos", "mesh": ["boots_tjock"], "logo": SLASK, "mark": "f0ece0", "over": "252529", "side": "252529", "toe": "252529", "sole": "ece7da", "out": "b8321f", "lace": "f0ece0", "tongue": "2c2c31", "edge": "2c2c31", "hard": "a9a7a0"},
	{"name": "Rust Slask fatsos", "mesh": ["boots_tjock"], "logo": SLASK, "mark": "f0ece0", "over": "a84a24", "side": "3a2a22", "toe": "8a3a1c", "sole": "ece7da", "out": "a84a24", "lace": "f0ece0", "tongue": "a84a24", "edge": "a84a24", "hard": "ddd4c0"},
	{"name": "Mustard Slask fatsos", "mesh": ["boots_tjock"], "logo": SLASK, "mark": "232326", "over": "cf9e33", "side": "cf9e33", "toe": "e9e4d6", "sole": "ece7da", "out": "232326", "lace": "e9e4d6", "tongue": "d8ab45", "edge": "d8ab45", "hard": "232326"},
	{"name": "Teal and cobalt fatsos", "mesh": ["boots_tjock"], "logo": SLASK, "mark": "f0ece0", "over": "2b7d77", "side": "2747a0", "toe": "2747a0", "sole": "ece7da", "out": "2747a0", "lace": "e6d9b4", "tongue": "2747a0", "edge": "2747a0", "hard": "e6d9b4"},
	{"name": "Black Slask badtofflor", "mesh": ["boots_toffla", "boots_strumpa"], "logo": SLASK, "mark": "f0ece0", "sole": "29292d", "out": "29292d", "tongue": "29292d", "edge": "f0ece0", "sock": "f2efe8", "stripe": "f2efe8"},
	{"name": "Cobalt Hagel badtofflor", "mesh": ["boots_toffla", "boots_strumpa"], "logo": HAGEL, "mark": "f0ece0", "sole": "2747a0", "out": "f0ece0", "tongue": "2747a0", "edge": "f0ece0", "sock": "f2efe8", "stripe": "b8321f"},
	{"name": "Bone Slask badtofflor", "mesh": ["boots_toffla", "boots_strumpa"], "logo": SLASK, "mark": "b8321f", "sole": "ddd4c0", "out": "b8321f", "tongue": "e9e4d6", "edge": "b8321f", "sock": "f2efe8", "stripe": "2b4a3b"},
	{"name": "Badtofflor, no socks", "mesh": ["boots_toffla", "boots_barfot"], "logo": HAGEL, "mark": "26324c", "sole": "dcd5c4", "out": "8fb4cc", "tongue": "8fb4cc", "edge": "8fb4cc"}]


static func setup(m: ShaderMaterial) -> void:
	m.shader = load("res://shaders/shoe.gdshader")
	m.set_shader_parameter("leather", load(RiderVisual.TEX + "v_leather.png"))
	m.set_shader_parameter("knit", load(RiderVisual.TEX + "v_knit.png"))


## Färger och märke för det valda paret. tone = hudens färg, för bara fötter
static func dress(m: ShaderMaterial, item: Dictionary, tone: Vector3) -> void:
	if not item.has("logo"): return # de gamla kängorna har egna material
	var pal := PackedColorArray()
	for n in NAMES: pal.append(Color(item.get(n, "808080")))
	m.set_shader_parameter("pal", pal)
	m.set_shader_parameter("mark", Color(item.mark))
	m.set_shader_parameter("logo", load(WEAR + item.logo + ".png"))
	m.set_shader_parameter("tone", tone)
