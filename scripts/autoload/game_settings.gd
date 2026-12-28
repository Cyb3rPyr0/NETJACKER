extends Node
## Remembers volume, fullscreen and changed binds. Applied as soon as the game starts.

const PATH: String = "user://options.cfg"
const SECTION: String = "options"
## Only binds that differ from the project's own are kept, as "action.keys" or "action.pad".
const BINDS: String = "binds"

var volume: float = 1.0
var fullscreen: bool = false


func _ready() -> void:
	load_and_apply()


func load_and_apply() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		volume = clampf(float(cfg.get_value(SECTION, "volume", 1.0)), 0.0, 1.0)
		fullscreen = bool(cfg.get_value(SECTION, "fullscreen", false))
		for action in KeyBinds.actions():
			for pad in [false, true]:
				var bind: InputEvent = KeyBinds.from_code(str(cfg.get_value(BINDS, _bind_name(action, pad), "")))
				if bind != null:
					KeyBinds.rebind(action, pad, bind)
	else:
		volume = 1.0
		fullscreen = false
	apply()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "volume", volume)
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	for action in KeyBinds.actions():
		for pad in [false, true]:
			var id: String = KeyBinds.code(KeyBinds.bound(action, pad))
			if id != KeyBinds.code(KeyBinds.usual(action, pad)):
				cfg.set_value(BINDS, _bind_name(action, pad), id)
	cfg.save(PATH)


func _bind_name(action: String, pad: bool) -> String:
	return "%s.%s" % [action, "pad" if pad else "keys"]


func apply() -> void:
	var bus: int = AudioServer.get_bus_index("Master")
	if bus >= 0:
		var db: float = -80.0 if volume <= 0.001 else linear_to_db(volume)
		AudioServer.set_bus_volume_db(bus, db)
	var mode: int = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	apply()
	save()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply()
	save()
