extends Node
## Remembers volume and fullscreen. Applied as soon as the game starts.

const PATH: String = "user://options.cfg"
const SECTION: String = "options"

var volume: float = 1.0
var fullscreen: bool = false


func _ready() -> void:
	load_and_apply()


func load_and_apply() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		volume = clampf(float(cfg.get_value(SECTION, "volume", 1.0)), 0.0, 1.0)
		fullscreen = bool(cfg.get_value(SECTION, "fullscreen", false))
	else:
		volume = 1.0
		fullscreen = false
	apply()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "volume", volume)
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	cfg.save(PATH)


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
