class_name BoomRows
extends RefCounted
## Boomboxens rader i garderoben, under valet av sak på ryggen. De finns bara när en högtalare sitter på.

static var tab := "back" ## fliken med den här raden


## Lägger till eller tar bort raderna så att de stämmer med det som sitter på ryggen
static func sync(m: Menu) -> void:
	var box: Boombox = m.sound.boombox
	var old := m._list.get_children().filter(func(c: Node) -> bool: return c.has_meta("boom"))
	var want: bool = tab in Looks.TABS[m._tab][1] and Boombox.worn.call()
	if want == not old.is_empty(): return
	for c in old: m._list.remove_child(c); c.queue_free()
	if want:
		box.refresh()
		var i := m._list.get_child_count() - 1 # före Done
		for r: Button in [_row(m, "Boombox", func() -> void: _turn(m)), _row(m, "Add your own music", box.choose), _row(m, "Open music folder", box.open_folder)]:
			m._list.add_child(r); m._list.move_child(r, i); i += 1
	m._fit()


static func _row(m: Menu, title: String, act: Callable) -> Button:
	var b := m._btn(title, act, 30)
	b.custom_minimum_size.x = 520
	for st: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, Style.box(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 0, 8, 7))
	b.set_meta("boom", title)
	b.focus_entered.connect(func() -> void: tell(m))
	if title == "Boombox":
		b.set_meta("step", func(_d: int) -> void: _turn(m)); b.set_meta("toggle", true)
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"): _turn(m); b.accept_event())
		_show(b)
	return b


static func _show(b: Button) -> void:
	b.text = "Boombox\n<  %s  >" % ("On" if Boombox.is_on() else "Off")


static func _turn(m: Menu) -> void:
	m.sound.boombox.turn(not Boombox.is_on())
	for c in m._list.get_children():
		if c.get_meta("boom", "") == "Boombox": _show(c)
	tell(m)


## Klistermärket bredvid åkaren: låten som går, eller vad som finns i lådan
static func tell(m: Menu, text := "") -> void:
	if m._name == null: return
	var f := m.get_viewport().gui_get_focus_owner()
	if text == "" and (f == null or not f.has_meta("boom")): return
	var box: Boombox = m.sound.boombox; var own := box.own_count()
	if text: _tag(m, "Boombox", text)
	elif Boombox.is_on() and box.now: _tag(m, str(box.now.title).left(26), Boombox.byline(box.now))
	else: _tag(m, "Boombox", "%d of your own songs, %d of ours" % [own, box.tracks.size() - own] if own else "%d songs from us. Add your own!" % box.tracks.size())


## Samma plats som namnen på kläderna, se Menu._show_item
static func _tag(m: Menu, t: String, s: String) -> void:
	m._name.put(t, s)
	m._name.pivot_offset = Vector2.ZERO
	m._name.position = Vector2(clampf(m._root.size.x * 0.5 + 180.0 - m._name.get_combined_minimum_size().x, 655.0, 740.0), m._root.size.y - 200.0)
