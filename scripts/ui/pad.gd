class_name Pad
## Knapparnas namn på skärmen följer kontrollen man håller i: Xbox eller PlayStation.
## Själva knapparna sitter på samma platser, så styrningen är densamma.

const PS := {"A": "Cross", "B": "Circle", "Y": "Triangle", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2", "Back": "Share", "Start": "Options"}
static var kind := "xbox" ## xbox, ps4 eller ps5


static func kind_of(joy_name: String, info: Dictionary) -> String:
	var n := joy_name.to_lower()
	var sony := str(info.get("vendor_id", "")).to_lower() in ["1356", "54c", "054c", "0x054c"]
	for w: String in ["ps4", "ps5", "dualshock", "dualsense", "playstation", "sony"]:
		sony = sony or w in n
	if not sony:
		return "xbox"
	return "ps5" if "ps5" in n or "dualsense" in n else "ps4"


## Byter {A}, {LT} och så vidare mot namnet på knappen
static func text(t: String) -> String:
	for k: String in PS:
		var name: String = k if kind == "xbox" else ("Create" if k == "Back" and kind == "ps5" else PS[k])
		t = t.replace("{%s}" % k, name)
	return t


## En text som byts direkt när man tar upp en annan kontroll
static func label(t: String, size: int, col := Style.INK, font: Font = null) -> Label:
	var l := Style.label(text(t), size, col, font)
	l.set_meta("pad_text", t)
	l.add_to_group("pad_text")
	return l


static func use(tree: SceneTree, k: String) -> void:
	if k == kind:
		return
	kind = k
	for l in tree.get_nodes_in_group("pad_text"):
		(l as Label).text = text(l.get_meta("pad_text"))
