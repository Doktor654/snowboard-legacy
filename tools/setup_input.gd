extends SceneTree
## Skriver Input Map till project.godot. Kör: godot --headless -s tools/setup_input.gd

func _axis(a: int, v: float) -> InputEvent:
	var e := InputEventJoypadMotion.new()
	e.device = -1; e.axis = a as JoyAxis; e.axis_value = v
	return e

func _btn(b: int) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.device = -1; e.button_index = b as JoyButton
	return e

func _key(k: Key) -> InputEvent:
	var e := InputEventKey.new()
	e.device = -1; e.physical_keycode = k
	return e

func _init() -> void:
	var map := {
		"steer_left": [_axis(JOY_AXIS_LEFT_X, -1), _key(KEY_A)],
		"steer_right": [_axis(JOY_AXIS_LEFT_X, 1), _key(KEY_D)],
		"lean_forward": [_axis(JOY_AXIS_LEFT_Y, -1), _key(KEY_W)],
		"lean_back": [_axis(JOY_AXIS_LEFT_Y, 1), _key(KEY_S)],
		"grab_left": [_axis(JOY_AXIS_RIGHT_X, -1), _key(KEY_J)],
		"grab_right": [_axis(JOY_AXIS_RIGHT_X, 1), _key(KEY_L)],
		"grab_up": [_axis(JOY_AXIS_RIGHT_Y, -1), _key(KEY_I)],
		"grab_down": [_axis(JOY_AXIS_RIGHT_Y, 1), _key(KEY_K)],
		"tweak_left": [_axis(JOY_AXIS_TRIGGER_LEFT, 1), _key(KEY_Q)],
		"tweak_right": [_axis(JOY_AXIS_TRIGGER_RIGHT, 1), _key(KEY_E)],
		"jump": [_btn(JOY_BUTTON_A), _key(KEY_SPACE)],
		"style": [_btn(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_U)],
		"revert": [_btn(JOY_BUTTON_B), _key(KEY_F)],
		"marker_set": [_btn(JOY_BUTTON_BACK), _key(KEY_T)],
		"marker_go": [_btn(JOY_BUTTON_Y), _key(KEY_R)],
		"next_song": [_btn(JOY_BUTTON_DPAD_RIGHT), _key(KEY_N)],
		"headlamp": [_btn(JOY_BUTTON_DPAD_LEFT), _key(KEY_H)],
		"pause": [_btn(JOY_BUTTON_START), _key(KEY_ESCAPE)],
		"ui_accept": [_btn(JOY_BUTTON_A), _key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE)],
		"ui_cancel": [_btn(JOY_BUTTON_B), _key(KEY_ESCAPE)],
		"debug_panel": [_key(KEY_F1)],
	}
	for a: String in map:
		ProjectSettings.set_setting("input/" + a, {"deadzone": 0.2, "events": map[a]})
	print("save: ", ProjectSettings.save())
	quit()
