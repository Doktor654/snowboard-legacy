class_name Grudges
extends RefCounted
## Vem som vill ha revansch på spelaren. Slår man Slasken vill han alltid ha det; de andra bara om man tog segern från dem
## eller körde på dem för många gånger. Ligger i sparfilen under "grudges", för sig: resultaten i "contest" rörs aldrig.
## En rad: {heat: hur arg (1..3), times: slagen så många gånger i rad, pts: hur mycket spelaren vann med, where: banan}

const TOP := 3
const MOST := 3 ## Så många kan vara sura samtidigt
const SORE := ["Slasken"] ## Blir alltid sur och ger sig aldrig
const CRASHES := 2 ## Så många krockar i en tävling tål de andra


## Allt som ligger sparat, städat: en trasig eller gammal sparfil ger bara tomt
static func all() -> Dictionary:
	var raw: Variant = Game.data.get("grudges", {})
	var out := {}
	if not raw is Dictionary: return out
	for r in RivalCrew.LIST:
		var d: Variant = raw.get(r.name)
		if not d is Dictionary: continue
		var heat := clampi(_int(d.get("heat")), 0, TOP)
		if heat < 1: continue
		var where: Variant = d.get("where")
		out[r.name] = {"heat": heat, "times": maxi(1, _int(d.get("times"))), "pts": maxi(0, _int(d.get("pts"))), "where": where if where is String and Course.LIST.has(where) else "hill"}
	return out


static func _int(v: Variant) -> int:
	return int(v) if v is float or v is int else 0


static func heat(who: String) -> int:
	return int(all().get(who, {}).get("heat", 0))


## Den som är argast jagar spelaren hela tävlingen. Tomt = ingen.
static func hunter() -> String:
	var a := all(); var best := ""
	for n: String in a:
		if best == "" or a[n].heat > a[best].heat or a[n].heat == a[best].heat and n in SORE: best = n
	return best


## Orden som sätts in i replikerna
static func words(who: String) -> Dictionary:
	var g: Dictionary = all().get(who, {})
	return {"pts": Hud.num(g.get("pts", 0)), "n": g.get("times", 1), "where": place_name(g.get("where", "hill"))}


static func place_name(id: String) -> String:
	return str(Course.LIST[id].name).trim_suffix(" by Night")


static func tag(h: int) -> String:
	return "" if h < 1 else ("REVENGE" if h == 1 else "REVENGE X%d" % h)


## Lapparna på tavlan medan en tävling pågår
static func tags() -> Dictionary:
	var out := {}; var a := all()
	for n: String in a: out[n] = tag(a[n].heat)
	return out


static func headline() -> String:
	var n := hunter()
	return "" if n == "" else "%s wants revenge!" % n


## Efter en tävling: vem blev sur, vem fick sin revansch. rows = raderna i ordning, crashes = {namn: gånger spelaren krockade med hen}.
## Ger {tags: lapparna på resultattavlan, moods: {namn: "won", "lost", "rev_won" eller "rev_lost"}, words: orden till replikerna}.
static func settle(rows: Array, where: String, crashes := {}) -> Dictionary:
	var a := all(); var tags_ := {}; var moods := {}; var words_ := {}
	var me := rows.find_custom(func(d: Dictionary) -> bool: return d.you)
	for i in rows.size():
		if i == me: continue
		var n: String = rows[i].name; var beat := me < i; var had := a.has(n)
		moods[n] = ("rev_" if had else "") + ("lost" if beat else "won")
		if not beat:
			if had: a.erase(n); tags_[n] = "EVEN"
			continue
		var pts: int = rows[me].score - rows[i].score
		if had:
			var g: Dictionary = a[n]
			words_[n] = {"pts": Hud.num(pts), "n": g.times + 1, "where": place_name(where)}
			if g.heat >= TOP and n not in SORE:
				a.erase(n); tags_[n] = "GAVE UP"
				continue
			a[n] = {"heat": mini(TOP, g.heat + 1), "times": g.times + 1, "pts": pts, "where": where}
		elif n in SORE or a.size() < MOST and (me == 0 and i == 1 or crashes.get(n, 0) >= CRASHES):
			a[n] = {"heat": 1, "times": 1, "pts": pts, "where": where}
		if a.has(n): tags_[n] = tag(a[n].heat)
	Game.data["grudges"] = a
	return {"tags": tags_, "moods": moods, "words": words_}
