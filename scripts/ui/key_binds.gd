class_name KeyBinds
extends Object
## What each action is bound to: one keyboard or mouse input and one controller input.
## Works from the project's input map, so an action added there later is listed without extra work here.

const PAD_BUTTONS: Array[String] = [
	"A", "B", "X", "Y", "BACK", "GUIDE", "START", "L3", "R3", "LB", "RB",
	"D-PAD UP", "D-PAD DOWN", "D-PAD LEFT", "D-PAD RIGHT",
]
const MOUSE_BUTTONS: Dictionary = {
	MOUSE_BUTTON_LEFT: "LEFT CLICK", MOUSE_BUTTON_RIGHT: "RIGHT CLICK", MOUSE_BUTTON_MIDDLE: "MIDDLE CLICK",
	MOUSE_BUTTON_XBUTTON1: "MOUSE 4", MOUSE_BUTTON_XBUTTON2: "MOUSE 5",
}
const SHORT_KEYS: Dictionary = {KEY_ESCAPE: "ESC", KEY_PAGEUP: "PG UP", KEY_PAGEDOWN: "PG DN", KEY_BACKSPACE: "BACK"}

static func actions() -> Array[String]:
	var found: Array[String] = []
	for action in InputMap.get_actions():
		if ProjectSettings.has_setting("input/" + action) and not str(action).begins_with("ui_"):
			found.append(str(action))
	return found

static func title(action: String) -> String:
	return action.replace("_", " ").to_upper()

static func is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion

static func bound(action: String, pad: bool) -> InputEvent:
	return _first(InputMap.action_get_events(action), pad)

static func usual(action: String, pad: bool) -> InputEvent:
	return _first((ProjectSettings.get_setting("input/" + action) as Dictionary).get("events", []), pad)

static func rebind(action: String, pad: bool, event: InputEvent) -> void:
	for old in InputMap.action_get_events(action):
		if is_pad(old) == pad:
			InputMap.action_erase_event(action, old)
	if event != null:
		InputMap.action_add_event(action, event)

## The bind an input stands for, or null when it cannot be one.
static func read(event: InputEvent) -> InputEvent:
	return from_code(code(event))

static func code(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		return "key:%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	if event is InputEventMouseButton:
		return "mouse:%d" % (event as InputEventMouseButton).button_index
	if event is InputEventJoypadButton:
		return "button:%d" % (event as InputEventJoypadButton).button_index
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return "axis:%d:%d" % [motion.axis, -1 if motion.axis_value < 0.0 else 1]
	return ""

static func from_code(text: String) -> InputEvent:
	var parts: PackedStringArray = text.split(":")
	var made: InputEvent = null
	if parts.size() < 2 or not parts[1].is_valid_int():
		return null
	var index: int = parts[1].to_int()
	match parts[0]:
		"key":
			if index != KEY_NONE:
				made = InputEventKey.new()
				made.set("physical_keycode", index)
		"mouse":
			if MOUSE_BUTTONS.has(index):
				made = InputEventMouseButton.new()
				made.set("button_index", index)
		"button":
			made = InputEventJoypadButton.new()
			made.set("button_index", index)
		"axis":
			made = InputEventJoypadMotion.new()
			made.set("axis", index)
			made.set("axis_value", -1.0 if parts.size() > 2 and parts[2] == "-1" else 1.0)
	if made != null:
		made.device = -1
	return made

static func text(event: InputEvent) -> String:
	if event is InputEventKey:
		return _key_text((event as InputEventKey).physical_keycode)
	if event is InputEventMouseButton:
		return str(MOUSE_BUTTONS.get((event as InputEventMouseButton).button_index, "MOUSE"))
	if event is InputEventJoypadButton:
		var button: int = (event as InputEventJoypadButton).button_index
		return PAD_BUTTONS[button] if button < PAD_BUTTONS.size() else "BUTTON %d" % button
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if motion.axis == JOY_AXIS_TRIGGER_LEFT:
			return "LT"
		if motion.axis == JOY_AXIS_TRIGGER_RIGHT:
			return "RT"
		var stick: String = "L" if motion.axis <= JOY_AXIS_LEFT_Y else "R"
		var ways: Array = ["UP", "DOWN"] if motion.axis % 2 == 1 else ["LEFT", "RIGHT"]
		return "%s-STICK %s" % [stick, ways[0] if motion.axis_value < 0.0 else ways[1]]
	return "NONE"

## Inputs shared by more than one action. `binds` maps actions to events. Returns [{event, actions}].
static func clashes(binds: Dictionary) -> Array[Dictionary]:
	var users: Dictionary = {}
	for action in binds:
		if binds[action] != null:
			var id: String = code(binds[action])
			if not users.has(id):
				users[id] = {"event": binds[action], "actions": []}
			users[id].actions.append(action)
	var found: Array[Dictionary] = []
	for id in users:
		if users[id].actions.size() > 1:
			found.append(users[id])
	return found

static func _first(events: Array, pad: bool) -> InputEvent:
	for event in events:
		if is_pad(event) == pad:
			return event
	return null

## Shows the letter printed on the player's own keyboard layout.
static func _key_text(physical: Key) -> String:
	var key: Key = physical
	if DisplayServer.get_name() != "headless":
		var printed: Key = DisplayServer.keyboard_get_label_from_physical(physical)
		if printed != KEY_NONE:
			key = printed
	return str(SHORT_KEYS.get(key, OS.get_keycode_string(key).to_upper()))
