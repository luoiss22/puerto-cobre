extends RefCounted

# Teclado de memstick/PSP/SYSTEM/controls.ini de PPSSPP, 12 diciembre 2026
# Las acciones siguen Control Setup 1 de Liberty City Stories
const KEYS := {
	"move_forward": [KEY_UP], "move_back": [KEY_DOWN],
	"move_left": [KEY_LEFT], "move_right": [KEY_RIGHT],
	"sprint": [KEY_Z], "jump": [KEY_A],
	"quick_punch": [KEY_F], "walk_slow": [KEY_SHIFT], "free_aim": [],
	"accelerate": [KEY_Z], "reverse": [KEY_A], "handbrake": [KEY_W],
	"fire": [KEY_X], "target": [KEY_W], "camera_look": [KEY_Q],
	"interact": [KEY_S], "camera_mode": [KEY_C],
	"weapon_next": [KEY_KP_6], "weapon_previous": [KEY_KP_4],
	"radio_next": [KEY_KP_6], "radio_previous": [KEY_KP_4], "activity": [KEY_KP_8],
	"dpad_down": [KEY_KP_2], "horn": [KEY_KP_2],
	"pause": [KEY_SPACE, KEY_ESCAPE, KEY_P],
	"look_back": [KEY_V], "crouch": [KEY_V], "recover": [KEY_R],
	"toggle_night": [KEY_F6], "toggle_fps": [KEY_F3], "toggle_profile": [KEY_F4],
	"weapon_1": [KEY_1], "weapon_2": [KEY_2], "weapon_3": [KEY_3],
	"weapon_4": [KEY_4], "weapon_5": [KEY_5],
	"wanted_up": [KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP],
	"wanted_down": [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN],
}
const BUTTONS := {
	"sprint": JOY_BUTTON_A, "jump": JOY_BUTTON_X,
	"quick_punch": JOY_BUTTON_RIGHT_STICK, "crouch": JOY_BUTTON_LEFT_STICK,
	"accelerate": JOY_BUTTON_A, "reverse": JOY_BUTTON_X,
	"handbrake": JOY_BUTTON_RIGHT_SHOULDER,
	"fire": JOY_BUTTON_B, "target": JOY_BUTTON_RIGHT_SHOULDER,
	"camera_look": JOY_BUTTON_LEFT_SHOULDER, "interact": JOY_BUTTON_Y,
	"camera_mode": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START,
	"weapon_next": JOY_BUTTON_DPAD_RIGHT, "weapon_previous": JOY_BUTTON_DPAD_LEFT,
	"radio_next": JOY_BUTTON_DPAD_RIGHT, "radio_previous": JOY_BUTTON_DPAD_LEFT,
	"activity": JOY_BUTTON_DPAD_UP,
	"dpad_down": JOY_BUTTON_DPAD_DOWN, "horn": JOY_BUTTON_DPAD_DOWN,
}
const AXES := {
	"move_left": Vector2(JOY_AXIS_LEFT_X, -1),
	"move_right": Vector2(JOY_AXIS_LEFT_X, 1),
	"move_forward": Vector2(JOY_AXIS_LEFT_Y, -1),
	"move_back": Vector2(JOY_AXIS_LEFT_Y, 1),
}


static func register() -> void:
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.15)
		InputMap.action_erase_events(action)
		for key: int in KEYS[action]:
			var event := InputEventKey.new()
			event.keycode = key
			if key == KEY_SHIFT:
				event.location = KEY_LOCATION_RIGHT
			InputMap.action_add_event(action, event)
	for action: String in BUTTONS:
		var event := InputEventJoypadButton.new()
		event.button_index = BUTTONS[action]
		event.device = -1
		InputMap.action_add_event(action, event)
	for action: String in AXES:
		var event := InputEventJoypadMotion.new()
		event.axis = int(AXES[action].x)
		event.axis_value = AXES[action].y
		event.device = -1
		InputMap.action_add_event(action, event)
	var mouse := {
		"fire": MOUSE_BUTTON_LEFT, "free_aim": MOUSE_BUTTON_RIGHT,
		"weapon_next": MOUSE_BUTTON_WHEEL_DOWN, "weapon_previous": MOUSE_BUTTON_WHEEL_UP,
	}
	for action: String in mouse:
		var event := InputEventMouseButton.new()
		event.button_index = mouse[action]
		InputMap.action_add_event(action, event)
	# Espacio es START; la confirmación de menús sigue en Enter / cruz
	for event in InputMap.action_get_events("ui_accept"):
		if event is InputEventKey and event.keycode == KEY_SPACE:
			InputMap.action_erase_event("ui_accept", event)
	var accept := InputEventKey.new()
	accept.keycode = KEY_Z
	if not InputMap.action_has_event("ui_accept", accept):
		InputMap.action_add_event("ui_accept", accept)


static func stick() -> Vector2:
	var axis := Input.get_vector("move_left", "move_right", "move_forward", "move_back", 0.15)
	return (axis * 1.1).limit_length(0.6 if Input.is_action_pressed("walk_slow") else 1.0)
