class_name FilmOsd
extends Control
## Texten i kamerans sökare: REC, tidkod, datum och trickets namn i grova bildpunkter. Ritas under bandbruset, så att den darrar med.

const GLYPHS := {
	"0": "0E11191513110E", "1": "040C040404040E", "2": "0E11010204081F", "3": "1F02040201110E", "4": "02060A121F0202", "5": "1F101E0101110E", "6": "0608101E11110E", "7": "1F010204080808", "8": "0E11110E11110E", "9": "0E11110F01020C",
	"A": "0E11111F111111", "B": "1E11111E11111E", "C": "0E11101010110E", "D": "1C12111111121C", "E": "1F10101E10101F", "F": "1F10101E101010", "G": "0E11101711110F", "H": "1111111F111111", "I": "0E04040404040E", "J": "0702020202120C", "K": "11121418141211", "L": "1010101010101F", "M": "111B1515111111",
	"N": "11111915131111", "O": "0E11111111110E", "P": "1E11111E101010", "Q": "0E11111115120D", "R": "1E11111E141211", "S": "0F10100E01011E", "T": "1F040404040404", "U": "1111111111110E", "V": "11111111110A04", "W": "1111111515150A", "X": "11110A040A1111", "Y": "1111110A040404", "Z": "1F01020408101F",
	":": "000C0C000C0C00", "-": "0000001F000000", ".": "00000000000C0C", "+": "0004041F040400", "Å": "040E11111F1111", "Ä": "0A0E11111F1111", "Ö": "0A0E111111110E", "'": "0C040800000000", ">": "10181C1E1C1810", "/": "00010204081000"}
const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

var title := ""
var points := ""
var clock := 0.0
var slow := false
var date := {}
var _seen := ""


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE


func refresh() -> void:
	var now := "%d %s" % [int(clock * 30.0), slow]
	if now != _seen: _seen = now; queue_redraw()


func _word(t: String, p: Vector2, px: float, col: Color) -> void:
	var rows: Array[Array] = [[Vector2(px * 0.5, px * 0.5), Color(0.02, 0.02, 0.04, 0.85)], [Vector2.ZERO, col]]
	for r in rows:
		var x := p.x
		for ch in t.to_upper():
			var g: String = GLYPHS.get(ch, "")
			for y in g.length() / 2:
				var bits := g.substr(y * 2, 2).hex_to_int(); var n := 0
				while n < 5:
					if bits & (16 >> n):
						var m := n
						while m < 4 and bits & (16 >> (m + 1)): m += 1
						draw_rect(Rect2(Vector2(x + n * px, p.y + y * px) + r[0], Vector2((m - n + 1) * px, px)), r[1])
						n = m
					n += 1
			x += 6.0 * px


static func wide(t: String, px: float) -> float:
	return t.length() * 6.0 * px - px


func _draw() -> void:
	var h := size.y; var px := h / 216.0; var half := h * 0.6667; var mid := size.x * 0.5
	var l := mid - half + h * 0.085; var r := mid + half - h * 0.085; var top := h * 0.075; var low := h * 0.925 - 7.0 * px
	var ink := Color(0.95, 0.96, 0.93)
	if fmod(clock, 1.0) < 0.62: draw_circle(Vector2(l + 3.5 * px, top + 3.5 * px), 3.4 * px, Color(0.93, 0.13, 0.10))
	_word("REC", Vector2(l + 10.0 * px, top), px, ink)
	if slow: _word("SLOW", Vector2(l, top + 11.0 * px), px, ink)
	var tc := "SP %d:%02d:%02d" % [int(clock) / 60, int(clock) % 60, int(fmod(clock, 1.0) * 25.0)]
	_word(tc, Vector2(r - wide(tc, px), top), px, ink)
	var day := "%s %d %d" % [MONTHS[clampi(int(date.get("month", 1)) - 1, 0, 11)], date.get("day", 1), date.get("year", 2003)]
	var hour := "%02d:%02d" % [date.get("hour", 0), date.get("minute", 0)]
	_word(hour, Vector2(l, low - 10.0 * px), px, ink); _word(day, Vector2(l, low), px, ink)
	if clock > 0.5 and title != "":
		var n := mini(title.length(), int((clock - 0.5) * 30.0)); var big := px * (1.5 if title.length() < 16 else 1.0)
		var room := r - l - wide(day, px) - 8.0 * px
		if wide(title, big) > room: big = px * clampf(room / wide(title, px), 0.6, 1.0)
		_word(title.left(n), Vector2(r - wide(title, big), low + 7.0 * px - 7.0 * big), big, ink)
		if n == title.length(): _word(points, Vector2(r - wide(points, px), low - 4.0 * px - 7.0 * big), px, Color(1.0, 0.83, 0.25))
