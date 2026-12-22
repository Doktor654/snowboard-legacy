class_name MenuNav
extends RefCounted
## Styrkors och vänster spak i menyn: ett tryck är ett steg, håll inne ger lugn upprepning.
## Godot skickar en händelse för varje liten spakrörelse, så läget sparas här och stegen räknas på tid.

signal stepped(dir: Vector2i, repeated: bool)

const DELAY := 0.4 ## s innan upprepning
const PERIOD := 1.0 / 6.0 ## s mellan stegen när man håller inne
const PUSH := 0.6 ## spaken räknas som tryckt
const RELEASE := 0.4 ## och som släppt först här
const MAX_DT := 0.05 ## ett bildhack ska inte bli ett extra steg
const PAD := {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}

var active := false
var _dir := Vector2i.ZERO ## riktningen som hålls just nu
var _left := 0.0 ## tid till nästa steg
var _lock := false ## väntar på att allt släpps
var _sticks := {} ## enhet -> Vector2
var _peaks := {} ## största utslaget från vila sedan förra bilden, så att en snabb knyck inte tappas
var _down: Array[Vector2i] = [] ## intryckta styrkorsknappar som (enhet, knapp)


## Sant om händelsen hör till navigeringen. Läget följs även när menyn är stängd.
func feed(e: InputEvent) -> bool:
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var v: Vector2 = _sticks.get(e.device, Vector2.ZERO)
		v[0 if e.axis == JOY_AXIS_LEFT_X else 1] = e.axis_value
		_sticks[e.device] = v
		if _dir == Vector2i.ZERO and v.length() > (_peaks.get(e.device, Vector2.ZERO) as Vector2).length():
			_peaks[e.device] = v
		return true
	if e is InputEventJoypadButton and PAD.has(e.button_index):
		var k := Vector2i(e.device, e.button_index)
		_down.erase(k)
		if e.pressed:
			_down.append(k)
		_update(false)
		return true
	return false


func tick(dt: float) -> void:
	_update(true)
	_peaks.clear()
	if not active or _lock or _dir == Vector2i.ZERO:
		return
	_left -= minf(dt, MAX_DT)
	if _left <= 0.0:
		_left += PERIOD
		stepped.emit(_dir, true)


## Ny sida: det som redan hålls inne måste släppas innan det räknas igen
func rearm() -> void:
	_lock = _any()
	_peaks.clear()


func forget(device: int) -> void:
	_sticks.erase(device); _peaks.erase(device)
	_down = _down.filter(func(k: Vector2i) -> bool: return k.x != device)


func _update(with_stick: bool) -> void:
	if _dir != Vector2i.ZERO and _held(_dir):
		return # samma riktning gäller tills den släpps, även om spaken glider på snedden
	_dir = _find(with_stick)
	if _dir == Vector2i.ZERO:
		_lock = _lock and _any()
	elif not _lock:
		_left = DELAY
		if active:
			stepped.emit(_dir, false)


func _held(d: Vector2i) -> bool:
	for k in _down:
		if PAD[k.y] == d:
			return true
	for v: Vector2 in _sticks.values():
		if v.dot(d) > RELEASE:
			return true
	return false


func _any() -> bool:
	return [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(_held)


func _find(with_stick: bool) -> Vector2i:
	if _down.size():
		return PAD[_down[-1].y]
	if with_stick:
		for src: Dictionary in [_sticks, _peaks]:
			for v: Vector2 in src.values():
				if maxf(absf(v.x), absf(v.y)) >= PUSH:
					return Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	return Vector2i.ZERO
