class_name RivalCrew
extends RefCounted
## Gänget på berget: vilka de är, hur de ser ut och hur de åker.
## love = vad de dras till (0..1), bail = hur ofta det går snett, nerve = hur stort avstånd de håller till folk.

const G := RiderInput.Grab
const LIST: Array[Dictionary] = [
	{"name": "Ragge", "skill": 0.72, "bail": 0.10, "goofy": false, "color": "e0702e",
		"love": {"rail": 1.0, "kick": 0.35, "carve": 0.35, "butter": 0.15, "spin": 0.35, "flip": 0.1, "grab": 0.6}, "grabs": [G.TAIL, G.INDY],
		"look": {"face": 0, "skin": 1, "hair": 5, "haircol": 4, "beard": 4, "under": 14, "jacket": 2, "pants": 2, "gloves": 2, "hat": 6, "goggles": 1, "frame": 0, "lens": 4, "board": 3}},
	{"name": "Gun-Britt", "skill": 0.92, "bail": 0.03, "goofy": true, "color": "f08fb0",
		"love": {"rail": 0.45, "kick": 0.5, "carve": 1.0, "butter": 0.75, "spin": 0.6, "flip": 0.1, "grab": 0.8}, "grabs": [G.METHOD, G.MELON],
		"look": {"face": 3, "skin": 0, "hair": 9, "haircol": 10, "under": 24, "jacket": 6, "pants": 11, "gloves": 5, "hat": 0, "goggles": 1, "frame": 4, "lens": 2, "board": 2}},
	{"name": "Slasken", "skill": 0.42, "bail": 0.30, "goofy": false, "color": "b9e03a",
		"love": {"rail": 0.7, "kick": 0.8, "carve": 0.4, "butter": 0.4, "spin": 0.7, "flip": 0.35, "grab": 0.4}, "grabs": [G.NOSE, G.STALEFISH],
		"look": {"face": 2, "skin": 1, "hair": 6, "haircol": 8, "beard": 1, "under": 7, "jacket": 6, "pants": 4, "pantsfit": 1, "boxers": 0, "gloves": 0, "hat": 5, "hatfit": 1, "goggles": 2, "frame": 5, "lens": 5, "board": 13}},
	{"name": "Lill-Jocke", "skill": 0.62, "bail": 0.20, "goofy": true, "fast": true, "color": "4fb4ff",
		"love": {"rail": 0.3, "kick": 1.0, "carve": 0.25, "butter": 0.1, "spin": 1.0, "flip": 0.6, "grab": 0.5}, "grabs": [G.INDY, G.MUTE],
		"look": {"face": 1, "skin": 2, "hair": 2, "haircol": 9, "under": 22, "jacket": 6, "pants": 15, "pantsfit": 1, "boxers": 5, "gloves": 4, "hat": 0, "goggles": 1, "frame": 1, "lens": 1, "board": 4}},
	{"name": "Doris", "skill": 0.96, "bail": 0.04, "goofy": false, "color": "a77bff",
		"love": {"rail": 0.4, "kick": 1.0, "carve": 0.7, "butter": 0.35, "spin": 0.8, "flip": 0.7, "grab": 1.0}, "grabs": [G.METHOD, G.STALEFISH, G.NOSE],
		"look": {"face": 3, "skin": 2, "hair": 12, "haircol": 7, "under": 13, "jacket": 3, "pants": 9, "gloves": 3, "hat": 3, "goggles": 1, "frame": 2, "lens": 0, "board": 0}},
	{"name": "Bettan", "skill": 0.80, "bail": 0.08, "goofy": true, "color": "35d0a0",
		"love": {"rail": 1.0, "kick": 0.5, "carve": 0.5, "butter": 0.4, "spin": 0.6, "flip": 0.15, "grab": 0.7}, "grabs": [G.MUTE, G.SEATBELT],
		"look": {"face": 4, "skin": 4, "hair": 8, "haircol": 0, "under": 6, "jacket": 6, "pants": 5, "pantsfit": 1, "boxers": 4, "gloves": 0, "hat": 0, "goggles": 2, "frame": 3, "lens": 4, "board": 9}},
	{"name": "Kebab-Kent", "skill": 0.55, "bail": 0.16, "goofy": false, "fast": true, "nerve": 0.45, "color": "ffb02e",
		"love": {"rail": 0.45, "kick": 0.9, "carve": 0.15, "butter": 0.1, "spin": 0.45, "flip": 0.8, "grab": 0.4}, "grabs": [G.TAIL, G.SEATBELT],
		"look": {"face": 2, "skin": 3, "hair": 1, "haircol": 0, "beard": 3, "under": 5, "jacket": 4, "pants": 6, "gloves": 6, "hat": 7, "hatfit": 1, "goggles": 1, "frame": 1, "lens": 5, "board": 6}},
	{"name": "Nisse P", "skill": 0.86, "bail": 0.05, "goofy": true, "color": "e8e2d2",
		"love": {"rail": 0.6, "kick": 0.35, "carve": 0.8, "butter": 1.0, "spin": 0.5, "flip": 0.05, "grab": 0.6}, "grabs": [G.NOSE, G.MELON],
		"look": {"face": 0, "skin": 0, "hair": 10, "haircol": 3, "under": 20, "jacket": 6, "pants": 8, "gloves": 1, "hat": 1, "goggles": 1, "frame": 0, "lens": 3, "buff": 2, "buffcol": 16, "board": 7}},
]
